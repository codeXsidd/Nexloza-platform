import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

interface AlexaDirective {
  directive: {
    header: { namespace: string; name: string; messageId: string; correlationToken?: string; payloadVersion: string };
    endpoint?: { endpointId: string; scope?: { type: string; token: string } };
    payload: Record<string, unknown>;
  };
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
    .eq("provider", "alexa")
    .eq("is_active", true)
    .single();
  if (!link || new Date(link.token_expires_at) < new Date()) return null;
  return link;
}

function makeResponse(namespace: string, name: string, messageId: string, payload: unknown, endpoint?: unknown, context?: unknown) {
  const resp: Record<string, unknown> = {
    event: {
      header: { namespace, name, messageId: crypto.randomUUID(), payloadVersion: "3", correlationToken: messageId },
      payload,
    },
  };
  if (endpoint) (resp.event as Record<string, unknown>).endpoint = endpoint;
  if (context) resp.context = context;
  return resp;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);

  try {
    const body: AlexaDirective = await req.json();
    const { header, endpoint, payload } = body.directive;
    const ns = header.namespace;
    const name = header.name;
    const msgId = header.messageId;

    // AcceptGrant — account linking confirmation
    if (ns === "Alexa.Authorization" && name === "AcceptGrant") {
      return new Response(JSON.stringify(makeResponse("Alexa.Authorization", "AcceptGrant.Response", msgId, {})), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Extract bearer token
    const token = endpoint?.scope?.token ?? (payload as Record<string, unknown>)?.scope?.token as string;
    if (!token) {
      return new Response(JSON.stringify(makeResponse("Alexa", "ErrorResponse", msgId, { type: "INVALID_AUTHORIZATION_CREDENTIAL", message: "Missing token" })), {
        status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const link = await resolveUser(supabase, token);
    if (!link) {
      return new Response(JSON.stringify(makeResponse("Alexa", "ErrorResponse", msgId, { type: "EXPIRED_AUTHORIZATION_CREDENTIAL", message: "Token expired or invalid" })), {
        status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Discover
    if (ns === "Alexa.Discovery" && name === "Discover") {
      const { data: mappings } = await supabase
        .from("external_device_mappings")
        .select("*, devices:device_id(id, name, device_type, is_online, is_virtual)")
        .eq("link_id", link.id)
        .eq("is_enabled", true);

      const endpoints = (mappings ?? [])
        .filter((m: Record<string, unknown>) => !(m.devices as Record<string, unknown>)?.is_virtual)
        .map((m: Record<string, unknown>) => {
          const dev = m.devices as Record<string, unknown>;
          return {
            endpointId: m.external_endpoint_id,
            manufacturerName: "NexIoza",
            friendlyName: dev?.name ?? "Device",
            description: `NexIoza ${dev?.device_type ?? "device"}`,
            displayCategories: mapDeviceCategory(dev?.device_type as string),
            capabilities: [
              { type: "AlexaInterface", interface: "Alexa", version: "3" },
              { type: "AlexaInterface", interface: "Alexa.PowerController", version: "3", properties: { supported: [{ name: "powerState" }], proactivelyReported: true, retrievable: true } },
              ...(m.capabilities as unknown[])?.includes("brightness") ? [{ type: "AlexaInterface", interface: "Alexa.BrightnessController", version: "3", properties: { supported: [{ name: "brightness" }], proactivelyReported: true, retrievable: true } }] : [],
              ...(m.capabilities as unknown[])?.includes("percentage") ? [{ type: "AlexaInterface", interface: "Alexa.PercentageController", version: "3", properties: { supported: [{ name: "percentage" }], proactivelyReported: true, retrievable: true } }] : [],
              ...(m.capabilities as unknown[])?.includes("color") ? [{ type: "AlexaInterface", interface: "Alexa.ColorController", version: "3", properties: { supported: [{ name: "color" }], proactivelyReported: true, retrievable: true } }] : [],
              { type: "AlexaInterface", interface: "Alexa.EndpointHealth", version: "3", properties: { supported: [{ name: "connectivity" }], proactivelyReported: true, retrievable: true } },
            ],
          };
        });

      return new Response(JSON.stringify({
        event: {
          header: { namespace: "Alexa.Discovery", name: "Discover.Response", messageId: crypto.randomUUID(), payloadVersion: "3" },
          payload: { endpoints },
        },
      }), { headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }

    // Resolve device for control/query directives
    const endpointId = endpoint?.endpointId;
    if (!endpointId) {
      return new Response(JSON.stringify(makeResponse("Alexa", "ErrorResponse", msgId, { type: "NO_SUCH_ENDPOINT", message: "No endpoint specified" })), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { data: mapping } = await supabase
      .from("external_device_mappings")
      .select("*")
      .eq("external_endpoint_id", endpointId)
      .eq("link_id", link.id)
      .single();

    if (!mapping) {
      return new Response(JSON.stringify(makeResponse("Alexa", "ErrorResponse", msgId, { type: "NO_SUCH_ENDPOINT", message: "Device not found" })), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const deviceId = mapping.device_id;

    // PowerController
    if (ns === "Alexa.PowerController") {
      const isOn = name === "TurnOn";
      await supabase.functions.invoke("device-command", {
        body: { device_id: deviceId, command_type: isOn ? "power_on" : "power_off", payload: { power: isOn } },
      });
      await logCommand(supabase, link.user_id, deviceId, "alexa", "PowerController", name, { power: isOn });

      return new Response(JSON.stringify(makeResponse("Alexa", "Response", msgId, {},
        { endpointId, scope: { type: "BearerToken", token } },
        { properties: [{ namespace: "Alexa.PowerController", name: "powerState", value: isOn ? "ON" : "OFF", timeOfSample: new Date().toISOString(), uncertaintyInMilliseconds: 500 }] }
      )), { headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }

    // BrightnessController
    if (ns === "Alexa.BrightnessController" && name === "SetBrightness") {
      const brightness = (payload as Record<string, number>).brightness ?? 100;
      await supabase.functions.invoke("device-command", {
        body: { device_id: deviceId, command_type: "set_brightness", payload: { brightness } },
      });
      await logCommand(supabase, link.user_id, deviceId, "alexa", "BrightnessController", name, { brightness });

      return new Response(JSON.stringify(makeResponse("Alexa", "Response", msgId, {},
        { endpointId, scope: { type: "BearerToken", token } },
        { properties: [{ namespace: "Alexa.BrightnessController", name: "brightness", value: brightness, timeOfSample: new Date().toISOString(), uncertaintyInMilliseconds: 500 }] }
      )), { headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }

    // PercentageController
    if (ns === "Alexa.PercentageController" && name === "SetPercentage") {
      const percentage = (payload as Record<string, number>).percentage ?? 100;
      await supabase.functions.invoke("device-command", {
        body: { device_id: deviceId, command_type: "set_percentage", payload: { percentage } },
      });
      await logCommand(supabase, link.user_id, deviceId, "alexa", "PercentageController", name, { percentage });

      return new Response(JSON.stringify(makeResponse("Alexa", "Response", msgId, {},
        { endpointId, scope: { type: "BearerToken", token } },
        { properties: [{ namespace: "Alexa.PercentageController", name: "percentage", value: percentage, timeOfSample: new Date().toISOString(), uncertaintyInMilliseconds: 500 }] }
      )), { headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }

    // ReportState
    if (ns === "Alexa" && name === "ReportState") {
      const { data: device } = await supabase.from("devices").select("*").eq("id", deviceId).single();
      const { data: twin } = await supabase.from("device_twin_state").select("*").eq("device_id", deviceId).single();

      const properties = [
        { namespace: "Alexa.PowerController", name: "powerState", value: twin?.reported_state?.power ? "ON" : "OFF", timeOfSample: new Date().toISOString(), uncertaintyInMilliseconds: 1000 },
        { namespace: "Alexa.EndpointHealth", name: "connectivity", value: { value: device?.is_online ? "OK" : "UNREACHABLE" }, timeOfSample: new Date().toISOString(), uncertaintyInMilliseconds: 0 },
      ];

      if (twin?.reported_state?.brightness !== undefined) {
        properties.push({ namespace: "Alexa.BrightnessController", name: "brightness", value: twin.reported_state.brightness, timeOfSample: new Date().toISOString(), uncertaintyInMilliseconds: 1000 });
      }

      return new Response(JSON.stringify({
        event: { header: { namespace: "Alexa", name: "StateReport", messageId: crypto.randomUUID(), correlationToken: msgId, payloadVersion: "3" }, endpoint: { endpointId }, payload: {} },
        context: { properties },
      }), { headers: { ...corsHeaders, "Content-Type": "application/json" } });
    }

    return new Response(JSON.stringify(makeResponse("Alexa", "ErrorResponse", msgId, { type: "INVALID_DIRECTIVE", message: `Unsupported: ${ns}.${name}` })), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (e) {
    return new Response(JSON.stringify({ event: { header: { namespace: "Alexa", name: "ErrorResponse", messageId: crypto.randomUUID(), payloadVersion: "3" }, payload: { type: "INTERNAL_ERROR", message: (e as Error).message } } }), {
      status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});

function mapDeviceCategory(deviceType?: string): string[] {
  const map: Record<string, string[]> = {
    light: ["LIGHT"], fan: ["FAN"], smartPlug: ["SMARTPLUG"], smart_plug: ["SMARTPLUG"],
    switch: ["SWITCH"], heater: ["THERMOSTAT"], cooler: ["THERMOSTAT"], lock: ["SMARTLOCK"],
    sensor: ["TEMPERATURE_SENSOR"], relay: ["SWITCH"],
  };
  return map[deviceType ?? ""] ?? ["OTHER"];
}

async function logCommand(supabase: ReturnType<typeof createClient>, userId: string, deviceId: string, source: string, intentType: string, commandType: string, payload: unknown) {
  await supabase.from("voice_command_log").insert({
    user_id: userId, device_id: deviceId, source, intent_type: intentType,
    command_type: commandType, payload, result_status: "submitted",
  }).catch(() => {});
}
