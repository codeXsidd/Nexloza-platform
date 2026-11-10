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

    // Verify org membership
    const { data: membership } = await supabaseAdmin
      .from("organization_members")
      .select("role")
      .eq("organization_id", organization_id)
      .eq("user_id", user.id)
      .single();

    if (!membership) {
      return jsonError("Not a member of this organization", 403);
    }

    // Get key info (never return the actual key)
    const { data: keyRow } = await supabaseAdmin
      .from("ai_api_keys")
      .select("key_hint, is_active, validated_at, created_at, updated_at")
      .eq("organization_id", organization_id)
      .eq("provider", providerName)
      .single();

    if (!keyRow || !keyRow.is_active) {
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

    return new Response(
      JSON.stringify({
        organization_id,
        provider: providerName,
        is_configured: true,
        validated_at: keyRow.validated_at,
        status: keyRow.validated_at ? "active" : "invalid",
        key_hint: keyRow.key_hint,
        created_at: keyRow.created_at,
        updated_at: keyRow.updated_at,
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
