import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

Deno.serve(async (req: Request) => {
  try {
    if (req.method === "OPTIONS") {
      return new Response("ok", {
        headers: {
          "Access-Control-Allow-Origin": "*",
          "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
        },
      });
    }

    const authHeader = req.headers.get("Authorization");
    if (!authHeader) return jsonError("Missing authorization", 401);

    const supabaseUser = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY, {
      global: { headers: { Authorization: authHeader } },
    });
    const supabaseAdmin = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);

    const { data: { user }, error: authError } = await supabaseUser.auth.getUser();
    if (authError || !user) return jsonError("Unauthorized", 401);

    const { organization_id, provider, api_key } = await req.json();
    if (!organization_id || !api_key) {
      return jsonError("Missing organization_id or api_key", 400);
    }

    // Verify admin role
    const { data: membership } = await supabaseAdmin
      .from("organization_members")
      .select("role")
      .eq("organization_id", organization_id)
      .eq("user_id", user.id)
      .single();

    if (!membership || !["admin", "owner"].includes(membership.role)) {
      return jsonError("Only organization admins can manage API keys", 403);
    }

    // Validate key format
    if (typeof api_key !== "string" || api_key.length < 10) {
      return jsonError("Invalid API key format", 400);
    }

    const keyHint = api_key.slice(-4);
    const providerName = provider ?? "grok";

    // Validate key by making a test request to xAI
    let validated = false;
    try {
      const testResponse = await fetch("https://api.x.ai/v1/chat/completions", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${api_key}`,
        },
        body: JSON.stringify({
          model: "grok-3",
          messages: [{ role: "user", content: "Hello" }],
          max_tokens: 5,
        }),
      });
      validated = testResponse.ok;
    } catch {
      // Validation failed but we still save — user can re-validate
    }

    // Upsert the key (encrypted_key stores the key — in production use Vault)
    const { error: upsertError } = await supabaseAdmin
      .from("ai_api_keys")
      .upsert(
        {
          organization_id,
          provider: providerName,
          encrypted_key: api_key,
          key_hint: keyHint,
          is_active: true,
          validated_at: validated ? new Date().toISOString() : null,
          created_by: user.id,
          updated_at: new Date().toISOString(),
        },
        { onConflict: "organization_id,provider" },
      );

    if (upsertError) return jsonError(`Failed to save key: ${upsertError.message}`, 500);

    return new Response(
      JSON.stringify({
        organization_id,
        provider: providerName,
        is_configured: true,
        validated_at: validated ? new Date().toISOString() : null,
        status: validated ? "active" : "invalid",
        key_hint: keyHint,
      }),
      { status: 200, headers: { "Content-Type": "application/json" } },
    );
  } catch (err: unknown) {
    const errMsg = err instanceof Error ? err.message : String(err);
    return jsonError(`Internal error: ${errMsg}`, 500);
  }
});

function jsonError(message: string, status: number) {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}
