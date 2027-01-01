#!/usr/bin/env node
/**
 * NexIoza MQTT Device Simulator
 *
 * Simulates one or more ESP32/ESP8266 devices for end-to-end testing.
 * Authenticates, publishes telemetry, receives commands, sends acks.
 *
 * Usage:
 *   node mqtt_device_simulator.js [--devices N] [--broker URL] [--interval MS]
 *
 * Environment:
 *   MQTT_BROKER_URL    — Broker address (default: mqtt://localhost:1883)
 *   SUPABASE_URL       — For registering test devices
 *   SUPABASE_SERVICE_ROLE_KEY — Service role key
 */

const mqtt = require("mqtt");
const crypto = require("crypto");

// ── Parse CLI args ────────────────────────────────────────────

const args = process.argv.slice(2);
function getArg(name, defaultVal) {
  const idx = args.indexOf(name);
  return idx !== -1 && args[idx + 1] ? args[idx + 1] : defaultVal;
}

const BROKER_URL = getArg("--broker", process.env.MQTT_BROKER_URL || "mqtt://localhost:1883");
const DEVICE_COUNT = parseInt(getArg("--devices", "3"), 10);
const PUBLISH_INTERVAL = parseInt(getArg("--interval", "5000"), 10);
const ORG_ID = getArg("--org", "test-org-001");
const PROJECT_ID = getArg("--project", "test-project-001");
const DURATION_MS = parseInt(getArg("--duration", "60000"), 10);

// ── Test results ──────────────────────────────────────────────

const results = {
  devicesConnected: 0,
  devicesDisconnected: 0,
  telemetrySent: 0,
  commandsReceived: 0,
  acksPublished: 0,
  reconnections: 0,
  errors: [],
  startTime: null,
  endTime: null,
};

// ── Simulated sensor data ─────────────────────────────────────

function generateDHT22() {
  return {
    readings: [
      {
        sensor_key: "temperature",
        value: parseFloat((20 + Math.random() * 15).toFixed(1)),
        unit: "°C",
        timestamp: new Date().toISOString(),
      },
      {
        sensor_key: "humidity",
        value: parseFloat((40 + Math.random() * 40).toFixed(1)),
        unit: "%",
        timestamp: new Date().toISOString(),
      },
    ],
  };
}

function generateMotionSensor() {
  return {
    sensor_key: "motion",
    value: Math.random() > 0.7 ? "detected" : "clear",
    timestamp: new Date().toISOString(),
  };
}

function generateLDR() {
  return {
    sensor_key: "light_level",
    value: Math.floor(Math.random() * 1024),
    unit: "lux",
    timestamp: new Date().toISOString(),
  };
}

const sensorGenerators = [generateDHT22, generateMotionSensor, generateLDR];

// ── Device simulator ──────────────────────────────────────────

class SimulatedDevice {
  constructor(index) {
    this.deviceId = `sim-device-${String(index).padStart(3, "0")}`;
    this.apiSecret = crypto.randomBytes(16).toString("hex");
    this.baseTopic = `nexloza/v1/${ORG_ID}/${PROJECT_ID}/${this.deviceId}`;
    this.client = null;
    this.publishTimer = null;
    this.connected = false;
    this.messageCount = 0;
  }

  connect() {
    return new Promise((resolve, reject) => {
      this.client = mqtt.connect(BROKER_URL, {
        clientId: this.deviceId,
        username: this.deviceId,
        password: this.apiSecret,
        clean: true,
        reconnectPeriod: 5000,
        connectTimeout: 10000,
        keepalive: 30,
        will: {
          topic: `${this.baseTopic}/status`,
          payload: JSON.stringify({ status: "offline", ts: new Date().toISOString() }),
          qos: 1,
          retain: true,
        },
      });

      this.client.on("connect", () => {
        this.connected = true;
        results.devicesConnected++;
        console.log(`[${this.deviceId}] Connected`);

        this.client.publish(
          `${this.baseTopic}/status`,
          JSON.stringify({ status: "online", ts: new Date().toISOString() }),
          { qos: 1, retain: true }
        );

        this.client.subscribe(`${this.baseTopic}/command`, { qos: 1 }, (err) => {
          if (err) {
            results.errors.push(`${this.deviceId}: subscribe error: ${err.message}`);
          }
        });

        resolve();
      });

      this.client.on("message", (topic, msg) => {
        try {
          const payload = JSON.parse(msg.toString());
          results.commandsReceived++;
          console.log(`[${this.deviceId}] Command received: ${payload.command_type}`);

          const ack = {
            command_id: payload.command_id,
            status: "completed",
            result: { executed: true, device: this.deviceId },
          };
          this.client.publish(`${this.baseTopic}/command-ack`, JSON.stringify(ack), { qos: 1 });
          results.acksPublished++;
        } catch (err) {
          results.errors.push(`${this.deviceId}: command parse error: ${err.message}`);
        }
      });

      this.client.on("reconnect", () => {
        results.reconnections++;
        console.log(`[${this.deviceId}] Reconnecting...`);
      });

      this.client.on("error", (err) => {
        results.errors.push(`${this.deviceId}: ${err.message}`);
        if (!this.connected) reject(err);
      });

      this.client.on("close", () => {
        if (this.connected) {
          this.connected = false;
          results.devicesDisconnected++;
        }
      });

      setTimeout(() => {
        if (!this.connected) reject(new Error(`${this.deviceId}: connection timeout`));
      }, 15000);
    });
  }

