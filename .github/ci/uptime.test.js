// Uji pemeriksa uptime. Bagian 1 (logika) selalu jalan; bagian 2 (browser sungguhan) hanya jalan
// bila paket "playwright" + Chromium tersedia, selain itu dilewati.
// Jalankan: node .github/ci/uptime.test.js
const assert = require('assert');
const http = require('http');
const path = require('path');
const check = require(path.join(__dirname, '../uptime/check.js'));
const { loadConfig } = require(path.join(__dirname, '../uptime/run.js'));

const CFG = { siteUrl: 'https://x.test', apiPaths: ['/backend/api/cafe.php'], expectText: 'Caf[eé]|Acala', attempts: 2, retryDelayMs: 0, markers: check.DEFAULT_MARKERS };
const GOOD_PAGE = { status: 200, html: '<html>Café Acala</html>', bodyText: 'Café Acala beranda', title: 'Café Acala' };
const GOOD_API = { status: 200, body: JSON.stringify({ success: true, message: 'ok', data: { nama: 'Acala' } }) };
const CHALLENGE = '<html><body>This site requires Javascript to work, please enable Javascript</body></html>';
const noSleep = async () => {};
const fake = (page, api) => ({
  openPage: async () => { if (page instanceof Error) throw page; return page; },
  fetchApi: async () => { if (api instanceof Error) throw api; return api; },
});
const run = (page, api, cfg = CFG) => check.runWithRetry(fake(page, api), cfg, noSleep);
const connErr = (kind) => Object.assign(new Error('net::ERR_X'), { kind });

let n = 0;
const test = async (name, fn) => { await fn(); n++; console.log('  ok -', name); };

