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
const DEDUP_WINDOW_MS = 60000;
const MAX_RETRY = 3;

if (!SUPABASE_URL || !SUPABASE_KEY) {
  console.error("[FATAL] SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are required");
  process.exit(1);
}

const supabase = createClient(SUPABASE_URL, SUPABASE_KEY);

// ── Metrics & Dedup ───────────────────────────────────────────

const metrics = {
  telemetryIngested: 0,
  commandsSent: 0,
  commandAcks: 0,
  authRequests: 0,
  authDenied: 0,
  errors: 0,
  startedAt: new Date().toISOString(),
};

const recentMessages = new Map();

function isDuplicate(topic, payload) {
  const key = `${topic}:${crypto.createHash("md5").update(payload).digest("hex")}`;
  const now = Date.now();
  if (recentMessages.has(key)) {
    const lastSeen = recentMessages.get(key);
    if (now - lastSeen < DEDUP_WINDOW_MS) return true;
  }
  recentMessages.set(key, now);
  return false;
}

setInterval(() => {
  const now = Date.now();
  for (const [key, ts] of recentMessages) {
    if (now - ts > DEDUP_WINDOW_MS) recentMessages.delete(key);
  }
}, DEDUP_WINDOW_MS);

// ── Retry helper ──────────────────────────────────────────────

async function withRetry(fn, label, retries = MAX_RETRY) {
  for (let attempt = 1; attempt <= retries; attempt++) {
    try {
      return await fn();
    } catch (err) {
      metrics.errors++;
      if (attempt === retries) {
        console.error(`[${label}] Failed after ${retries} attempts:`, err.message);
        throw err;
      }
      const delay = Math.min(1000 * Math.pow(2, attempt - 1), 10000);
      console.warn(`[${label}] Attempt ${attempt} failed, retrying in ${delay}ms`);
      await new Promise((r) => setTimeout(r, delay));
    }
  }
}

// ── MQTT Client ────────────────────────────────────────────────

const mqttClient = mqtt.connect(MQTT_URL, {
  username: MQTT_USER,
  password: MQTT_PASS,
  clientId: `nexloza_bridge_${Date.now()}`,
  clean: false,
  reconnectPeriod: 5000,
  connectTimeout: 30000,
  keepalive: 60,
  will: {
    topic: "nexloza/bridge/status",
    payload: JSON.stringify({ status: "offline", ts: new Date().toISOString() }),
    qos: 1,
    retain: true,
  },
});

mqttClient.on("connect", () => {
  console.log("[MQTT] Connected to broker");
  mqttClient.subscribe(
    [
      "nexloza/v1/+/+/+/telemetry",
      "nexloza/v1/+/+/+/command-ack",
      "nexloza/v1/+/+/+/status",
    ],
    { qos: 1 },
    (err) => {
      if (err) console.error("[MQTT] Subscribe error:", err.message);
      else console.log("[MQTT] Subscribed to telemetry, command-ack, status");
    }
  );
  mqttClient.publish(
    "nexloza/bridge/status",
    JSON.stringify({ status: "online", ts: new Date().toISOString() }),
    { qos: 1, retain: true }
  );
});

mqttClient.on("error", (err) => {
  metrics.errors++;
  console.error("[MQTT] Error:", err.message);
});

mqttClient.on("reconnect", () => console.log("[MQTT] Reconnecting..."));
mqttClient.on("close", () => console.log("[MQTT] Connection closed"));
mqttClient.on("offline", () => console.log("[MQTT] Client offline"));

// ── Telemetry Ingestion ────────────────────────────────────────

mqttClient.on("message", async (topic, messageBuffer) => {
  const raw = messageBuffer.toString();

  if (isDuplicate(topic, raw)) return;

  try {
    const parts = topic.split("/");
    if (parts.length !== 6) return;
    const [, , orgId, projectId, deviceId, channel] = parts;

    let payload;
    try {
      payload = JSON.parse(raw);
    } catch {
      console.error("[MQTT] Invalid JSON on", topic);
      return;
    }

    if (channel === "telemetry") {
      await handleTelemetry(deviceId, payload);
    } else if (channel === "command-ack") {
      await handleCommandAck(deviceId, payload);
    } else if (channel === "status") {
      await handleDeviceStatus(deviceId, payload);
    }
  } catch (err) {
    metrics.errors++;
    console.error("[MQTT] Message processing error:", err.message);
  }
});

async function handleTelemetry(deviceId, payload) {
  await withRetry(async () => {
    const readings = Array.isArray(payload.readings) ? payload.readings : [payload];

    const rows = readings.map((r) => ({
      device_id: deviceId,
      sensor_key: r.sensor_key || r.key,
      value_numeric: typeof r.value === "number" ? r.value : null,
      value_text: typeof r.value === "string" ? r.value : null,
      unit: r.unit || null,
      recorded_at: r.timestamp || new Date().toISOString(),
    }));

    const { error } = await supabase.from("telemetry").insert(rows);
    if (error) throw new Error(`Telemetry insert: ${error.message}`);

    metrics.telemetryIngested += rows.length;

    await supabase
      .from("devices")
      .update({ last_seen_at: new Date().toISOString(), is_online: true })
      .eq("id", deviceId);
  }, "Telemetry");
}

