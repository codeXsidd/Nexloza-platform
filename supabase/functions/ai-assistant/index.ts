import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders } from "../_shared/cors.ts";

const SYSTEM_PROMPT = `You are NexIoza AI Assistant — an expert IoT assistant built into the NexIoza platform.
You help users understand their IoT devices, sensor readings, automations, and troubleshoot issues.
You can analyze telemetry data, suggest automations, generate firmware code, and explain device connectivity.
Always be helpful, concise, and safety-conscious. Never execute destructive actions without user confirmation.
When generating code, use proper Arduino/PlatformIO syntax for ESP32/ESP8266.`;

// AWS Signature V4 implementation for Bedrock
async function signAWS(
  method: string,
  url: string,
  body: string,
  region: string,
  service: string,
  accessKey: string,
  secretKey: string
): Promise<Record<string, string>> {
  const encoder = new TextEncoder();

  async function hmac(
    key: ArrayBuffer | Uint8Array,
    message: string
  ): Promise<ArrayBuffer> {
    const cryptoKey = await crypto.subtle.importKey(
      "raw",
      key instanceof ArrayBuffer ? new Uint8Array(key) : key,
      { name: "HMAC", hash: "SHA-256" },
      false,
      ["sign"]
    );
    return crypto.subtle.sign("HMAC", cryptoKey, encoder.encode(message));
  }

  async function sha256(data: string): Promise<string> {
    const hash = await crypto.subtle.digest(
      "SHA-256",
      encoder.encode(data)
    );
    return Array.from(new Uint8Array(hash))
      .map((b) => b.toString(16).padStart(2, "0"))
      .join("");
  }

  const parsedUrl = new URL(url);
  const now = new Date();
  const dateStamp = now.toISOString().replace(/[-:]/g, "").split(".")[0] + "Z";
  const dateOnly = dateStamp.substring(0, 8);
  const credentialScope = `${dateOnly}/${region}/${service}/aws4_request`;

  const payloadHash = await sha256(body);

  const canonicalHeaders =
    `content-type:application/json\n` +
    `host:${parsedUrl.host}\n` +
    `x-amz-content-sha256:${payloadHash}\n` +
    `x-amz-date:${dateStamp}\n`;

  const signedHeaders = "content-type;host;x-amz-content-sha256;x-amz-date";

  const canonicalRequest = [
    method,
    parsedUrl.pathname,
    parsedUrl.search ? parsedUrl.search.substring(1) : "",
    canonicalHeaders,
    signedHeaders,
    payloadHash,
  ].join("\n");

  const stringToSign = [
    "AWS4-HMAC-SHA256",
    dateStamp,
    credentialScope,
    await sha256(canonicalRequest),
  ].join("\n");

  const kDate = await hmac(encoder.encode("AWS4" + secretKey), dateOnly);
  const kRegion = await hmac(kDate, region);
  const kService = await hmac(kRegion, service);
  const kSigning = await hmac(kService, "aws4_request");
  const signatureBytes = await hmac(kSigning, stringToSign);
  const signature = Array.from(new Uint8Array(signatureBytes))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");

  return {
    "Content-Type": "application/json",
    "X-Amz-Date": dateStamp,
    "X-Amz-Content-Sha256": payloadHash,
    Authorization: `AWS4-HMAC-SHA256 Credential=${accessKey}/${credentialScope}, SignedHeaders=${signedHeaders}, Signature=${signature}`,
  };
}

async function callBedrock(
  messages: { role: string; content: string }[],
  systemPrompt: string
): Promise<string> {
  const region = Deno.env.get("BEDROCK_REGION") || "us-east-1";
  const modelId =
    Deno.env.get("BEDROCK_MODEL_ID") || "us.anthropic.claude-sonnet-4-20250514";
  const accessKey = Deno.env.get("AWS_ACCESS_KEY_ID");
  const secretKey = Deno.env.get("AWS_SECRET_ACCESS_KEY");

  if (!accessKey || !secretKey) {
    throw new Error("BEDROCK_NOT_CONFIGURED");
  }

  const endpoint = `https://bedrock-runtime.${region}.amazonaws.com/model/${encodeURIComponent(modelId)}/invoke`;
  const body = JSON.stringify({
    anthropic_version: "bedrock-2023-05-31",
    max_tokens: 2048,
    system: systemPrompt,
    messages: messages.map((m) => ({ role: m.role, content: m.content })),
  });

  const headers = await signAWS(
    "POST",
    endpoint,
    body,
    region,
    "bedrock",
    accessKey,
    secretKey
  );

  const response = await fetch(endpoint, {
    method: "POST",
    headers,
    body,
  });

  if (!response.ok) {
    const errText = await response.text();
    throw new Error(`Bedrock API error: ${response.status} — ${errText}`);
  }

  const data = await response.json();
  return data.content?.[0]?.text || "No response generated.";
}

