'use strict';
// Driver browser sungguhan (Chromium via Playwright). Dibutuhkan karena "browser security" InfinityFree
// menantang klien tanpa JavaScript: browser asli lolos otomatis dengan cara biasa
// (menjalankan JS dan menyimpan cookie). Tidak ada penyamaran identitas dan tidak ada upaya
// menembus proteksi: bila verifikasi tidak lolos, hasilnya dicatat sebagai INCONCLUSIVE.

function mapError(e) {
  const m = String((e && e.message) || e);
  const err = new Error(m.split('\n')[0]);
  if (/ERR_NAME_NOT_RESOLVED|ENOTFOUND/i.test(m)) err.kind = 'dns';
  else if (/ERR_CONNECTION|ERR_ADDRESS|ECONNREFUSED|ECONNRESET/i.test(m)) err.kind = 'connection';
  else if (/ERR_CERT|SSL|TLS/i.test(m)) err.kind = 'tls';
  else if (/Timeout|timed out/i.test(m)) err.kind = 'timeout';
  else err.kind = 'other';
  return err;
}

async function createDriver({ markers, challengeWaitMs = 20000, navTimeoutMs = 30000, playwright } = {}) {
  const { chromium } = playwright || require('playwright');
  const { looksLikeChallenge } = require('./check');
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext();
  // Hemat jatah "hit" hosting: gambar/media/font tidak dimuat (tidak diperlukan untuk pemeriksaan).
  await context.route('**/*', (route) =>
    ['image', 'media', 'font'].includes(route.request().resourceType()) ? route.abort() : route.continue());
  const page = await context.newPage();
  page.setDefaultNavigationTimeout(navTimeoutMs);
  let origin = null;

  return {
    async openPage(url) {
      let resp;
      try {
        resp = await page.goto(url, { waitUntil: 'domcontentloaded' });
      } catch (e) {
        throw mapError(e);
      }
      origin = new URL(page.url()).origin;
      // Beri waktu browser menyelesaikan verifikasi hosting (JS + cookie + muat ulang otomatis).
      const deadline = Date.now() + challengeWaitMs;
      let html = '';
      for (;;) {
        try { html = await page.content(); } catch (e) { html = ''; } // halaman sedang berpindah
        if (!looksLikeChallenge(html, markers) || Date.now() >= deadline) break;
        await page.waitForTimeout(1000);
      }
      let bodyText = '';
      try { bodyText = await page.evaluate(() => document.body ? document.body.innerText : ''); } catch (e) { /* abaikan */ }
      const status = looksLikeChallenge(html, markers) ? (resp ? resp.status() : 0) : await lastStatus(page, resp);
      return { status, html: html.slice(0, 20000), bodyText: bodyText.slice(0, 20000), title: await page.title().catch(() => '') };
    },

    async fetchApi(path) {
      const url = new URL(path, origin).toString();
      try {
        return await page.evaluate(async (u) => {
          const r = await fetch(u, { credentials: 'same-origin', headers: { Accept: 'application/json' } });
          return { status: r.status, contentType: r.headers.get('content-type') || '', body: (await r.text()).slice(0, 20000) };
        }, url);
      } catch (e) {
        throw mapError(e);
      }
    },

    async close() { await browser.close(); },
  };
}

// Status HTTP dokumen terakhir (setelah kemungkinan muat ulang oleh verifikasi hosting).
async function lastStatus(page, firstResp) {
  try {
    const nav = await page.evaluate(() => {
      const e = performance.getEntriesByType('navigation')[0];
      return e && typeof e.responseStatus === 'number' ? e.responseStatus : 0;
    });
    if (nav) return nav;
  } catch (e) { /* abaikan */ }
  return firstResp ? firstResp.status() : 0;
}

module.exports = { createDriver, mapError };
