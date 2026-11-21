/**
 * NexIoza MQTT Bridge Service
 *
 * Responsibilities:
 * 1. Poll Supabase for pending device commands and publish them to MQTT.
 * 2. Subscribe to device telemetry and persist readings in Supabase.
 * 3. Subscribe to command-ack topics and update command status.
 * 4. Track device online/offline via LWT and status topics.
 * 5. Serve HTTP auth/ACL webhook endpoints for NanoMQ dynamic device auth.
 */

require("dotenv").config();
const mqtt = require("mqtt");
const express = require("express");
const { createClient } = require("@supabase/supabase-js");
const crypto = require("crypto");

// ── Configuration ──────────────────────────────────────────────

const SUPABASE_URL = process.env.SUPABASE_URL;
const SUPABASE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const MQTT_URL = process.env.MQTT_BROKER_URL || "mqtt://localhost:1883";
const MQTT_USER = process.env.MQTT_USERNAME || "nexloza_admin";
const MQTT_PASS = process.env.MQTT_PASSWORD || "";
const AUTH_PORT = parseInt(process.env.AUTH_PORT || "3100", 10);
const POLL_MS = parseInt(process.env.COMMAND_POLL_INTERVAL_MS || "2000", 10);

if (!SUPABASE_URL || !SUPABASE_KEY) {
  console.error("SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are required");
  process.exit(1);
}

const supabase = createClient(SUPABASE_URL, SUPABASE_KEY);

// ── MQTT Client ────────────────────────────────────────────────

const mqttClient = mqtt.connect(MQTT_URL, {
  username: MQTT_USER,
  password: MQTT_PASS,
  clientId: `nexloza_bridge_${Date.now()}`,
  clean: true,
  reconnectPeriod: 5000,
  will: {
    topic: "nexloza/bridge/status",
    payload: JSON.stringify({ status: "offline", ts: new Date().toISOString() }),
    qos: 1,
    retain: true,
  },
});

mqttClient.on("connect", () => {
  console.log("[MQTT] Connected to broker");
  mqttClient.subscribe("nexloza/v1/+/+/+/telemetry", { qos: 1 });
  mqttClient.subscribe("nexloza/v1/+/+/+/command-ack", { qos: 1 });
  mqttClient.subscribe("nexloza/v1/+/+/+/status", { qos: 1 });
  mqttClient.publish(
    "nexloza/bridge/status",
    JSON.stringify({ status: "online", ts: new Date().toISOString() }),
    { qos: 1, retain: true }
  );
});

mqttClient.on("error", (err) => console.error("[MQTT] Error:", err.message));
mqttClient.on("reconnect", () => console.log("[MQTT] Reconnecting..."));

// ── Telemetry Ingestion ────────────────────────────────────────

mqttClient.on("message", async (topic, messageBuffer) => {
  try {
    const parts = topic.split("/");
    if (parts.length !== 6) return;
    const [, , orgId, projectId, deviceId, channel] = parts;
    const payload = JSON.parse(messageBuffer.toString());

    if (channel === "telemetry") {
      await handleTelemetry(deviceId, payload);
    } else if (channel === "command-ack") {
      await handleCommandAck(deviceId, payload);
    } else if (channel === "status") {
      await handleDeviceStatus(deviceId, payload);
    }
  } catch (err) {
    console.error("[MQTT] Message processing error:", err.message);
  }
});

async function handleTelemetry(deviceId, payload) {
  const readings = Array.isArray(payload.readings)
    ? payload.readings
    : [payload];

  const rows = readings.map((r) => ({
    device_id: deviceId,
    sensor_key: r.sensor_key || r.key,
    value_numeric: typeof r.value === "number" ? r.value : null,
    value_text: typeof r.value === "string" ? r.value : null,
    unit: r.unit || null,
    recorded_at: r.timestamp || new Date().toISOString(),
  }));

  const { error } = await supabase.from("telemetry").insert(rows);
  if (error) console.error("[Telemetry] Insert error:", error.message);

  await supabase
    .from("devices")
    .update({ last_seen_at: new Date().toISOString(), is_online: true })
    .eq("id", deviceId);
}

async function handleCommandAck(deviceId, payload) {
  const { command_id, status, result: cmdResult } = payload;
  if (!command_id) return;

  const { error } = await supabase
    .from("device_commands")
    .update({
      status: status || "completed",
      result: cmdResult || null,
      completed_at: new Date().toISOString(),
    })
    .eq("id", command_id);
  if (error) console.error("[CmdAck] Update error:", error.message);
}