async function handleCommandAck(deviceId, payload) {
  const { command_id, status, result: cmdResult } = payload;
  if (!command_id) return;

  await withRetry(async () => {
    const { error } = await supabase
      .from("device_commands")
      .update({
        status: status || "completed",
        result: cmdResult || null,
        completed_at: new Date().toISOString(),
      })
      .eq("id", command_id);
    if (error) throw new Error(`CmdAck update: ${error.message}`);
    metrics.commandAcks++;
  }, "CmdAck");
}

async function handleDeviceStatus(deviceId, payload) {
  const isOnline = payload.status === "online";
  await withRetry(async () => {
    await supabase
      .from("devices")
      .update({
        is_online: isOnline,
        last_seen_at: new Date().toISOString(),
      })
      .eq("id", deviceId);
  }, "DeviceStatus");
}

// ── Command Relay (DB → MQTT) ──────────────────────────────────

let pollInterval;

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
          metrics.errors++;
          console.error("[CmdRelay] Publish error:", err.message);
          return;
        }
        await supabase
          .from("device_commands")
          .update({ status: "sent", sent_at: new Date().toISOString() })
          .eq("id", cmd.id);
        metrics.commandsSent++;
      });
    }
  } catch (err) {
    metrics.errors++;
    console.error("[CmdRelay] Poll error:", err.message);
  }
}

pollInterval = setInterval(pollPendingCommands, POLL_MS);

// ── HTTP Auth Webhook for NanoMQ ───────────────────────────────

const app = express();
app.use(express.json());

app.get("/health", (_req, res) => {
  res.json({
    status: "ok",
    mqtt: mqttClient.connected ? "connected" : "disconnected",
    uptime: process.uptime(),
    metrics,
  });
});

app.get("/metrics", (_req, res) => {
  res.json(metrics);
});

app.post("/auth", async (req, res) => {
  metrics.authRequests++;
  const { username, password } = req.body;

  if (!username || !password) {
    metrics.authDenied++;
    return res.json({ result: "deny" });
  }

  if (username === "nexloza_admin" || username === "nexloza_app") {
    return res.json({ result: "ignore" });
  }

  try {
    const { data: cred, error } = await supabase
      .from("device_credentials")
      .select("secret_hash, device_id")
      .eq("device_id", username)
      .eq("is_active", true)
      .single();

    if (error || !cred) {
      metrics.authDenied++;
      return res.json({ result: "deny" });
    }

    const hashHex = crypto.createHash("sha256").update(password).digest("hex");

    if (hashHex.length !== cred.secret_hash.length) {
      metrics.authDenied++;
      return res.json({ result: "deny" });
    }

    const expected = Buffer.from(cred.secret_hash, "utf8");
    const actual = Buffer.from(hashHex, "utf8");
    if (!crypto.timingSafeEqual(expected, actual)) {
      metrics.authDenied++;
      return res.json({ result: "deny" });
    }

    return res.json({ result: "allow" });
  } catch (err) {
    metrics.errors++;
    console.error("[Auth] Error:", err.message);
    metrics.authDenied++;
    return res.json({ result: "deny" });
  }
});

app.post("/acl", async (req, res) => {
  const { username, topic } = req.body;

  if (username === "nexloza_admin" || username === "nexloza_app") {
    return res.json({ result: "ignore" });
  }

  const parts = topic.split("/");
  if (parts.length === 6 && parts[4] === username) {
    return res.json({ result: "allow" });
  }

  return res.json({ result: "deny" });
});

const server = app.listen(AUTH_PORT, () => {
  console.log(`[Bridge] Auth webhook listening on port ${AUTH_PORT}`);
  console.log(`[Bridge] Polling pending commands every ${POLL_MS}ms`);
});

// ── Graceful Shutdown ──────────────────────────────────────────

let shuttingDown = false;

async function shutdown(signal) {
  if (shuttingDown) return;
  shuttingDown = true;
  console.log(`[Bridge] ${signal} received, shutting down gracefully...`);

  clearInterval(pollInterval);

  mqttClient.publish(
    "nexloza/bridge/status",
    JSON.stringify({ status: "offline", ts: new Date().toISOString() }),
    { qos: 1, retain: true },
    () => {
      mqttClient.end(false, () => {
        console.log("[MQTT] Disconnected");
        server.close(() => {
          console.log("[Bridge] HTTP server closed");
          process.exit(0);
        });
      });
    }
  );

  setTimeout(() => {
    console.error("[Bridge] Forced shutdown after timeout");
    process.exit(1);
  }, 10000);
}

process.on("SIGTERM", () => shutdown("SIGTERM"));
process.on("SIGINT", () => shutdown("SIGINT"));
