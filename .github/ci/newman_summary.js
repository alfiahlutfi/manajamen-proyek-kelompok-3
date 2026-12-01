#!/usr/bin/env node
// Ringkasan hasil Newman untuk tab Actions (Job summary) + pengaman bahwa test benar-benar jalan.
//
// Pemakaian: node newman_summary.js <collection.json> <laporan-newman.json> "<nama folder>"
//
// Yang diperiksa:
//  1. Jumlah request yang dijalankan harus sama dengan jumlah request di folder yang dipilih.
//     Kalau berbeda (mis. folder diganti nama sehingga tidak ada yang jalan), pipeline gagal.
//  2. Tidak boleh ada assertion yang gagal.
// Hanya memakai Node bawaan, tanpa paket tambahan.

const fs = require('fs');

const [, , koleksiPath, laporanPath, namaFolder] = process.argv;
const baris = [];
let gagal = false;

function hitungRequest(items) {
  return items.reduce((n, i) => n + (i.item ? hitungRequest(i.item) : 1), 0);
}

function selesai() {
  const teks = baris.join('\n') + '\n';
  console.log(teks);
  if (process.env.GITHUB_STEP_SUMMARY) fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY, teks);
  process.exit(gagal ? 1 : 0);
}

baris.push('## Hasil API test (Newman)', '', `Folder yang dijalankan: **${namaFolder}**`, '');

const koleksi = JSON.parse(fs.readFileSync(koleksiPath, 'utf8'));
const folder = koleksi.item.find((i) => i.name === namaFolder);
if (!folder) {
  gagal = true;
  baris.push(`:x: Folder "${namaFolder}" tidak ditemukan di Collection. Folder yang ada: ${koleksi.item.map((i) => i.name).join(', ')}`);
  selesai();
}
const diharapkan = hitungRequest(folder.item);

if (!fs.existsSync(laporanPath)) {
  gagal = true;
  baris.push(':x: Newman tidak menghasilkan laporan. Lihat log langkah "Jalankan Newman".');
  selesai();
}

const laporan = JSON.parse(fs.readFileSync(laporanPath, 'utf8'));
const s = laporan.run.stats;
const dijalankan = s.items.total;
const aset = s.assertions;

baris.push(
  '| | Total | Gagal |',
  '|---|---:|---:|',
  `| Test case (request) | ${dijalankan} | ${s.items.failed} |`,
  `| Panggilan HTTP | ${s.requests.total} | ${s.requests.failed} |`,
  `| Assertion | ${aset.total} | ${aset.failed} |`,
  `| Script test error | ${s.testScripts.total} | ${s.testScripts.failed} |`,
  ''
);

if (dijalankan !== diharapkan) {
  gagal = true;
  baris.push(`:x: Jumlah test case tidak cocok: di folder ada ${diharapkan} request, yang dijalankan ${dijalankan}.`, '');
}
if (aset.total === 0) {
  gagal = true;
  baris.push(':x: Tidak ada assertion yang dijalankan.', '');
}

const perItem = {};
for (const f of laporan.run.failures) {
  const nama = f.source && f.source.name ? f.source.name : '(tanpa nama)';
  (perItem[nama] = perItem[nama] || []).push((f.error && (f.error.test || f.error.message)) || 'error');
}
const namaGagal = Object.keys(perItem);
if (namaGagal.length > 0) {
  gagal = true;
  baris.push(`### ${namaGagal.length} test case gagal`, '');
  for (const nama of namaGagal.slice(0, 40)) {
    baris.push(`- **${nama}**`);
    for (const pesan of perItem[nama].slice(0, 3)) baris.push(`  - ${String(pesan).replace(/\s+/g, ' ').slice(0, 200)}`);
  }
  if (namaGagal.length > 40) baris.push(`- ... dan ${namaGagal.length - 40} lainnya (lihat artifact hasil-api-test)`);
  baris.push(
    '',
    'Urutan membaca: awalan `Prasyarat` lebih dulu (data awal / variabel), lalu `Body`, `HTTP`, `Success`, `Message`, `Error code`.'
  );
} else if (!gagal) {
  baris.push(':white_check_mark: Semua test case otomatis lolos.');
}

selesai();