async function handleDeviceStatus(deviceId, payload) {
  const isOnline = payload.status === "online";
  await supabase
    .from("devices")
    .update({
      is_online: isOnline,
      last_seen_at: new Date().toISOString(),
    })
    .eq("id", deviceId);
}

// ── Command Relay (DB → MQTT) ──────────────────────────────────

async function pollPendingCommands() {
  try {
    const { data: commands, error } = await supabase
      .from("device_commands")
      .select("*, devices(project_id, projects(organization_id))")
      .eq("status", "pending")
      .gt("expires_at", new Date().toISOString())
      .order("created_at")
      .limit(50);

    if (error || !commands || commands.length === 0) return;

    for (const cmd of commands) {
      const device = cmd.devices;
      if (!device) continue;

      const orgId = device.projects?.organization_id || "default";
      const topic = `nexloza/v1/${orgId}/${device.project_id}/${cmd.device_id}/command`;

      const mqttPayload = JSON.stringify({
        command_id: cmd.id,
        command_type: cmd.command_type,
        payload: cmd.payload,
      });

      mqttClient.publish(topic, mqttPayload, { qos: 1 }, async (err) => {
        if (err) {
          console.error("[CmdRelay] Publish error:", err.message);
          return;
        }
        await supabase
          .from("device_commands")
          .update({ status: "sent", sent_at: new Date().toISOString() })
          .eq("id", cmd.id);
      });
    }
  } catch (err) {
    console.error("[CmdRelay] Poll error:", err.message);
  }
}

setInterval(pollPendingCommands, POLL_MS);

// ── HTTP Auth Webhook for NanoMQ ───────────────────────────────

const app = express();
app.use(express.json());

app.get("/health", (_req, res) => {
  res.json({
    status: "ok",
    mqtt: mqttClient.connected ? "connected" : "disconnected",
  });
});

/**
 * POST /auth — NanoMQ device authentication webhook.
 * NanoMQ sends { clientid, username, password } when a client connects
 * whose credentials are not in pw.conf.
 * We verify the username (device_id) + password (api_secret) against
 * the device_credentials table.
 */
app.post("/auth", async (req, res) => {
  const { username, password } = req.body;

  if (!username || !password) {
    return res.json({ result: "deny" });
  }

  // Static users are handled by pw.conf, but just in case:
  if (username === "nexloza_admin" || username === "nexloza_app") {
    return res.json({ result: "ignore" }); // let pw.conf handle it
  }

  try {
    const { data: cred, error } = await supabase
      .from("device_credentials")
      .select("secret_hash, device_id")
      .eq("device_id", username)
      .eq("is_active", true)
      .single();

    if (error || !cred) {
      return res.json({ result: "deny" });
    }

    const hashHex = crypto
      .createHash("sha256")
      .update(password)
      .digest("hex");

    if (hashHex.length !== cred.secret_hash.length) {
      return res.json({ result: "deny" });
    }

    const expected = Buffer.from(cred.secret_hash, "utf8");
    const actual = Buffer.from(hashHex, "utf8");
    if (!crypto.timingSafeEqual(expected, actual)) {
      return res.json({ result: "deny" });
    }

    return res.json({ result: "allow" });
  } catch (err) {
    console.error("[Auth] Error:", err.message);
    return res.json({ result: "deny" });
  }
});

/**
 * POST /acl — NanoMQ per-device ACL webhook.
 * Ensures devices can only pub/sub to their own topic namespace.
 */
app.post("/acl", async (req, res) => {
  const { username, topic } = req.body;

  // Static users handled by acl.conf
  if (username === "nexloza_admin" || username === "nexloza_app") {
    return res.json({ result: "ignore" });
  }

  // Device topic must contain the device_id (username)
  // Pattern: nexloza/v1/{org}/{project}/{device_id}/{channel}
  const parts = topic.split("/");
  if (parts.length === 6 && parts[4] === username) {
    return res.json({ result: "allow" });
  }

  return res.json({ result: "deny" });
});

app.listen(AUTH_PORT, () => {
  console.log(`[Bridge] Auth webhook listening on port ${AUTH_PORT}`);
  console.log(`[Bridge] Polling pending commands every ${POLL_MS}ms`);
});
