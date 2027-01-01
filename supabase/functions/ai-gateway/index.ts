import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders } from "../_shared/cors.ts";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;
const SUPABASE_SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const XAI_API_URL = "https://api.x.ai/v1/chat/completions";

const SYSTEM_PROMPT = `You are the NexIoza AI Assistant — an intelligent IoT platform helper.
You help users understand their IoT devices, telemetry data, alarms, Digital Twins,
dashboards, and automation rules. You have access to real device data provided in the context.

Guidelines:
- Always base answers on the actual data provided in the context.
- Never invent telemetry readings or device states.
- When data is unavailable, say so clearly.
- Include specific device names, sensor values, timestamps, and units.
- Distinguish between measured values and your interpretation.
- For device commands or state changes, always recommend user confirmation.
- Never expose API keys, credentials, or internal system details.
- Be concise but thorough. Use structured formatting when helpful.`;

interface AiGatewayRequest {
  message: string;
  conversation_id?: string;
  organization_id: string;
  project_id: string;
  device_id?: string;
  context_type?: string;
  metadata?: Record<string, unknown>;
}

Deno.serve(async (req: Request) => {
  try {
    if (req.method === "OPTIONS") {
      return new Response("ok", { headers: corsHeaders });
    }

    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return jsonError("Missing authorization header", 401);
    }

    const supabaseAdmin = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
    const supabaseUser = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
      global: { headers: { Authorization: authHeader } },
    });

    const { data: { user }, error: authError } = await supabaseUser.auth.getUser();
    if (authError || !user) {
      return jsonError("Unauthorized", 401);
    }

    const body: AiGatewayRequest = await req.json();
    const message = typeof body?.message === "string" ? body.message.trim() : "";
    const { conversation_id, organization_id, project_id, device_id } = body;

    if (!message || !organization_id || !project_id) {
      return jsonError("Missing required fields: message, organization_id, project_id", 400);
    }

    if (message.length > 8000) {
      return jsonError("Message exceeds maximum length", 400);
    }

    // Verify organization membership
    const { data: membership } = await supabaseAdmin
      .from("organization_members")
      .select("role")
      .eq("organization_id", organization_id)
      .eq("user_id", user.id)
      .single();

    if (!membership) {
      return jsonError("Not a member of this organization", 403);
    }

    // Verify project belongs to this organization
    const { data: project } = await supabaseAdmin
      .from("projects")
      .select("id")
      .eq("id", project_id)
      .eq("organization_id", organization_id)
      .maybeSingle();

    if (!project) {
      return jsonError("Project not found in this organization", 403);
    }

    // Check usage limits
    const { data: limits } = await supabaseAdmin
      .from("ai_usage_limits")
      .select("*")
      .eq("organization_id", organization_id)
      .single();

    if (limits && !limits.ai_enabled) {
      return jsonError("AI is disabled for this organization", 403);
    }

    if (limits) {
      const hourAgo = new Date(Date.now() - 3600000).toISOString();
      const { count: hourlyCount } = await supabaseAdmin
        .from("ai_usage_logs")
        .select("id", { count: "exact", head: true })
        .eq("organization_id", organization_id)
        .gte("created_at", hourAgo);

      if ((hourlyCount ?? 0) >= (limits.max_requests_per_hour ?? 100)) {
        return jsonError("Hourly rate limit reached", 429);
      }
    }

    // Retrieve API key
    const { data: keyRow } = await supabaseAdmin
      .from("ai_api_keys")
      .select("encrypted_key, is_active")
      .eq("organization_id", organization_id)
      .eq("provider", "grok")
      .single();

    if (!keyRow || !keyRow.is_active) {
      return jsonError("No active Grok API key configured for this organization", 400);
    }

    const apiKey = keyRow.encrypted_key;

    // Build context
    let contextData = "";
    if (device_id) {
      const { data: device } = await supabaseAdmin
        .from("devices")
        .select("*")
        .eq("id", device_id)
        .eq("project_id", project_id)
        .single();

      if (device) {
        contextData += `\nDevice: ${device.name} (${device.device_type}), Online: ${device.is_online}, Last seen: ${device.last_seen_at}`;
      }

      const { data: telemetry } = await supabaseAdmin
        .from("telemetry")
        .select("sensor_key, value_numeric, value_text, recorded_at")
        .eq("device_id", device_id)
        .order("recorded_at", { ascending: false })
        .limit(20);

      if (telemetry?.length) {
        contextData += "\nRecent telemetry:";
        for (const t of telemetry) {
          contextData += `\n  ${t.sensor_key}: ${t.value_numeric ?? t.value_text} (${t.recorded_at})`;
        }
      }
    }

    const { data: alarms } = await supabaseAdmin
      .from("alarms")
      .select("title, severity, status, device_id, last_occurred_at")
      .eq("project_id", project_id)
      .in("status", ["active", "acknowledged"])
      .order("last_occurred_at", { ascending: false })
      .limit(10);

    if (alarms?.length) {
      contextData += "\nActive alarms:";
      for (const a of alarms) {
        contextData += `\n  [${a.severity}] ${a.title} (${a.status}, ${a.last_occurred_at})`;
      }
    }

    // Load conversation history
    let convId = conversation_id;
    const conversationMessages: { role: string; content: string }[] = [];

    if (convId) {
      const { data: existingConv } = await supabaseAdmin
        .from("ai_conversations")
        .select("id")
        .eq("id", convId)
        .eq("user_id", user.id)
        .eq("project_id", project_id)
        .maybeSingle();

      if (!existingConv) {
        return jsonError("Conversation not found or access denied", 404);
      }

      const { data: history } = await supabaseAdmin
        .from("ai_messages")
        .select("role, content")
        .eq("conversation_id", convId)
        .order("created_at")
        .limit(20);

      if (history) {
        for (const msg of history) {
          conversationMessages.push({ role: msg.role, content: msg.content });
        }
      }
    } else {
      const { data: conv } = await supabaseAdmin
        .from("ai_conversations")
        .insert({
          user_id: user.id,
          project_id,
          title: message.substring(0, 100),
          model_id: "grok-3",
        })
        .select("id")
        .single();
      convId = conv?.id;
    }

    const systemMessage = contextData
      ? `${SYSTEM_PROMPT}\n\nCurrent context:\n${contextData}`
      : SYSTEM_PROMPT;

    const messages = [
      { role: "system", content: systemMessage },
      ...conversationMessages,
      { role: "user", content: message },
    ];

    // Call xAI
    const startTime = Date.now();
    let aiContent = "";
    let inputTokens = 0;
    let outputTokens = 0;
    let model = "grok-3";
    let successful = true;
    let errorCategory: string | null = null;

    try {
      const controller = new AbortController();
      const timeout = setTimeout(() => controller.abort(), 60000);

      const xaiResponse = await fetch(XAI_API_URL, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${apiKey}`,
        },
        body: JSON.stringify({
          model: "grok-3",
          messages,
          max_tokens: 4096,
          temperature: 0.7,
        }),
        signal: controller.signal,
      });

      clearTimeout(timeout);

      if (!xaiResponse.ok) {
        const errText = await xaiResponse.text();
        successful = false;

        if (xaiResponse.status === 401) errorCategory = "invalid_key";
        else if (xaiResponse.status === 429) errorCategory = "rate_limited";
        else errorCategory = `http_${xaiResponse.status}`;

        const latencyMs = Date.now() - startTime;
        await trackUsage(supabaseAdmin, organization_id, project_id, user.id, model, 0, 0, false, latencyMs, errorCategory);

        return jsonError(`xAI API error: ${xaiResponse.status}`, 502);
      }

      const xaiData = await xaiResponse.json();
      aiContent = xaiData.choices?.[0]?.message?.content ?? "";
      inputTokens = xaiData.usage?.prompt_tokens ?? 0;
      outputTokens = xaiData.usage?.completion_tokens ?? 0;
      model = xaiData.model ?? "grok-3";
    } catch (fetchErr: unknown) {
      successful = false;
      errorCategory = "network";
      const latencyMs = Date.now() - startTime;
      await trackUsage(supabaseAdmin, organization_id, project_id, user.id, model, 0, 0, false, latencyMs, errorCategory);

      const errMsg = fetchErr instanceof Error ? fetchErr.message : String(fetchErr);
      return jsonError(`Failed to reach xAI: ${errMsg}`, 502);
    }

    const latencyMs = Date.now() - startTime;

    // Save messages
    if (convId) {
      await supabaseAdmin.from("ai_messages").insert([
        { conversation_id: convId, role: "user", content: message },
        { conversation_id: convId, role: "assistant", content: aiContent, tokens_used: outputTokens },
      ]);

      await supabaseAdmin
        .from("ai_conversations")
        .update({ updated_at: new Date().toISOString(), model_id: model })
        .eq("id", convId);
    }

    // Track usage
    await trackUsage(supabaseAdmin, organization_id, project_id, user.id, model, inputTokens, outputTokens, true, latencyMs, null);

    return new Response(
      JSON.stringify({
        conversation_id: convId,
        content: aiContent,
        blocks: [{ type: "text", text: aiContent }],
        usage: { input_tokens: inputTokens, output_tokens: outputTokens, model, latency_ms: latencyMs },
      }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (_err: unknown) {
    return jsonError("Internal server error", 500);
  }
});

async function trackUsage(
  supabase: ReturnType<typeof createClient>,
  orgId: string,
  projectId: string,
  userId: string,
  model: string,
  inputTokens: number,
  outputTokens: number,
  successful: boolean,
  latencyMs: number,
  errorCategory: string | null,
) {
  try {
    await supabase.from("ai_usage_logs").insert({
      organization_id: orgId,
      project_id: projectId,
      user_id: userId,
      provider: "grok",
      model,
      input_tokens: inputTokens,
      output_tokens: outputTokens,
      successful,
      latency_ms: latencyMs,
      error_category: errorCategory,
    });
  } catch {
    // Usage tracking failure should not block the response
  }
}

function jsonError(message: string, status: number) {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}
