import "jsr:@supabase/functions-js/edge-runtime.d.ts";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "apikey, x-client-info, content-type, x-device-id", "Access-Control-Allow-Methods": "POST, OPTIONS" };
const json = (status: number, data: unknown) => new Response(JSON.stringify(data), { status, headers: { ...cors, "Content-Type": "application/json" } });
Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const PUBLIC_KEY = "sb_publishable_RUcYtbFL0jk673L_QdI98g_7VhqPlih";
  if (req.headers.get("apikey") !== PUBLIC_KEY) return json(401, { error: "unauthorized" });
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });
  const id = (req.headers.get("x-device-id") || "").toLowerCase();
  let body: Record<string, unknown>;
  try { body = await req.json(); } catch (_) { return json(400, { error: "bad_request" }); }
  const code = String(body.code || "").trim().toUpperCase();
  if (!/^[a-f0-9]{24}$/.test(id) || !/^[A-Z0-9]{6,20}$/.test(code)) return json(400, { error: "bad_request" });
  try {
    const url = Deno.env.get("SUPABASE_URL")!;
    const key = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") || "{}").default || Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const r = await fetch(`${url}/rest/v1/rpc/redeem_code`, { method: "POST", headers: { "Content-Type": "application/json", apikey: key, }, body: JSON.stringify({ d: id, c: code }) });
    if (!r.ok) throw new Error("db");
    const credits = Number(await r.json());
    return credits < 0 ? json(404, { error: "bad_code" }) : json(200, { credits });
  } catch (_) { return json(503, { error: "db_unavailable" }); }
});
