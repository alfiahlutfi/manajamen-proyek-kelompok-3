// frontend/js/analytics.js
// Google Analytics 4 untuk halaman PUBLIK Café Ácala (index, menu, event, gallery, reservasi).
// JANGAN dimuat di frontend/admin/ (admin tidak boleh dilacak).
//
// CARA PASANG: ganti nilai GA_MEASUREMENT_ID di bawah dengan ID dari GA4 (format G-XXXXXXXXXX).
// Selama masih placeholder, file ini tidak melakukan apa pun (tidak memuat skrip Google, tidak kirim data).
//
// PRIVASI: yang dikirim hanya nama event + parameter pada daftar putih ALLOWED_PARAMS.
// Tidak ada nama, nomor WhatsApp, catatan, atau URL WhatsApp. URL halaman dikirim TANPA query/hash.
(function () {
  "use strict";

  var GA_MEASUREMENT_ID = "G-XXXXXXXXXX"; // <-- GANTI di sini (satu-satunya tempat)
  var TRACK_ON_LOCALHOST = false;         // true hanya bila ingin menguji dari komputer sendiri

  // Cegah pemasangan ganda bila skrip ini ter-load dua kali.
  if (window.__acalaAnalytics) return;
  window.__acalaAnalytics = true;

  var PAGES = {
    "": "home", "index.html": "home",
    "menu.html": "menu", "event.html": "event",
    "gallery.html": "gallery", "reservasi.html": "reservasi"
  };
  var ALLOWED_EVENTS = {
    page_view: 1, view_menu: 1, view_menu_detail: 1, view_event: 1,
    view_gallery: 1, view_reservation: 1, click_reservation: 1, click_whatsapp: 1
  };
  var ALLOWED_PARAMS = {
    page_name: 1, page_title: 1, page_location: 1, page_path: 1,
    item_id: 1, placement: 1, source_page: 1, method: 1
  };

  function pageName() {
    var path = location.pathname || "";
    if (path.indexOf("/admin/") !== -1) return null;               // jangan pernah di admin
    var file = path.substring(path.lastIndexOf("/") + 1);
    return Object.prototype.hasOwnProperty.call(PAGES, file) ? PAGES[file] : null;
  }

  var name = pageName();
  var id = String(GA_MEASUREMENT_ID || "");
  var configured = /^G-[A-Z0-9]{6,}$/.test(id) && !/^G-X+$/.test(id);
  var isLocal = /^(localhost|127\.0\.0\.1|\[::1\])$/.test(location.hostname);
  var enabled = !!name && configured && (TRACK_ON_LOCALHOST || !isLocal);

  // Nilai yang mirip data pribadi (nomor telepon, email) tidak pernah dikirim.
  function safeValue(v) {
    if (typeof v === "number") return isFinite(v) ? v : undefined;
    if (typeof v !== "string") return undefined;
    if (v.length > 100 || /\d{8,}/.test(v.replace(/[\s.\-]/g, "")) || v.indexOf("@") !== -1) return undefined;
    return v;
  }

  function track(eventName, params) {
    if (!enabled || !ALLOWED_EVENTS[eventName]) return;
    var clean = {};
    for (var k in (params || {})) {
      if (!Object.prototype.hasOwnProperty.call(params, k) || !ALLOWED_PARAMS[k]) continue;
      var val = safeValue(params[k]);
      if (val !== undefined) clean[k] = val;
    }
    window.gtag("event", eventName, clean);
  }
  window.acalaTrack = track; // dipakai reservasi.js (aman dipanggil walau GA nonaktif)

  if (!enabled) return;

  // --- Muat gtag.js sekali ---
  window.dataLayer = window.dataLayer || [];
  window.gtag = window.gtag || function () { window.dataLayer.push(arguments); };
  window.gtag("js", new Date());
  window.gtag("config", id, {
    send_page_view: false,                 // page_view dikirim manual agar URL bersih
    allow_google_signals: false,
    allow_ad_personalization_signals: false
  });
  var s = document.createElement("script");
  s.async = true;
  s.src = "https://www.googletagmanager.com/gtag/js?id=" + encodeURIComponent(id);
  document.head.appendChild(s);

  // --- Satu page_view per halaman, URL tanpa query/hash ---
  track("page_view", {
    page_name: name,
    page_title: document.title,
    page_location: location.origin + location.pathname,
    page_path: location.pathname
  });
  var PAGE_EVENT = { menu: "view_menu", event: "view_event", gallery: "view_gallery", reservasi: "view_reservation" };
  if (PAGE_EVENT[name]) track(PAGE_EVENT[name], { page_name: name });

  // --- Detail menu: bungkus fungsi bukaDetailMenu SATU kali (id menu saja) ---
  var orig = window.bukaDetailMenu;
  if (typeof orig === "function" && !orig.__acalaWrapped) {
    var wrapped = function (menuId) {
      track("view_menu_detail", { page_name: name, item_id: Number(menuId) || undefined });
      return orig.apply(this, arguments);
    };
    wrapped.__acalaWrapped = true;
    window.bukaDetailMenu = wrapped;
  }

  // --- Klik: satu listener untuk seluruh halaman (tidak membaca href tujuan WhatsApp) ---
  function placement(el) {
    if (el.closest("footer")) return "footer";
    if (el.closest("nav, header")) return "navbar";
    if (el.id === "floating-wa-btn") return "floating";
    return "content";
  }
  document.addEventListener("click", function (e) {
    var a = e.target && e.target.closest ? e.target.closest("a[href]") : null;
    if (!a) return;
    var href = a.getAttribute("href") || "";
    if (/(^|\/)reservasi\.html(\?|#|$)/.test(href)) {
      track("click_reservation", { source_page: name, placement: placement(a) });
    } else if (/^https:\/\/wa\.me\//.test(href)) {
      track("click_whatsapp", { source_page: name, placement: placement(a), method: "link" });
    }
  });
})();
