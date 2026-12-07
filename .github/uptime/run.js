'use strict';
// Pemeriksa uptime terjadwal (dijalankan GitHub Actions: .github/workflows/uptime.yml).
// Kode keluar: 0 = OK atau INCONCLUSIVE (diblokir hosting), 1 = FAIL (website/API bermasalah).
//
// Env: SITE_URL (wajib, tanpa path), API_PATHS (dipisah koma), EXPECT_TEXT, ATTEMPTS, RETRY_DELAY_SEC,
//      CHALLENGE_WAIT_SEC, CHALLENGE_MARKERS (tambahan, dipisah |), NOTIFY_WEBHOOK_URL (opsional).
const fs = require('fs');
const { DEFAULT_MARKERS, runWithRetry } = require('./check');
const { createDriver } = require('./playwright_driver');

function loadConfig(env = process.env) {
  const siteUrl = String(env.SITE_URL || '').trim().replace(/\/+$/, '');
  let u;
  try { u = new URL(siteUrl); } catch (e) { throw new Error('SITE_URL tidak valid (contoh: https://namasitus.page.gd)'); }
  if (u.protocol !== 'https:' && u.protocol !== 'http:') throw new Error('SITE_URL harus http(s)');
  const extra = String(env.CHALLENGE_MARKERS || '').split('|').map((s) => s.trim()).filter(Boolean);
  const apiPaths = String(env.API_PATHS || '/backend/api/cafe.php,/backend/api/operating_hours.php')
    .split(',').map((s) => s.trim()).filter(Boolean);
  return {
    siteUrl: u.origin + (u.pathname === '/' ? '' : u.pathname),
    apiPaths,
    expectText: env.EXPECT_TEXT || 'Caf[eé]|Acala|Ácala',
    attempts: Math.max(1, Math.min(4, Number(env.ATTEMPTS) || 2)),
    retryDelayMs: (Number(env.RETRY_DELAY_SEC) || 30) * 1000,
    challengeWaitMs: (Number(env.CHALLENGE_WAIT_SEC) || 20) * 1000,
    markers: DEFAULT_MARKERS.concat(extra),
    webhook: env.NOTIFY_WEBHOOK_URL || '',
  };
}

const ICON = { OK: '✅', INCONCLUSIVE: '⚠️', FAIL: '❌' };

function summary(cfg, out) {
  const lines = [`## Uptime Café Ácala: ${ICON[out.verdict]} ${out.verdict}`, '', `Situs: \`${cfg.siteUrl}\` · percobaan: ${out.attempts.length}${out.flaky ? ' (sempat gagal lalu pulih)' : ''}`, '',
    '| Target | Status | Detail | ms |', '|---|---|---|---|'];
  for (const r of out.results) lines.push(`| ${r.target} | ${r.status} | ${r.detail} | ${r.ms ?? ''} |`);
  if (out.verdict === 'INCONCLUSIVE') lines.push('', '> Hosting menahan pemeriksa otomatis. Ini **bukan** bukti website down; cek manual lewat browser.');
  return lines.join('\n');
}

async function notify(cfg, out) {
  if (!cfg.webhook || out.verdict !== 'FAIL') return;
  const bad = out.results.filter((r) => r.status !== 'OK' && r.status !== 'SKIPPED').map((r) => `${r.target}: ${r.status} (${r.detail})`).join('\n');
  const text = `Café Ácala bermasalah (${cfg.siteUrl})\n${bad}`;
  try {
    await fetch(cfg.webhook, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ content: text, text }) });
  } catch (e) {
    console.log('::warning::Notifikasi webhook gagal terkirim');
  }
}

async function main() {
  const cfg = loadConfig();
  const driver = await createDriver({ markers: cfg.markers, challengeWaitMs: cfg.challengeWaitMs });
  let out;
  try { out = await runWithRetry(driver, cfg); } finally { await driver.close(); }

  for (const r of out.results) console.log(`${r.status.padEnd(16)} ${r.target}  ${r.detail}`);
  const md = summary(cfg, out);
  console.log('\n' + md);
  if (process.env.GITHUB_STEP_SUMMARY) fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY, md + '\n');
  if (out.verdict === 'FAIL') console.log('::error title=Uptime Café Ácala::Website atau API bermasalah, lihat ringkasan job');
  if (out.verdict === 'INCONCLUSIVE') console.log('::warning title=Uptime Café Ácala::Pemeriksaan otomatis ditahan hosting; hasil tidak dapat disimpulkan (bukan berarti down)');
  await notify(cfg, out);
  process.exit(out.verdict === 'FAIL' ? 1 : 0);
}

if (require.main === module) {
  main().catch((e) => { console.error('::error::Pemeriksa uptime gagal berjalan:', e.message); process.exit(1); });
}
module.exports = { loadConfig, summary };
