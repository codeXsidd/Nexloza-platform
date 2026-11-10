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

    const { organization_id, provider } = await req.json();
    if (!organization_id) return jsonError("Missing organization_id", 400);

    const providerName = provider ?? "grok";

    // Verify admin role
    const { data: membership } = await supabaseAdmin
      .from("organization_members")
      .select("role")
      .eq("organization_id", organization_id)
      .eq("user_id", user.id)
      .single();

    if (!membership || !["admin", "owner"].includes(membership.role)) {
      return jsonError("Only organization admins can validate API keys", 403);
    }

    // Get stored key
    const { data: keyRow } = await supabaseAdmin
      .from("ai_api_keys")
      .select("encrypted_key, key_hint, is_active")
      .eq("organization_id", organization_id)
      .eq("provider", providerName)
      .single();

    if (!keyRow) {
      return new Response(
        JSON.stringify({
          organization_id,
          provider: providerName,
          is_configured: false,
          status: "not_configured",
        }),
        { status: 200, headers: { "Content-Type": "application/json" } },
      );
    }

    // Test the key
    let validated = false;
    let status = "invalid";
    try {
      const testResponse = await fetch("https://api.x.ai/v1/chat/completions", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${keyRow.encrypted_key}`,
        },
        body: JSON.stringify({
          model: "grok-3",
          messages: [{ role: "user", content: "Hello" }],
          max_tokens: 5,
        }),
      });

      if (testResponse.ok) {
        validated = true;
        status = "active";
      } else if (testResponse.status === 401) {
        status = "invalid";
      } else if (testResponse.status === 429) {
        status = "rate_limited";
      } else {
        status = "error";
      }
    } catch {
      status = "unavailable";
    }

    // Update validation timestamp
    if (validated) {
      await supabaseAdmin
        .from("ai_api_keys")
        .update({ validated_at: new Date().toISOString() })
        .eq("organization_id", organization_id)
        .eq("provider", providerName);
    }

    return new Response(
      JSON.stringify({
        organization_id,
        provider: providerName,
        is_configured: true,
        validated_at: validated ? new Date().toISOString() : null,
        status,
        key_hint: keyRow.key_hint,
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
