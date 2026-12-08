# Panduan Google Analytics 4 — Café Ácala

Status kode: **selesai & diuji otomatis (11 uji Node lulus)**. Pengiriman data nyata ke Google: **belum diuji** (butuh Measurement ID Anda).

## 0. Bagian kode yang harus Anda isi
Satu-satunya yang diisi: `frontend/js/analytics.js`, baris `var GA_MEASUREMENT_ID = "G-XXXXXXXXXX";`. Domain produksi untuk data stream: `https://acalacne.page.gd` (tulis persis seperti itu).

## 1. Membuat GA4 dan mendapat Measurement ID
1. Buka https://analytics.google.com → login dengan akun Google → **Mulai mengukur / Start measuring** (atau Admin → **Create → Property**).
2. Nama property: `Cafe Acala`. Zona waktu: **Indonesia (GMT+07:00) Jakarta**. Mata uang: **IDR**.
3. Pilih platform **Web** → isi URL situs (domain InfinityFree Anda) dan nama stream `Website Cafe Acala`.
4. Setelah stream dibuat, salin **Measurement ID** (bentuk `G-XXXXXXXXXX`) dari halaman detail stream.

## 2. Memasang Measurement ID (satu tempat saja)
Buka `frontend/js/analytics.js`, ubah baris:
```js
var GA_MEASUREMENT_ID = "G-XXXXXXXXXX"; // <-- GANTI di sini
```
Selama masih `G-XXXXXXXXXX`, file ini **tidak memuat skrip Google dan tidak mengirim data apa pun**.
Unggah ke hosting: `js/analytics.js`, `js/reservasi.js`, dan 5 halaman (`index/menu/event/gallery/reservasi.html`).
Tidak ada yang perlu dipasang di Frontend Admin (sengaja tidak dilacak).

## 3. Pengaturan di GA4 (WAJIB, demi privasi)
Admin → **Data streams** → klik stream → **Enhanced measurement** → ikon gerigi:
- **Matikan** *Outbound clicks* dan *Form interactions* (tautan `wa.me/...?text=` membawa isi formulir; kode sudah menghindarinya, ini lapis pengaman kedua).
- Matikan juga *Site search*, *Video engagement*, *File downloads* (tidak dipakai).
Admin → **Data collection and modification → Data collection**: biarkan *Google signals* mati. **Data retention**: 14 bulan.
Admin → **Data collection and modification → Data redaction** (bila ada): tambahkan kunci query `text`.

## 4. Mendaftarkan parameter agar muncul di laporan (opsional, disarankan)
Admin → **Custom definitions → Create custom dimension** (Scope: *Event*), satu per satu: `page_name`, `item_id`, `placement`, `source_page`, `method`.
Admin → **Key events**: tandai `click_whatsapp` dan `click_reservation` sebagai key event.

## 5. Event yang dikirim
| Event | Kapan | Parameter |
|---|---|---|
| `page_view` | Sekali tiap halaman dibuka (Home, Menu, Event, Galeri, Reservasi) | `page_name`, `page_title`, `page_location` (tanpa query/hash), `page_path` |
| `view_menu` / `view_event` / `view_gallery` / `view_reservation` | Halaman terkait dibuka | `page_name` |
| `view_menu_detail` | Pengunjung membuka detail satu menu | `page_name`, `item_id` (ID menu) |
| `click_reservation` | Klik tautan ke halaman Reservasi | `source_page`, `placement` (navbar/footer/content) |
| `click_whatsapp` | Klik tautan WhatsApp (footer/tombol melayang) **atau** WhatsApp berhasil dibuka dari formulir reservasi | `source_page`, `placement`, `method` |

Tidak pernah dikirim: nama, nomor WhatsApp, catatan, isi pesan, URL `wa.me`. Nilai mirip nomor telepon/email otomatis dibuang. Nama menu tidak dikirim, hanya `item_id`; untuk memetakan ID → nama: `SELECT id, nama FROM menu;` di phpMyAdmin (sesuaikan nama kolom).

## 6. Cara memeriksa
1. **Uji lokal (sebelum unggah):** ubah `TRACK_ON_LOCALHOST = true`, buka halaman, tekan F12 → tab *Network* → filter `collect`. Harus ada request `en=page_view`; periksa tidak ada `wa.me`, nama, atau nomor di request. **Kembalikan ke `false`** sebelum commit.
2. **Realtime:** GA4 → *Reports → Realtime* → buka situs di tab lain (tanpa ad blocker) → pengguna muncul dalam beberapa detik, lalu event `page_view`, `view_menu`, dst.
3. **Laporan standar** (data penuh muncul 24–48 jam):
   - Pengguna / pengguna baru / sesi: *Reports → Reports snapshot*
   - Halaman terpopuler: *Engagement → Pages and screens*
   - Sumber traffic: *Acquisition → Traffic acquisition*
   - Perangkat: *Tech → Tech overview*
   - Fitur/klik: *Engagement → Events*

## 7. Keterbatasan
- Ad blocker/browser privat memblokir GA → angka sedikit lebih rendah dari kenyataan.
- Pengunjung yang menolak lacak tidak terhitung. Pertimbangkan menambah pemberitahuan privasi di situs.
- Parameter kustom baru tampil di laporan setelah didaftarkan (langkah 4).
