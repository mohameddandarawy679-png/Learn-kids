const { rpc, deviceId } = require('../lib/db');
module.exports = async (req, res) => {
  if (req.method !== 'GET') {
    res.setHeader('Allow', 'GET');
    return res.status(405).json({ error: 'method_not_allowed' });
  }
  const id = deviceId(req);
  if (!id) return res.status(400).json({ error: 'bad_device' });
  try {
    return res.status(200).json({ credits: await rpc('get_credits', { d: id }) });
  } catch (_) {
    return res.status(503).json({ error: 'db_unavailable' });
  }
};