async function callGrok(
  messages: { role: string; content: string }[],
  systemPrompt: string
): Promise<string> {
  const apiKey = Deno.env.get("XAI_API_KEY");
  if (!apiKey) {
    throw new Error("GROK_NOT_CONFIGURED");
  }

  const model = Deno.env.get("XAI_MODEL_ID") || "grok-3";

  const response = await fetch("https://api.x.ai/v1/chat/completions", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${apiKey}`,
    },
    body: JSON.stringify({
      model,
      messages: [{ role: "system", content: systemPrompt }, ...messages],
      max_tokens: 2048,
    }),
  });

  if (!response.ok) {
    const err = await response.text();
    throw new Error(`Grok API error: ${response.status} — ${err}`);
  }

  const data = await response.json();
  return data.choices?.[0]?.message?.content || "No response generated.";
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_ANON_KEY")!,
      { global: { headers: { Authorization: authHeader } } }
    );

    const {
      data: { user },
    } = await supabase.auth.getUser();
    if (!user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const body = await req.json();
    const message = typeof body?.message === "string" ? body.message.trim() : "";
    const conversation_id =
      typeof body?.conversation_id === "string" && body.conversation_id.trim()
        ? body.conversation_id.trim()
        : undefined;
    const project_id =
      typeof body?.project_id === "string" && body.project_id.trim()
        ? body.project_id.trim()
        : undefined;
    const provider =
      typeof body?.provider === "string" && body.provider.trim()
        ? body.provider.trim().toLowerCase()
        : undefined;

    if (!message) {
      return new Response(JSON.stringify({ error: "message required" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    if (message.length > 8000) {
      return new Response(JSON.stringify({ error: "message exceeds maximum length" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const selectedProvider = provider || "grok";
    if (selectedProvider !== "grok") {
      return new Response(
        JSON.stringify({ error: "Only the Grok runtime AI provider is enabled" }),
        {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    let projectContext = "";
    if (project_id) {
      const { data: project, error: projectError } = await supabase
        .from("projects")
        .select("id, name, category, description")
        .eq("id", project_id)
        .maybeSingle();

      if (projectError || !project) {
        return new Response(JSON.stringify({ error: "Project not found or access denied" }), {
          status: 403,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const { data: devices } = await supabase
        .from("devices")
        .select("name, device_type, hardware_platform, is_online")
        .eq("project_id", project_id)
        .limit(20);

      projectContext = `\nUser's project: ${project.name} (${project.category}). ${project.description || ""}`;
      if (devices && devices.length > 0) {
        projectContext += `\nDevices: ${devices
          .map(
            (d: any) =>
              `${d.name} (${d.hardware_platform}, ${d.is_online ? "online" : "offline"})`
          )
          .join(", ")}`;
      }
    }

    const systemPrompt = SYSTEM_PROMPT + projectContext;

    let conversationMessages: { role: string; content: string }[] = [];
    let verifiedConvId: string | undefined;

    if (conversation_id) {
      let convQuery = supabase
        .from("ai_conversations")
        .select("id, user_id, project_id")
        .eq("id", conversation_id)
        .eq("user_id", user.id);

      if (project_id) {
        convQuery = convQuery.eq("project_id", project_id);
      }

      const { data: existingConv, error: convError } = await convQuery.maybeSingle();
      if (convError || !existingConv) {
        return new Response(
          JSON.stringify({ error: "Conversation not found or access denied" }),
          {
            status: 404,
            headers: { ...corsHeaders, "Content-Type": "application/json" },
          }
        );
      }

      verifiedConvId = existingConv.id;

      const { data: history } = await supabase
        .from("ai_messages")
        .select("role, content")
        .eq("conversation_id", verifiedConvId)
        .order("created_at")
        .limit(20);
      if (history) {
        conversationMessages = history.filter(
          (m: any) => m.role === "user" || m.role === "assistant"
        );
      }
    }

    conversationMessages.push({ role: "user", content: message });

    let assistantContent: string;
    let actualProvider = "grok";

    try {
      assistantContent = await callGrok(conversationMessages, systemPrompt);
    } catch (err: any) {
      if (err.message === "GROK_NOT_CONFIGURED") {
        assistantContent =
          "Grok (xAI) is not configured yet. To enable AI responses:\n\n" +
          "1. Get an API key from the xAI console\n" +
          "2. Set XAI_API_KEY in your Supabase Edge Function secrets\n" +
          "3. Optionally set XAI_MODEL_ID (default: grok-3)";
        actualProvider = "fallback";
      } else {
        assistantContent = "Sorry, the AI service is temporarily unavailable. Please try again later.";
        actualProvider = "error";
      }
    }

    let convId = verifiedConvId;
    if (!convId) {
      const { data: conv } = await supabase
        .from("ai_conversations")
        .insert({
          user_id: user.id,
          project_id: project_id ?? null,
          title: message.substring(0, 100),
          model_id: actualProvider,
        })
        .select("id")
        .single();
      convId = conv?.id;
    }

    if (convId) {
      await supabase.from("ai_messages").insert([
        { conversation_id: convId, role: "user", content: message },
        { conversation_id: convId, role: "assistant", content: assistantContent },
      ]);
    }

    return new Response(
      JSON.stringify({
        conversation_id: convId,
        role: "assistant",
        content: assistantContent,
        provider: actualProvider,
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  } catch (err) {
    return new Response(JSON.stringify({ error: "Internal server error" }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
