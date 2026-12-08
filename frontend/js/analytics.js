// frontend/js/analytics.js
// Google Analytics 4 untuk halaman PUBLIK Café Ácala:
// index, menu, event, dan gallery.
// JANGAN dimuat di frontend/admin/ (admin tidak boleh dilacak).
//
// Selama GA_MEASUREMENT_ID masih placeholder, file ini tidak melakukan apa pun.
// PRIVASI:
// - URL halaman dikirim tanpa query dan hash.
// - Tidak mengirim nama, nomor WhatsApp, catatan, atau URL WhatsApp.
// - Hanya event dan parameter yang masuk daftar putih yang dikirim.

(function () {
  "use strict";

  var GA_MEASUREMENT_ID = "G-3R2RYR3QE1";
  var TRACK_ON_LOCALHOST = false;

  // Cegah pemasangan ganda bila skrip dimuat lebih dari sekali.
  if (window.__acalaAnalytics) return;
  window.__acalaAnalytics = true;

  // Halaman publik yang boleh dilacak.
  var PAGES = {
    "": "home",
    "index.html": "home",
    "menu.html": "menu",
    "event.html": "event",
    "gallery.html": "gallery"
  };

  // Event yang diperbolehkan.
  var ALLOWED_EVENTS = {
    page_view: 1,
    view_menu: 1,
    view_menu_detail: 1,
    view_event: 1,
    view_gallery: 1,
    click_whatsapp: 1
  };

  // Parameter yang diperbolehkan.
  var ALLOWED_PARAMS = {
    page_name: 1,
    page_title: 1,
    page_location: 1,
    page_path: 1,
    item_id: 1,
    placement: 1,
    source_page: 1,
    method: 1
  };

  function pageName() {
    var path = location.pathname || "";

    // Jangan pernah melacak halaman admin.
    if (path.indexOf("/admin/") !== -1) return null;

    var file = path.substring(path.lastIndexOf("/") + 1);

    return Object.prototype.hasOwnProperty.call(PAGES, file)
      ? PAGES[file]
      : null;
  }

  var name = pageName();
  var id = String(GA_MEASUREMENT_ID || "");

  var configured =
    /^G-[A-Z0-9]{6,}$/.test(id) &&
    !/^G-X+$/.test(id);

  var isLocal = /^(localhost|127\.0\.0\.1|\[::1\])$/.test(
    location.hostname
  );

  var enabled = !!name && configured && (TRACK_ON_LOCALHOST || !isLocal);

  // Buang nilai yang berpotensi mengandung data pribadi.
  function safeValue(v) {
    if (typeof v === "number") {
      return isFinite(v) ? v : undefined;
    }

    if (typeof v !== "string") {
      return undefined;
    }

    if (
      v.length > 100 ||
      /\d{8,}/.test(v.replace(/[\s.\-]/g, "")) ||
      v.indexOf("@") !== -1
    ) {
      return undefined;
    }

    return v;
  }

  function track(eventName, params) {
    if (!enabled || !ALLOWED_EVENTS[eventName]) return;

    var clean = {};

    for (var k in (params || {})) {
      if (
        !Object.prototype.hasOwnProperty.call(params, k) ||
        !ALLOWED_PARAMS[k]
      ) {
        continue;
      }

      var val = safeValue(params[k]);

      if (val !== undefined) {
        clean[k] = val;
      }
    }

    window.gtag("event", eventName, clean);
  }

  // Fungsi global tetap tersedia dan aman dipanggil saat GA nonaktif.
  window.acalaTrack = track;

  if (!enabled) return;

  // Muat gtag.js sekali.
  window.dataLayer = window.dataLayer || [];

  window.gtag =
    window.gtag ||
    function () {
      window.dataLayer.push(arguments);
    };

  window.gtag("js", new Date());

  window.gtag("config", id, {
    send_page_view: false,
    allow_google_signals: false,
    allow_ad_personalization_signals: false
  });

  var s = document.createElement("script");
  s.async = true;
  s.src =
    "https://www.googletagmanager.com/gtag/js?id=" +
    encodeURIComponent(id);

  document.head.appendChild(s);

  // Satu page_view per halaman.
  // URL tidak menyertakan query string maupun hash.
  track("page_view", {
    page_name: name,
    page_title: document.title,
    page_location: location.origin + location.pathname,
    page_path: location.pathname
  });

  // Event khusus halaman.
  var PAGE_EVENT = {
    menu: "view_menu",
    event: "view_event",
    gallery: "view_gallery"
  };

  if (PAGE_EVENT[name]) {
    track(PAGE_EVENT[name], {
      page_name: name
    });
  }

  // Tracking detail menu.
  // Hanya mengirim ID menu, bukan nama atau data lainnya.
  var orig = window.bukaDetailMenu;

  if (typeof orig === "function" && !orig.__acalaWrapped) {
    var wrapped = function (menuId) {
      track("view_menu_detail", {
        page_name: name,
        item_id: Number(menuId) || undefined
      });

      return orig.apply(this, arguments);
    };

    wrapped.__acalaWrapped = true;
    window.bukaDetailMenu = wrapped;
  }

  // Menentukan posisi tombol/link WhatsApp.
  function placement(el) {
    if (el.closest("footer")) return "footer";
    if (el.closest("nav, header")) return "navbar";
    if (el.id === "floating-wa-btn") return "floating";

    return "content";
  }

  // Satu listener untuk seluruh halaman publik.
  // Tidak membaca atau mengirim URL WhatsApp.
  document.addEventListener("click", function (e) {
    var a =
      e.target && e.target.closest
        ? e.target.closest("a[href]")
        : null;

    if (!a) return;

    var href = a.getAttribute("href") || "";

    if (/^https:\/\/wa\.me\//.test(href)) {
      track("click_whatsapp", {
        source_page: name,
        placement: placement(a),
        method: "link"
      });
    }
  });
})();