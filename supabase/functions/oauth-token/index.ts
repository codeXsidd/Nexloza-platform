import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const OAUTH_CLIENT_SECRET = Deno.env.get("OAUTH_CLIENT_SECRET") ?? "";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

function generateToken(): string {
  const bytes = new Uint8Array(32);
  crypto.getRandomValues(bytes);
  return Array.from(bytes, (b) => b.toString(16).padStart(2, "0")).join("");
}

async function hashToken(token: string): Promise<string> {
  const encoder = new TextEncoder();
  const data = encoder.encode(token);
  const hash = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(hash), (b) => b.toString(16).padStart(2, "0")).join("");
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const body = await req.formData().catch(() => null);
    const jsonBody = body ? null : await req.json().catch(() => ({}));

    const grantType = body?.get("grant_type")?.toString() ?? jsonBody?.grant_type;
    const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);

    if (grantType === "authorization_code") {
      const code = body?.get("code")?.toString() ?? jsonBody?.code;
      const clientId = body?.get("client_id")?.toString() ?? jsonBody?.client_id;
      const clientSecret = body?.get("client_secret")?.toString() ?? jsonBody?.client_secret;
      const redirectUri = body?.get("redirect_uri")?.toString() ?? jsonBody?.redirect_uri;

      if (!code || !clientId || !clientSecret || !redirectUri) {
        return new Response(JSON.stringify({ error: "invalid_request" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      if (clientSecret !== OAUTH_CLIENT_SECRET) {
        return new Response(JSON.stringify({ error: "invalid_client" }), {
          status: 401,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const { data: codeRecord, error: codeErr } = await supabase
        .from("oauth_authorization_codes")
        .select("*")
        .eq("code", code)
        .eq("used", false)
        .single();

      if (codeErr || !codeRecord) {
        return new Response(JSON.stringify({ error: "invalid_grant" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      if (new Date(codeRecord.expires_at) < new Date()) {
        return new Response(JSON.stringify({ error: "expired_grant" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      if (codeRecord.client_id !== clientId || codeRecord.redirect_uri !== redirectUri) {
        return new Response(JSON.stringify({ error: "invalid_grant" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      await supabase
        .from("oauth_authorization_codes")
        .update({ used: true })
        .eq("id", codeRecord.id);

      const accessToken = generateToken();
      const refreshToken = generateToken();
      const expiresIn = 3600;
      const expiresAt = new Date(Date.now() + expiresIn * 1000);

      const provider = clientId.startsWith("amzn") ? "alexa" : "google_home";

      const { data: orgMember } = await supabase
        .from("organization_members")
        .select("organization_id")
        .eq("user_id", codeRecord.user_id)
        .limit(1)
        .single();

      await supabase.from("external_account_links").upsert({
        user_id: codeRecord.user_id,
        organization_id: orgMember?.organization_id ?? codeRecord.user_id,
        provider,
        access_token_hash: await hashToken(accessToken),
        refresh_token_encrypted: await hashToken(refreshToken),
        token_expires_at: expiresAt.toISOString(),
        is_active: true,
        linked_at: new Date().toISOString(),
      }, { onConflict: "user_id,provider" });

      return new Response(JSON.stringify({
        access_token: accessToken,
        token_type: "Bearer",
        expires_in: expiresIn,
        refresh_token: refreshToken,
      }), {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    if (grantType === "refresh_token") {
      const refreshToken = body?.get("refresh_token")?.toString() ?? jsonBody?.refresh_token;
      if (!refreshToken) {
        return new Response(JSON.stringify({ error: "invalid_request" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const tokenHash = await hashToken(refreshToken);
      const { data: link, error: linkErr } = await supabase
        .from("external_account_links")
        .select("*")
        .eq("refresh_token_encrypted", tokenHash)
        .eq("is_active", true)
        .single();

      if (linkErr || !link) {
        return new Response(JSON.stringify({ error: "invalid_grant" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const newAccessToken = generateToken();
      const newRefreshToken = generateToken();
      const expiresIn = 3600;
      const expiresAt = new Date(Date.now() + expiresIn * 1000);

      await supabase.from("external_account_links").update({
        access_token_hash: await hashToken(newAccessToken),
        refresh_token_encrypted: await hashToken(newRefreshToken),
        token_expires_at: expiresAt.toISOString(),
      }).eq("id", link.id);

      return new Response(JSON.stringify({
        access_token: newAccessToken,
        token_type: "Bearer",
        expires_in: expiresIn,
        refresh_token: newRefreshToken,
      }), {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    return new Response(JSON.stringify({ error: "unsupported_grant_type" }), {
      status: 400,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (e) {
    return new Response(JSON.stringify({ error: (e as Error).message }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
