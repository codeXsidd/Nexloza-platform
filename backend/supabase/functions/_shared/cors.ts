const allowedOrigin = Deno.env.get("CORS_ALLOWED_ORIGIN") || "*";

export const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": allowedOrigin,
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, x-api-key, x-api-secret, content-type",
  "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE, OPTIONS",
};

export function corsResponse(): Response {
  return new Response(null, { status: 204, headers: corsHeaders });
}
