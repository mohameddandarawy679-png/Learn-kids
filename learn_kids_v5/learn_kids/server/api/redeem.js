const { rpc, deviceId } = require('../lib/db');
module.exports = async (req, res) => {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'method_not_allowed' });
  }
  const id = deviceId(req);
  const code = String((req.body || {}).code || '').trim().toUpperCase();
  if (!id || !/^[A-Z0-9]{6,20}$/.test(code)) {
    return res.status(400).json({ error: 'bad_request' });
  }
  try {
    const credits = await rpc('redeem_code', { d: id, c: code });
    if (credits < 0) return res.status(404).json({ error: 'bad_code' });
    return res.status(200).json({ credits });
  } catch (_) {
    return res.status(503).json({ error: 'db_unavailable' });
  }
};
