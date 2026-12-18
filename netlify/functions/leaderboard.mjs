const headers = { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' };
const MODES = ['normal', 'winter'];
const parseMode = (v) => (v == null || v === '' ? 'normal' : String(v));
const json = (statusCode, body) => ({ statusCode, headers, body: JSON.stringify(body) });

export async function handler(event) {
  const url = process.env.SUPABASE_URL?.replace(/\/$/, '');
  const key = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!url || !key) return json(503, { error: 'Žebříček zatím není nakonfigurován.' });

  const callRpc = async (name, payload = {}) => {
    const response = await fetch(`${url}/rest/v1/rpc/${name}`, {
      method: 'POST',
      headers: {
        apikey: key,
        Authorization: `Bearer ${key}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(payload),
    });
    const raw = await response.text();
    if (!response.ok) throw new Error(`Supabase RPC ${name}: ${response.status} ${raw.slice(0, 300)}`);
    return raw ? JSON.parse(raw) : null;
  };

  try {
    if (event.httpMethod === 'GET') {
      const mode = parseMode(event.queryStringParameters?.mode);
      if (!MODES.includes(mode)) return json(400, { error: 'Neplatný režim.' });
      const result = await callRpc('get_public_leaderboard', { p_mode: mode });
      return json(200, result || { top: [] });
    }

    if (event.httpMethod !== 'POST') {
      return { statusCode: 405, headers: { ...headers, Allow: 'GET, POST' }, body: JSON.stringify({ error: 'Metoda není podporována.' }) };
    }

    if (!event.body || event.body.length > 2000) return json(400, { error: 'Neplatný požadavek.' });
    let input;
    try { input = JSON.parse(event.body); } catch { return json(400, { error: 'Neplatná data.' }); }

    const playerId = String(input.playerId || '').toLowerCase();
    const nickname = String(input.nickname || '').normalize('NFC').trim();
    const score = Number(input.score);
    const mode = parseMode(input.mode);
    if (!MODES.includes(mode)) return json(400, { error: 'Neplatný režim.' });
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/.test(playerId)) {
      return json(400, { error: 'Neplatná identifikace hráče.' });
    }
    if (nickname.length < 2 || nickname.length > 16 || !/^[\p{L}\p{N}_ -]+$/u.test(nickname)) {
      return json(400, { error: 'Přezdívka musí mít 2–16 znaků. Použij písmena, číslice, mezeru, pomlčku nebo podtržítko.' });
    }
    if (!Number.isSafeInteger(score) || score < 0 || score > 10000) {
      return json(400, { error: 'Skóre je mimo povolený rozsah.' });
    }

    const result = await callRpc('submit_leaderboard_score', {
      p_player_id: playerId,
      p_nickname: nickname,
      p_score: score,
      p_mode: mode,
    });
    return json(200, result);
  } catch (error) {
    console.error(error);
    return json(502, { error: 'Žebříček je dočasně nedostupný. Zkus to prosím později.' });
  }
}
