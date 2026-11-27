const url = process.env.SUPABASE_URL;
const key = process.env.SUPABASE_SERVICE_KEY;

async function rpc(name, args) {
  if (!url || !key) throw new Error('database_not_configured');
  const base = url.replace(/\/+$/, '');
  const r = await fetch(`${base}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      apikey: key,
      authorization: `Bearer ${key}`,
    },
    body: JSON.stringify(args),
    signal: AbortSignal.timeout(8000),
  });
  if (!r.ok) throw new Error(`database_rpc_${r.status}`);
  const value = await r.json();
  const number = typeof value === 'number' ? value : Number(value);
  if (!Number.isFinite(number)) throw new Error('database_invalid_response');
  return number;
}

function deviceId(req) {
  const id = String(req.headers['x-device-id'] || '').toLowerCase();
  return /^[a-f0-9]{24}$/.test(id) ? id : null;
}

module.exports = { rpc, deviceId };
