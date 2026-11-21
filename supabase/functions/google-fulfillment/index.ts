import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

interface GoogleIntent {
  requestId: string;
  inputs: Array<{ intent: string; payload?: Record<string, unknown> }>;
}

async function hashToken(token: string): Promise<string> {
  const data = new TextEncoder().encode(token);
  const hash = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(hash), (b) => b.toString(16).padStart(2, "0")).join("");
}

async function resolveUser(supabase: ReturnType<typeof createClient>, token: string) {
  const tokenHash = await hashToken(token);
  const { data: link } = await supabase
    .from("external_account_links")
    .select("*")
    .eq("access_token_hash", tokenHash)
    .eq("provider", "google_home")
    .eq("is_active", true)
    .single();
  if (!link || new Date(link.token_expires_at) < new Date()) return null;
  return link;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);

  try {
    const authHeader = req.headers.get("Authorization");
    const token = authHeader?.replace("Bearer ", "") ?? "";

    const body: GoogleIntent = await req.json();
    const requestId = body.requestId;
    const intent = body.inputs?.[0]?.intent;
    const payload = body.inputs?.[0]?.payload;

    // DISCONNECT doesn't require token validation — it's a cleanup signal
    if (intent === "action.devices.DISCONNECT") {
      if (token) {
        const link = await resolveUser(supabase, token);
        if (link) {
          await supabase.from("external_account_links").update({ is_active: false, unlinked_at: new Date().toISOString() }).eq("id", link.id);
        }
      }
      return new Response("{}", { headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }

    const link = await resolveUser(supabase, token);
    if (!link) {
      return new Response(JSON.stringify({ requestId, payload: { errorCode: "authExpired" } }), {
        status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // SYNC — return all linked devices
    if (intent === "action.devices.SYNC") {
      const { data: mappings } = await supabase
        .from("external_device_mappings")
        .select("*, devices:device_id(id, name, device_type, is_online, is_virtual)")
        .eq("link_id", link.id)
        .eq("is_enabled", true);

      const devices = (mappings ?? [])
        .filter((m: Record<string, unknown>) => !(m.devices as Record<string, unknown>)?.is_virtual)
        .map((m: Record<string, unknown>) => {
          const dev = m.devices as Record<string, unknown>;
          const caps = (m.capabilities ?? []) as string[];
          return {
            id: m.external_endpoint_id,
            type: mapDeviceType(dev?.device_type as string),
            traits: buildTraits(caps),
            name: { defaultNames: [dev?.name ?? "Device"], name: dev?.name ?? "Device", nicknames: [dev?.name ?? "Device"] },
            willReportState: true,
            deviceInfo: { manufacturer: "NexIoza", model: (dev?.device_type as string) ?? "generic", hwVersion: "1.0", swVersion: "1.0" },
          };
        });

      return new Response(JSON.stringify({ requestId, payload: { agentUserId: link.user_id, devices } }), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // QUERY — report current device states
    if (intent === "action.devices.QUERY") {
      const queryDevices = ((payload?.devices ?? []) as Array<{ id: string }>);
      const deviceStates: Record<string, Record<string, unknown>> = {};

      for (const qd of queryDevices) {
        const { data: mapping } = await supabase
          .from("external_device_mappings")
          .select("device_id")
          .eq("external_endpoint_id", qd.id)
          .eq("link_id", link.id)
          .single();

        if (!mapping) {
          deviceStates[qd.id] = { online: false, status: "ERROR", errorCode: "deviceNotFound" };
          continue;
        }

        const { data: device } = await supabase.from("devices").select("is_online").eq("id", mapping.device_id).single();
        const { data: twin } = await supabase.from("device_twin_state").select("reported_state").eq("device_id", mapping.device_id).single();

        const state: Record<string, unknown> = {
          online: device?.is_online ?? false,
          status: device?.is_online ? "SUCCESS" : "OFFLINE",
          on: twin?.reported_state?.power ?? false,
        };

        if (twin?.reported_state?.brightness !== undefined) {
          state.brightness = twin.reported_state.brightness;
        }
        if (twin?.reported_state?.color !== undefined) {
          state.color = twin.reported_state.color;
        }
        if (twin?.reported_state?.temperature !== undefined) {
          state.thermostatTemperatureAmbient = twin.reported_state.temperature;
        }

        deviceStates[qd.id] = state;
      }

      return new Response(JSON.stringify({ requestId, payload: { devices: deviceStates } }), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // EXECUTE — process device commands
    if (intent === "action.devices.EXECUTE") {
      const commands = ((payload?.commands ?? []) as Array<{ devices: Array<{ id: string }>; execution: Array<{ command: string; params: Record<string, unknown> }> }>);
      const resultCommands: Array<{ ids: string[]; status: string; states?: Record<string, unknown>; errorCode?: string }> = [];

      for (const cmd of commands) {
        for (const exec of cmd.execution) {
          const ids: string[] = [];
          const successStates: Record<string, unknown> = {};

          for (const dev of cmd.devices) {
            const { data: mapping } = await supabase
              .from("external_device_mappings")
              .select("device_id")
              .eq("external_endpoint_id", dev.id)
              .eq("link_id", link.id)
              .single();

            if (!mapping) {
              resultCommands.push({ ids: [dev.id], status: "ERROR", errorCode: "deviceNotFound" });
              continue;
            }

            const { commandType, commandPayload, stateUpdate } = mapGoogleCommand(exec.command, exec.params);

            await supabase.functions.invoke("device-command", {
              body: { device_id: mapping.device_id, command_type: commandType, payload: commandPayload },
            });

            await logCommand(supabase, link.user_id, mapping.device_id, "google_home", exec.command, commandType, commandPayload);

            ids.push(dev.id);
            Object.assign(successStates, stateUpdate);
          }

          if (ids.length > 0) {
            resultCommands.push({ ids, status: "SUCCESS", states: { ...successStates, online: true } });
          }
        }
      }

      return new Response(JSON.stringify({ requestId, payload: { commands: resultCommands } }), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    return new Response(JSON.stringify({ requestId, payload: { errorCode: "notSupported" } }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (e) {
    return new Response(JSON.stringify({ requestId: "error", payload: { errorCode: "hardError", debugString: (e as Error).message } }), {
      status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});

function mapDeviceType(deviceType?: string): string {
  const map: Record<string, string> = {
    light: "action.devices.types.LIGHT", fan: "action.devices.types.FAN",
    smartPlug: "action.devices.types.OUTLET", smart_plug: "action.devices.types.OUTLET",
    switch: "action.devices.types.SWITCH", relay: "action.devices.types.SWITCH",
    heater: "action.devices.types.THERMOSTAT", cooler: "action.devices.types.THERMOSTAT",
    lock: "action.devices.types.LOCK", valve: "action.devices.types.VALVE",
    sensor: "action.devices.types.SENSOR",
  };
  return map[deviceType ?? ""] ?? "action.devices.types.SWITCH";
}

function buildTraits(capabilities: string[]): string[] {
  const traits = ["action.devices.traits.OnOff"];
  if (capabilities.includes("brightness")) traits.push("action.devices.traits.Brightness");
  if (capabilities.includes("color")) traits.push("action.devices.traits.ColorSetting");
  if (capabilities.includes("percentage")) traits.push("action.devices.traits.FanSpeed");
  if (capabilities.includes("temperature")) traits.push("action.devices.traits.TemperatureSetting");
  if (capabilities.includes("lock")) traits.push("action.devices.traits.LockUnlock");
  if (capabilities.includes("open_close")) traits.push("action.devices.traits.OpenClose");
  return traits;
}

function mapGoogleCommand(command: string, params: Record<string, unknown>): { commandType: string; commandPayload: Record<string, unknown>; stateUpdate: Record<string, unknown> } {
  switch (command) {
    case "action.devices.commands.OnOff": {
      const on = params.on as boolean;
      return { commandType: on ? "power_on" : "power_off", commandPayload: { power: on }, stateUpdate: { on } };
    }
    case "action.devices.commands.BrightnessAbsolute": {
      const brightness = params.brightness as number;
      return { commandType: "set_brightness", commandPayload: { brightness }, stateUpdate: { brightness } };
    }
    case "action.devices.commands.ColorAbsolute": {
      const color = params.color as Record<string, unknown>;
      return { commandType: "set_color", commandPayload: { color }, stateUpdate: { color } };
    }
    case "action.devices.commands.SetFanSpeed": {
      const fanSpeed = params.fanSpeed as string;
      return { commandType: "set_percentage", commandPayload: { percentage: parseInt(fanSpeed) || 50 }, stateUpdate: { currentFanSpeedSetting: fanSpeed } };
    }
    case "action.devices.commands.LockUnlock": {
      const lock = params.lock as boolean;
      return { commandType: lock ? "lock" : "unlock", commandPayload: { locked: lock }, stateUpdate: { isLocked: lock } };
    }
    case "action.devices.commands.ThermostatTemperatureSetpoint": {
      const temp = params.thermostatTemperatureSetpoint as number;
      return { commandType: "set_temperature", commandPayload: { temperature: temp }, stateUpdate: { thermostatTemperatureSetpoint: temp } };
    }
    default:
      return { commandType: "custom", commandPayload: params, stateUpdate: {} };
  }
}

async function logCommand(supabase: ReturnType<typeof createClient>, userId: string, deviceId: string, source: string, intentType: string, commandType: string, payload: unknown) {
  await supabase.from("voice_command_log").insert({
    user_id: userId, device_id: deviceId, source, intent_type: intentType,
    command_type: commandType, payload, result_status: "submitted",
  }).catch(() => {});
}