(async () => {
  console.log('Bagian 1: logika klasifikasi');
  await test('normal -> OK', async () => {
    const r = await run(GOOD_PAGE, GOOD_API);
    assert.strictEqual(r.verdict, 'OK');
    assert.deepStrictEqual(r.results.map((x) => x.status), ['OK', 'OK']);
  });
  await test('DNS/koneksi/timeout -> FAIL DOWN_CONNECTION; API dilewati', async () => {
    for (const k of ['dns', 'connection', 'timeout', 'tls']) {
      const r = await run(connErr(k), GOOD_API);
      assert.strictEqual(r.verdict, 'FAIL');
      assert.strictEqual(r.results[0].status, 'DOWN_CONNECTION');
      assert.strictEqual(r.results[1].status, 'SKIPPED');
    }
  });
  await test('halaman 503 -> FAIL DOWN_HTTP_5XX', async () => {
    const r = await run({ ...GOOD_PAGE, status: 503 }, GOOD_API);
    assert.strictEqual(r.verdict, 'FAIL'); assert.strictEqual(r.results[0].status, 'DOWN_HTTP_5XX');
  });
  await test('halaman 200 tapi isi salah -> FAIL CONTENT_MISMATCH (HTTP 200 saja tidak cukup)', async () => {
    const r = await run({ status: 200, html: '<html>Account Suspended</html>', bodyText: 'Account Suspended', title: 'Suspended' }, GOOD_API);
    assert.strictEqual(r.results[0].status, 'CONTENT_MISMATCH'); assert.strictEqual(r.verdict, 'FAIL');
  });
  await test('halaman 404 -> FAIL HTTP_ERROR_4XX', async () => {
    assert.strictEqual((await run({ ...GOOD_PAGE, status: 404 }, GOOD_API)).results[0].status, 'HTTP_ERROR_4XX');
  });
  await test('halaman verifikasi hosting -> INCONCLUSIVE (bukan FAIL); API dilewati', async () => {
    const r = await run({ status: 200, html: CHALLENGE, bodyText: 'This site requires Javascript to work', title: '' }, GOOD_API);
    assert.strictEqual(r.verdict, 'INCONCLUSIVE');
    assert.strictEqual(r.results[0].status, 'BLOCKED_BY_HOST'); assert.strictEqual(r.results[1].status, 'SKIPPED');
  });
  await test('403/429 tanpa penanda -> BLOCKED_BY_HOST (INCONCLUSIVE)', async () => {
    for (const s of [403, 429]) assert.strictEqual((await run({ ...GOOD_PAGE, status: s }, GOOD_API)).verdict, 'INCONCLUSIVE');
  });
  await test('API 500 dengan error_code -> FAIL API_ERROR_5XX, kode ikut dilaporkan', async () => {
    const r = await run(GOOD_PAGE, { status: 500, body: JSON.stringify({ success: false, error_code: 'SYS-5001', data: null }) });
    assert.strictEqual(r.verdict, 'FAIL'); assert.strictEqual(r.results[1].status, 'API_ERROR_5XX');
    assert.ok(r.results[1].detail.includes('SYS-5001'));
  });
  await test('API 200 tapi HTML / bukan {success:true,data} -> FAIL API_BAD_RESPONSE', async () => {
    assert.strictEqual((await run(GOOD_PAGE, { status: 200, body: '<html>oops</html>' })).results[1].status, 'API_BAD_RESPONSE');
    assert.strictEqual((await run(GOOD_PAGE, { status: 200, body: '{"success":false,"data":null}' })).results[1].status, 'API_BAD_RESPONSE');
    assert.strictEqual((await run(GOOD_PAGE, { status: 200, body: '{"success":true}' })).results[1].status, 'API_BAD_RESPONSE');
  });
  await test('API 404 -> API_NOT_FOUND; API dijawab halaman verifikasi -> INCONCLUSIVE; fetch gagal -> API_UNREACHABLE', async () => {
    assert.strictEqual((await run(GOOD_PAGE, { status: 404, body: '' })).results[1].status, 'API_NOT_FOUND');
    assert.strictEqual((await run(GOOD_PAGE, { status: 200, body: CHALLENGE })).verdict, 'INCONCLUSIVE');
    assert.strictEqual((await run(GOOD_PAGE, connErr('connection'))).results[1].status, 'API_UNREACHABLE');
  });
  await test('gagal lalu pulih pada percobaan ke-2 -> OK dan ditandai flaky', async () => {
    let calls = 0;
    const driver = { openPage: async () => { if (calls++ === 0) throw connErr('timeout'); return GOOD_PAGE; }, fetchApi: async () => GOOD_API };
    const r = await check.runWithRetry(driver, CFG, noSleep);
    assert.strictEqual(r.verdict, 'OK'); assert.strictEqual(r.flaky, true); assert.strictEqual(r.attempts.length, 2);
  });
  await test('gagal terus -> FAIL setelah semua percobaan', async () => {
    const r = await run(connErr('dns'), GOOD_API);
    assert.strictEqual(r.attempts.length, 2); assert.strictEqual(r.verdict, 'FAIL');
  });
  await test('loadConfig: validasi SITE_URL dan nilai bawaan', async () => {
    assert.throws(() => loadConfig({ SITE_URL: 'bukan-url' }));
    assert.throws(() => loadConfig({ SITE_URL: 'ftp://x.y' }));
    const c = loadConfig({ SITE_URL: 'https://acalacne.page.gd/' });
    assert.strictEqual(c.siteUrl, 'https://acalacne.page.gd');
    assert.deepStrictEqual(c.apiPaths, ['/backend/api/cafe.php', '/backend/api/operating_hours.php']);
    assert.ok(loadConfig({ SITE_URL: 'https://a.b', CHALLENGE_MARKERS: 'foo|bar' }).markers.includes('bar'));
  });

  // ---------- Bagian 2: browser sungguhan terhadap server lokal ----------
  let playwright = null;
  try { playwright = require('playwright'); } catch (e) { /* tidak terpasang */ }
  if (!playwright) { console.log('Bagian 2 dilewati (playwright tidak terpasang)'); console.log(n + ' pengujian lulus'); return; }

  console.log('Bagian 2: Chromium sungguhan vs server lokal yang meniru hosting');
  const { createDriver } = require(path.join(__dirname, '../uptime/playwright_driver.js'));
  const SCRIPT_PASS = "<script>document.cookie='__test=ok; path=/'; location.reload();</script>";
  let mode = 'healthy';
  const server = http.createServer((req, res) => {
    const cookie = req.headers.cookie || '';
    const send = (code, type, body) => { res.writeHead(code, { 'Content-Type': type }); res.end(body); };
    if (mode === 'challenge_pass' && !cookie.includes('__test=ok')) return send(200, 'text/html', `<html><body>This site requires Javascript to work, please enable Javascript ${SCRIPT_PASS}</body></html>`);
    if (mode === 'challenge_stuck') return send(200, 'text/html', '<html><body>This site requires Javascript to work, please enable Javascript</body></html>');
    if (req.url.startsWith('/backend/api/')) {
      if (mode === 'api_500') return send(500, 'application/json', JSON.stringify({ success: false, message: 'Terjadi kesalahan pada server', error_code: 'SYS-5001', data: null }));
      if (mode === 'api_html') return send(200, 'text/html', '<html>Fatal error</html>');
      return send(200, 'application/json', JSON.stringify({ success: true, message: 'ok', data: { nama: 'Café Acala' } }));
    }
    if (mode === 'page_503') return send(503, 'text/html', '<html>maintenance</html>');
    if (mode === 'wrong_content') return send(200, 'text/html', '<html><title>Parked</title>domain parked</html>');
    return send(200, 'text/html; charset=utf-8', '<html><head><title>Café Acala</title></head><body><h1>Café Acala</h1></body></html>');
  });
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  const port = server.address().port;
  const cfg = { ...CFG, siteUrl: `http://127.0.0.1:${port}`, apiPaths: ['/backend/api/cafe.php'], attempts: 1 };
  const withDriver = async (m, fn, waitMs = 8000) => {
    mode = m;
    const d = await createDriver({ markers: check.DEFAULT_MARKERS, challengeWaitMs: waitMs, navTimeoutMs: 8000, playwright });
    try { return await fn(d); } finally { await d.close(); }
  };
  const verdictOf = (m, c = cfg, wait) => withDriver(m, (d) => check.runWithRetry(d, c, noSleep), wait);

  try {
    await test('browser: situs sehat -> OK (halaman + API)', async () => {
      const r = await verdictOf('healthy'); assert.deepStrictEqual(r.results.map((x) => x.status), ['OK', 'OK']);
    });
    await test('browser: verifikasi hosting yang lolos setelah JS+cookie -> OK (bukan BLOCKED)', async () => {
      const r = await verdictOf('challenge_pass'); assert.strictEqual(r.verdict, 'OK', JSON.stringify(r.results));
    });
    await test('browser: verifikasi tidak pernah lolos -> INCONCLUSIVE', async () => {
      const r = await verdictOf('challenge_stuck', cfg, 2500); assert.strictEqual(r.verdict, 'INCONCLUSIVE');
    });
    await test('browser: API 500 -> FAIL API_ERROR_5XX (SYS-5001)', async () => {
      const r = await verdictOf('api_500'); assert.strictEqual(r.results[1].status, 'API_ERROR_5XX'); assert.ok(r.results[1].detail.includes('SYS-5001'));
    });
    await test('browser: API mengembalikan HTML -> FAIL API_BAD_RESPONSE', async () => {
      assert.strictEqual((await verdictOf('api_html')).results[1].status, 'API_BAD_RESPONSE');
    });
    await test('browser: halaman 503 -> FAIL DOWN_HTTP_5XX', async () => {
      assert.strictEqual((await verdictOf('page_503')).results[0].status, 'DOWN_HTTP_5XX');
    });
    await test('browser: halaman 200 berisi hal lain -> FAIL CONTENT_MISMATCH', async () => {
      assert.strictEqual((await verdictOf('wrong_content')).results[0].status, 'CONTENT_MISMATCH');
    });
    await test('browser: server mati / domain tak ada -> FAIL DOWN_CONNECTION', async () => {
      const closedPort = port + 1 > 65000 ? port - 1 : port + 1;
      const c1 = { ...cfg, siteUrl: `http://127.0.0.1:${closedPort}` };
      assert.strictEqual((await verdictOf('healthy', c1)).results[0].status, 'DOWN_CONNECTION');
      const c2 = { ...cfg, siteUrl: 'http://nama-tidak-ada-acala.invalid' };
      assert.strictEqual((await verdictOf('healthy', c2)).results[0].status, 'DOWN_CONNECTION');
    });
  } finally {
    server.close();
  }
  console.log(n + ' pengujian lulus');
})().catch((e) => { console.error('GAGAL:', e && e.stack || e); process.exit(1); });
