// js/event.js — Halaman Event (kartu 11.2.2)
// Urutan script: api.js -> states.js -> layout.js -> event.js
// Kontrak data (GET event.php, tanpa id): array berisi
//   { id, nama, foto, deskripsi, tanggal (YYYY-MM-DD), waktu (HH:MM:SS), lokasi, status, [kategori], [waktu_selesai] }
// `status` dan urutan dipakai apa adanya dari API (FE tidak menghitung / mengurutkan ulang).
(() => {
  "use strict";

  const grid = document.getElementById("event-grid");
  if (!grid) return;

  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  const HARI = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
  const BULAN = ["JAN", "FEB", "MAR", "APR", "MEI", "JUN", "JUL", "AGU", "SEP", "OKT", "NOV", "DES"];
  const BULAN_EN = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];

  const el = (tag, cls, text) => {
    const n = document.createElement(tag);
    if (cls) n.className = cls;
    if (text !== undefined && text !== null) n.textContent = text;
    return n;
  };

  /* ---------- Target dari carousel: ?id=3 dan/atau #event-3 ---------- */
  function idTujuan() {
    const q = new URLSearchParams(location.search).get("id");
    const h = location.hash.match(/^#event-(.+)$/);
    const v = (q || (h && decodeURIComponent(h[1])) || "").trim();
    return v;
  }

  /* ---------- Format tampilan ---------- */
  function parseTanggal(t) {
    const m = /^(\d{4})-(\d{2})-(\d{2})/.exec(String(t || ""));
    if (!m) return null;
    const d = new Date(Date.UTC(+m[1], +m[2] - 1, +m[3]));
    return { hari: HARI[d.getUTCDay()], tgl: +m[3], bulan: BULAN_EN[+m[2] - 1] };
  }
  const jam = (w) => (w ? String(w).slice(0, 5).replace(":", ":") : "");

  /* ---------- Skeleton ---------- */
  function skeletonCard() {
    const c = el("article", "ev-card ev-skel");
    c.setAttribute("aria-hidden", "true");
    c.append(el("div", "ev-photo"));
    const b = el("div", "ev-body");
    ["w1", "w2", "w3", "w4", "w3"].forEach((w) => b.append(el("div", "ev-line " + w)));
    c.append(b);
    return c;
  }
  const skeletonList = (n = 3) => Array.from({ length: n }, skeletonCard);

  /* ---------- Kartu event ---------- */
  // Ambil field dari API; beberapa nama alternatif diterima supaya cocok dengan kontrak BE
  const pick = (o, ...keys) => {
    for (const k of keys) if (o[k] !== undefined && o[k] !== null && String(o[k]).trim() !== "") return o[k];
    return "";
  };

  function kartu(ev) {
    const status   = pick(ev, "status", "status_event", "status_label");
    const mulai    = pick(ev, "waktu", "jam_mulai", "waktu_mulai");
    const selesai  = pick(ev, "waktu_selesai", "jam_selesai", "waktu_akhir");
    const lokasi   = pick(ev, "lokasi", "tempat");

    const c = el("article", "ev-card");
    c.id = "event-" + ev.id;                       // alamat unik: event.html#event-{id}
    c.dataset.id = ev.id;

    const foto = el("div", "ev-photo");
    const img = document.createElement("img");
    img.alt = ev.nama ? "Foto event " + ev.nama : "Foto event";
    img.decoding = "async";
    foto.append(img);

    const tg = parseTanggal(ev.tanggal);
    if (tg) {
      const tag = el("div", "ev-tanggal");
      tag.append(el("small", "", tg.hari), el("strong", "", String(tg.tgl)), el("small", "", tg.bulan));
      c.append(tag);
    }

    const body = el("div", "ev-body");
    const badges = el("div", "ev-badges");
    if (status) {
      const done = /selesai/i.test(status);          // hanya untuk warna; teks tetap dari API
      badges.append(el("span", "ev-badge " + (done ? "status-selesai" : "status-akan"), status));
    }
    body.append(badges);

    const meta = [
      [jam(mulai), jam(selesai)].filter(Boolean).join(" – "),
      lokasi
    ].filter(Boolean).join(" | ");
    if (meta) body.append(el("p", "ev-meta", meta));

    // Judul tampil 2 baris seperti desain: "Acala Acoustic:" / "Friday Unplugged" (pemisah ":" atau baris baru dari DB)
    body.append(el("h3", "ev-title", String(ev.nama || "").replace(/:\s+/, ":\n")));
    body.append(el("p", "ev-desc", ev.deskripsi || ""));   // deskripsi lengkap, tanpa dipotong

    c.append(foto, body);
    return { node: c, img, foto, src: ev.foto };
  }

  /* ---------- Gulir ke kartu tujuan (tidak tertutup navbar) ---------- */
  function tinggiNav() {
    const nav = document.getElementById("navbar");
    return nav ? nav.offsetHeight : 72;
  }
  function gulirKe(target) {
    document.documentElement.style.setProperty("--ev-nav", tinggiNav() + "px");
    const y = target.getBoundingClientRect().top + window.scrollY - tinggiNav() - 16;
    window.scrollTo({ top: Math.max(0, y), behavior: "smooth" });
    target.classList.add("ev-sorot");
    setTimeout(() => target.classList.remove("ev-sorot"), 2500);
  }

  /* ---------- Banner gagal ---------- */
  // Banner merah penuh lebar di bawah navbar (sama seperti halaman Beranda & Gallery).
  // Hilang sendiri atau saat diklik; tanpa tombol Muat Ulang.
  function tampilkanBanner(teks) {
    let wadah = document.getElementById("banner-gagal-wadah");
    if (!wadah) {
      wadah = document.createElement("div");
      wadah.id = "banner-gagal-wadah";
      document.body.appendChild(wadah);
    }
    if ([...wadah.children].some(el => el.textContent === teks)) return;

    const nav = document.querySelector(".nav-acala");
    const tinggi = nav ? Math.round(nav.getBoundingClientRect().height) : 70;
    wadah.style.top = tinggi + "px";
    wadah.style.setProperty("--tinggi-banner", tinggi + "px");

    const banner = document.createElement("div");
    banner.className = "banner-gagal";
    banner.setAttribute("role", "alert");
    banner.textContent = teks;

    const tutup = () => {
      banner.classList.remove("tampil");
      setTimeout(() => banner.remove(), 300);
    };
    banner.addEventListener("click", tutup);
    wadah.appendChild(banner);
    requestAnimationFrame(() => banner.classList.add("tampil"));
    setTimeout(tutup, 800);
  }

  /* ---------- Foto polaroid di hero ---------- */
  // Foto gagal dimuat / belum ada event -> kotak foto diganti placeholder biru (sesuai desain)
  const polaroid = [...document.querySelectorAll(".ev-polaroid")];
  function polaroidKosong(fig) {
    if (fig.classList.contains("tanpa-foto")) return;
    const img = fig.querySelector("img");
    if (img) img.src = "assets/placeholder.png";
    fig.classList.add("tanpa-foto");
  }
  polaroid.forEach((fig) => {
    const img = fig.querySelector("img");
    if (!img) return;
    img.addEventListener("error", () => polaroidKosong(fig));
    if (img.getAttribute("src") && img.complete && img.naturalWidth === 0) polaroidKosong(fig);
  });

  /* ---------- Render ---------- */
  function tampilkanSkeleton() {
    grid.setAttribute("aria-busy", "true");
    grid.replaceChildren(...skeletonList());
  }

  // Gagal: skeleton kartu event tetap tampil + banner merah "Gagal Memuat Event" (tanpa tombol Muat Ulang)
  function tampilkanGagal() {
    grid.replaceChildren(...skeletonList());
    grid.setAttribute("aria-busy", "false");
    tampilkanBanner("Gagal Memuat Event");
  }

  function tampilkanKosong() {
    const p = el("div", "ev-pesan", "Belum ada event untuk saat ini");
    grid.replaceChildren(p);
    grid.setAttribute("aria-busy", "false");
    polaroid.forEach(polaroidKosong);          // hero ikut menampilkan placeholder
  }

  function tampilkanDaftar(data, tujuan) {
    const nodes = [];
    let tidakDitemukan = false;

    if (tujuan && !data.some((e) => String(e.id) === String(tujuan))) tidakDitemukan = true;
    if (tidakDitemukan) {
      nodes.push(el("p", "ev-info", "Event yang kamu tuju tidak ditemukan. Berikut daftar event kami."));
    }

    const items = data.map(kartu);              // urutan persis dari API
    items.forEach((i) => nodes.push(i.node));
    grid.replaceChildren(...nodes);
    grid.setAttribute("aria-busy", "false");

    // Foto kosong atau gagal dimuat (404 / diblokir / jaringan putus): langsung tampilkan placeholder,
    // tanpa pesan "Gagal Memuat Foto" dan tanpa tombol Muat Ulang.
    items.forEach((i) => {
      const placeholder = () => { i.img.removeAttribute("src"); i.foto.classList.add("tanpa-foto"); };
      if (!i.src) return placeholder();
      i.img.addEventListener("error", placeholder, { once: true });
      i.img.src = i.src;
    });

    const target = tujuan && !tidakDitemukan ? document.getElementById("event-" + tujuan) : null;
    if (target) requestAnimationFrame(() => gulirKe(target));
    else window.scrollTo(0, 0);                 // dibuka biasa / ID tidak ada: mulai dari atas
  }

  let nomor = 0;
  async function muat() {
    const saya = ++nomor;
    tampilkanSkeleton();
    const tujuan = idTujuan();

    try {
      // Semua request data halaman Event melewati fetchData() di api.js.
      // fetchData sudah menangani URL endpoint, parsing JSON, validasi respons,
      // dan perbaikan path gambar.
      const data = await fetchData("/events");

      if (!Array.isArray(data)) {
        throw new Error("Gagal mengambil data event atau format respons tidak sesuai kontrak.");
      }

      if (saya !== nomor) return;

      if (!data.length) return tampilkanKosong();
      tampilkanDaftar(data, tujuan);
    } catch (err) {
      if (saya !== nomor) return;
      console.error("Gagal memuat event:", err);
      // Gagal: skeleton kartu event tetap tampil + banner merah
      tampilkanGagal();
    }
  }

  // Cegah browser melompat sendiri ke hash sebelum kartu ada
  if ("scrollRestoration" in history) history.scrollRestoration = "manual";
  window.addEventListener("hashchange", () => {
    const t = document.getElementById("event-" + (idTujuan() || ""));
    if (t) gulirKe(t);
  });

  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", muat);
  else muat();
})();