  startPublishing() {
    const gen = sensorGenerators[Math.floor(Math.random() * sensorGenerators.length)];
    this.publishTimer = setInterval(() => {
      if (!this.connected) return;
      const data = gen();
      this.client.publish(`${this.baseTopic}/telemetry`, JSON.stringify(data), { qos: 1 });
      results.telemetrySent++;
      this.messageCount++;
    }, PUBLISH_INTERVAL);
  }

  simulateDisconnect() {
    return new Promise((resolve) => {
      console.log(`[${this.deviceId}] Simulating disconnect...`);
      this.client.end(true, () => {
        this.connected = false;
        setTimeout(() => {
          console.log(`[${this.deviceId}] Reconnecting after simulated disconnect...`);
          this.connect().then(resolve).catch(resolve);
        }, 3000);
      });
    });
  }

  stop() {
    if (this.publishTimer) clearInterval(this.publishTimer);
    return new Promise((resolve) => {
      if (this.client && this.connected) {
        this.client.publish(
          `${this.baseTopic}/status`,
          JSON.stringify({ status: "offline", ts: new Date().toISOString() }),
          { qos: 1, retain: true },
          () => this.client.end(false, resolve)
        );
      } else {
        resolve();
      }
    });
  }
}

// ── Main ──────────────────────────────────────────────────────

async function run() {
  console.log("=== NexIoza MQTT Device Simulator ===");
  console.log(`Broker:   ${BROKER_URL}`);
  console.log(`Devices:  ${DEVICE_COUNT}`);
  console.log(`Interval: ${PUBLISH_INTERVAL}ms`);
  console.log(`Duration: ${DURATION_MS}ms`);
  console.log("");

  results.startTime = new Date().toISOString();
  const devices = [];

  for (let i = 1; i <= DEVICE_COUNT; i++) {
    devices.push(new SimulatedDevice(i));
  }

  // Phase 1: Connect all devices
  console.log("--- Phase 1: Connecting devices ---");
  const connectResults = await Promise.allSettled(devices.map((d) => d.connect()));
  const connected = connectResults.filter((r) => r.status === "fulfilled").length;
  const failed = connectResults.filter((r) => r.status === "rejected");
  failed.forEach((r) => results.errors.push(r.reason?.message || "connect failed"));
  console.log(`Connected: ${connected}/${DEVICE_COUNT}\n`);

  // Phase 2: Publish telemetry
  console.log("--- Phase 2: Publishing telemetry ---");
  devices.filter((d) => d.connected).forEach((d) => d.startPublishing());

  // Phase 3: Simulate disconnect/reconnect for first device
  if (devices.length > 0 && devices[0].connected) {
    setTimeout(async () => {
      console.log("\n--- Phase 3: Simulating disconnect/reconnect ---");
      await devices[0].simulateDisconnect();
      devices[0].startPublishing();
    }, DURATION_MS / 3);
  }

  // Wait for duration then stop
  await new Promise((r) => setTimeout(r, DURATION_MS));

  console.log("\n--- Phase 4: Stopping devices ---");
  await Promise.all(devices.map((d) => d.stop()));

  results.endTime = new Date().toISOString();

  // Print report
  console.log("\n=== TEST RESULTS ===");
  console.log(JSON.stringify(results, null, 2));

  const passed =
    results.devicesConnected > 0 &&
    results.telemetrySent > 0 &&
    results.errors.length === 0;

  console.log(`\nOverall: ${passed ? "PASS" : "FAIL"}`);
  process.exit(passed ? 0 : 1);
}

run().catch((err) => {
  console.error("Fatal error:", err);
  process.exit(1);
});
