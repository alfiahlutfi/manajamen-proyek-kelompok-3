'use strict';
// Logika pemeriksaan uptime Café Ácala (murni, tanpa jaringan sendiri; jaringan lewat "driver").
// Tujuan: MEMBEDAKAN
//   - website/API benar-benar bermasalah  -> FAIL
//   - hosting memblokir pemeriksa otomatis -> INCONCLUSIVE (bukan berarti down)
//   - semuanya normal                      -> OK
// HTTP 200 saja TIDAK cukup: isi respons diperiksa (teks halaman, JSON {success:true,data}).

// Penanda halaman verifikasi browser InfinityFree. Jika bentuk halamannya berbeda dari yang tercantum,
// tambahkan penanda baru lewat env CHALLENGE_MARKERS (dipisah tanda |), lihat docs/UPTIME_MONITORING.md.
const DEFAULT_MARKERS = ['requires javascript to work', '/aes.js', 'slowaes', '__test='];

const FAIL_STATUSES = new Set([
  'DOWN_CONNECTION', 'DOWN_HTTP_5XX', 'HTTP_ERROR_4XX', 'CONTENT_MISMATCH',
  'API_ERROR_5XX', 'API_BAD_RESPONSE', 'API_NOT_FOUND', 'API_UNREACHABLE',
]);

function looksLikeChallenge(text, markers = DEFAULT_MARKERS) {
  const t = String(text || '').slice(0, 20000).toLowerCase();
  return markers.some((m) => t.includes(String(m).toLowerCase()));
}

function classifyFrontend(page, cfg) {
  const text = `${page.title || ''}\n${page.bodyText || ''}`;
  if (looksLikeChallenge(page.html || page.bodyText, cfg.markers)) {
    return { status: 'BLOCKED_BY_HOST', detail: 'halaman verifikasi browser hosting tidak terlewati (bukan bukti website down)' };
  }
  if (page.status >= 500) return { status: 'DOWN_HTTP_5XX', detail: `HTTP ${page.status}` };
  if (page.status === 403 || page.status === 429) {
    return { status: 'BLOCKED_BY_HOST', detail: `HTTP ${page.status}: kemungkinan pembatasan hosting terhadap akses otomatis` };
  }
  if (page.status >= 400) return { status: 'HTTP_ERROR_4XX', detail: `HTTP ${page.status}` };
  if (!new RegExp(cfg.expectText, 'i').test(text)) {
    return { status: 'CONTENT_MISMATCH', detail: `HTTP ${page.status} tetapi teks "${cfg.expectText}" tidak ditemukan` };
  }
  return { status: 'OK', detail: `HTTP ${page.status}` };
}

function classifyApi(res, cfg) {
  if (looksLikeChallenge(res.body, cfg.markers)) {
    return { status: 'BLOCKED_BY_HOST', detail: 'API dijawab halaman verifikasi hosting (bukan bukti API error)' };
  }
  let json = null;
  try { json = JSON.parse(res.body); } catch (e) { /* bukan JSON */ }
  const code = json && typeof json.error_code === 'string' ? ` error_code=${json.error_code}` : '';

  if (res.status >= 500) return { status: 'API_ERROR_5XX', detail: `HTTP ${res.status}${code}` };
  if (res.status === 403 || res.status === 429) {
    return { status: 'BLOCKED_BY_HOST', detail: `HTTP ${res.status}: kemungkinan pembatasan hosting` };
  }
  if (res.status === 404) return { status: 'API_NOT_FOUND', detail: 'HTTP 404: periksa API_PATHS / lokasi folder backend' };
  if (res.status !== 200) return { status: 'API_BAD_RESPONSE', detail: `HTTP ${res.status}${code}` };
  if (json === null) return { status: 'API_BAD_RESPONSE', detail: 'HTTP 200 tetapi isinya bukan JSON' };
  if (json.success !== true || !('data' in json)) {
    return { status: 'API_BAD_RESPONSE', detail: `HTTP 200 tetapi bukan {success:true,data}${code}` };
  }
  return { status: 'OK', detail: 'HTTP 200, JSON {success:true,data}' };
}

function describeError(e) {
  const kind = (e && e.kind) || 'other';
  return `${kind}: ${String((e && e.message) || e).split('\n')[0].slice(0, 160)}`;
}

/** Satu putaran: halaman publik lalu tiap endpoint API (dari konteks halaman yang sama). */
async function runOnce(driver, cfg) {
  const results = [];
  let page;
  const t0 = Date.now();
  try {
    page = await driver.openPage(cfg.siteUrl);
  } catch (e) {
    results.push({ target: 'frontend', status: 'DOWN_CONNECTION', detail: describeError(e), ms: Date.now() - t0 });
    for (const p of cfg.apiPaths) results.push({ target: p, status: 'SKIPPED', detail: 'frontend tidak terjangkau' });
    return results;
  }
  results.push({ target: 'frontend', ...classifyFrontend(page, cfg), ms: Date.now() - t0 });

  const frontendBlocked = results[0].status === 'BLOCKED_BY_HOST';
  for (const p of cfg.apiPaths) {
    if (frontendBlocked) { results.push({ target: p, status: 'SKIPPED', detail: 'frontend diblokir verifikasi hosting' }); continue; }
    const t1 = Date.now();
    try {
      const res = await driver.fetchApi(p);
      results.push({ target: p, ...classifyApi(res, cfg), ms: Date.now() - t1 });
    } catch (e) {
      results.push({ target: p, status: 'API_UNREACHABLE', detail: describeError(e), ms: Date.now() - t1 });
    }
  }
  return results;
}

function overall(results) {
  if (results.some((r) => FAIL_STATUSES.has(r.status))) return 'FAIL';
  if (results.some((r) => r.status === 'BLOCKED_BY_HOST')) return 'INCONCLUSIVE';
  return 'OK';
}

/** Ulangi bila gagal (mengurangi alarm palsu akibat gangguan sesaat). */
async function runWithRetry(driver, cfg, sleep = (ms) => new Promise((r) => setTimeout(r, ms))) {
  const attempts = [];
  for (let i = 1; i <= cfg.attempts; i++) {
    const results = await runOnce(driver, cfg);
    const verdict = overall(results);
    attempts.push({ attempt: i, verdict, results });
    if (verdict === 'OK') break;
    if (i < cfg.attempts) await sleep(cfg.retryDelayMs);
  }
  const last = attempts[attempts.length - 1];
  return { verdict: last.verdict, results: last.results, attempts, flaky: last.verdict === 'OK' && attempts.length > 1 };
}

module.exports = { DEFAULT_MARKERS, FAIL_STATUSES, looksLikeChallenge, classifyFrontend, classifyApi, runOnce, overall, runWithRetry };
