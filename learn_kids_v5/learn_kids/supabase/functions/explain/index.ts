import "jsr:@supabase/functions-js/edge-runtime.d.ts";
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "apikey, x-client-info, content-type, x-device-id",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};
function json(status: number, body: unknown) {
  return new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } });
}
function deviceId(req: Request) {
  const id = (req.headers.get("x-device-id") || "").toLowerCase();
  return /^[a-f0-9]{24}$/.test(id) ? id : null;
}
Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });
  const id = deviceId(req);
  if (!id) return json(400, { error: "bad_device" });
  let body: Record<string, unknown>;
  try { body = await req.json(); } catch (_) { return json(400, { error: "bad_request" }); }
  const image = body.image;
  const grade = String(body.grade || "").trim();
  const subject = String(body.subject || "").trim();
  if (typeof image !== "string" || image.length < 100 || image.length > 4000000 || image.length % 4 !== 0 || !/^[A-Za-z0-9+/]+={0,2}$/.test(image)) return json(400, { error: "bad_image" });
  if (!grade || grade.length > 30 || !subject || subject.length > 60) return json(400, { error: "bad_learning_context" });
  try {
    const response = await fetch("https://learn-kids-saidy.vercel.app/api/gemini", {
      method: "POST",
      headers: { "Content-Type": "application/json", "x-device-id": id },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(60000),
    });
    const responseBody = await response.text();
    return new Response(responseBody, {
      status: response.status,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (_) {
    return json(502, { error: "ai_proxy_unavailable" });
  }
});
