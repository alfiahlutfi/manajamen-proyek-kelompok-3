// Uji otomatis frontend/js/analytics.js
// Tanpa browser dan tanpa jaringan.
//
// Jalankan:
// node .github/ci/analytics.test.js

const fs = require("fs");
const vm = require("vm");
const path = require("path");
const assert = require("assert");

const CODE = fs.readFileSync(
  path.join(__dirname, "../../frontend/js/analytics.js"),
  "utf8"
);

const GOOD_ID = "G-ABC123XYZ9";

function env({
  pathname = "/menu.html",
  hostname = "kafe.example",
  id = GOOD_ID,
  extra = {}
} = {}) {
  const scripts = [];
  const clickHandlers = [];

  const sb = {
    location: {
      pathname,
      hostname,
      origin: "https://" + hostname,
      search: "?nama=Budi",
      hash: "#x"
    },

    document: {
      title: "Menu | Café Acala",

      head: {
        appendChild: (el) => scripts.push(el)
      },

      createElement: () => ({}),

      addEventListener: (type, fn) => {
        if (type === "click") {
          clickHandlers.push(fn);
        }
      }
    },

    ...extra
  };

  sb.window = sb;

  vm.createContext(sb);

  // Ganti nilai GA_MEASUREMENT_ID secara fleksibel.
  // Tidak bergantung pada apakah analytics.js menggunakan
  // placeholder atau Measurement ID produksi.
  const idToUse = id === null ? "G-XXXXXXXXXX" : id;

  const measurementIdPattern =
    /(var\s+GA_MEASUREMENT_ID\s*=\s*)["'][^"']*["']/;

  assert.match(
    CODE,
    measurementIdPattern,
    "Deklarasi GA_MEASUREMENT_ID tidak ditemukan di analytics.js"
  );

  const code = CODE.replace(
    measurementIdPattern,
    (_, declaration) => declaration + JSON.stringify(idToUse)
  );

  const load = () => vm.runInContext(code, sb);

  load();

  // JSON round-trip agar objek dari VM bisa dibandingkan
  // menggunakan deepStrictEqual.
  const dl = () =>
    JSON.parse(
      JSON.stringify(
        Array.from(sb.dataLayer || []).map((a) => Array.from(a))
      )
    );

  const events = () =>
    dl()
      .filter((a) => a[0] === "event")
      .map((a) => ({
        name: a[1],
        params: a[2]
      }));

  // Simulasi klik pada tautan.
  const click = (href, closestMap = {}) => {
    const a = {
      id: "",

      getAttribute: () => href,

      closest: (sel) =>
        sel === "a[href]" ? a : closestMap[sel] || null
    };

    clickHandlers.forEach((fn) => {
      fn({ target: a });
    });
  };

  return {
    sb,
    scripts,
    dl,
    events,
    click,
    load,
    clickHandlers
  };
}

let n = 0;

const test = (name, fn) => {
  fn();
  n++;
  console.log("  ok -", name);
};

// 1. Placeholder tidak mengirim data.
test(
  "placeholder: tidak memuat skrip Google dan tidak mengirim apa pun",
  () => {
    const e = env({ id: null });

    assert.strictEqual(e.scripts.length, 0);
    assert.strictEqual(e.sb.dataLayer, undefined);

    // Tetap aman dipanggil walaupun GA nonaktif.
    e.sb.acalaTrack("click_whatsapp", {
      method: "x"
    });
  }
);

// 2. Measurement ID valid.
test(
  "ID valid: memuat gtag.js sekali, config tanpa auto page_view, sinyal iklan dimatikan",
  () => {
    const e = env();

    assert.strictEqual(e.scripts.length, 1);

    assert.ok(
      e.scripts[0].src.includes(
        "googletagmanager.com/gtag/js?id=" + GOOD_ID
      )
    );

    const cfg = e.dl().find((a) => a[0] === "config");

    assert.strictEqual(cfg[1], GOOD_ID);
    assert.strictEqual(cfg[2].send_page_view, false);
    assert.strictEqual(cfg[2].allow_google_signals, false);
    assert.strictEqual(
      cfg[2].allow_ad_personalization_signals,
      false
    );
  }
);

// 3. Page view dan view menu.
test(
  "page_view sekali + view_menu; URL tanpa query dan hash",
  () => {
    const e = env();

    const names = e.events().map((x) => x.name);

    assert.deepStrictEqual(names, [
      "page_view",
      "view_menu"
    ]);

    const pv = e.events()[0].params;

    assert.strictEqual(
      pv.page_location,
      "https://kafe.example/menu.html"
    );

    assert.ok(!JSON.stringify(e.dl()).includes("Budi"));
    assert.ok(!JSON.stringify(e.dl()).includes("#x"));
  }
);

// 4. Tidak ada pemasangan ganda.
test(
  "skrip dimuat dua kali: tidak ada event atau skrip ganda",
  () => {
    const e = env();

    e.load();

    assert.strictEqual(e.scripts.length, 1);

    assert.strictEqual(
      e.events().filter((x) => x.name === "page_view").length,
      1
    );

    assert.strictEqual(e.clickHandlers.length, 1);
  }
);

// 5. Event halaman publik.
test(
  "event halaman: home, event, dan gallery",
  () => {
    const map = {
      "/index.html": ["page_view"],
      "/": ["page_view"],
      "/event.html": ["page_view", "view_event"],
      "/gallery.html": ["page_view", "view_gallery"]
    };

    for (const [p, exp] of Object.entries(map)) {
      assert.deepStrictEqual(
        env({ pathname: p }).events().map((x) => x.name),
        exp,
        p
      );
    }
  }
);

// 6. Halaman lokal, admin, dan halaman yang tidak dikenal tidak dilacak.
test(
  "nonaktif di localhost, admin, dan halaman tak dikenal",
  () => {
    assert.strictEqual(
      env({ hostname: "localhost" }).scripts.length,
      0
    );

    assert.strictEqual(
      env({ hostname: "127.0.0.1" }).scripts.length,
      0
    );

    assert.strictEqual(
      env({ pathname: "/frontend/admin/login.html" }).scripts.length,
      0
    );

    assert.strictEqual(
      env({ pathname: "/login.html" }).scripts.length,
      0
    );

    assert.strictEqual(
      env({ pathname: "/frontend/admin/menu.html" }).scripts.length,
      0
    );

    // Halaman reservasi sudah tidak termasuk halaman yang dilacak.
    assert.strictEqual(
      env({ pathname: "/reservasi.html" }).scripts.length,
      0
    );
  }
);

// 7. Tracking detail menu.
test(
  "detail menu: view_menu_detail hanya berisi item_id; fungsi asli tetap dipanggil",
  () => {
    let called = null;

    const e = env({
      extra: {
        bukaDetailMenu: (id) => {
          called = id;
        }
      }
    });

    e.sb.bukaDetailMenu(12);

    assert.strictEqual(called, 12);

    const ev = e.events().filter(
      (x) => x.name === "view_menu_detail"
    );

    assert.strictEqual(ev.length, 1);

    assert.deepStrictEqual(ev[0].params, {
      page_name: "menu",
      item_id: 12
    });

    // Dimuat ulang: fungsi tidak dibungkus dua kali.
    e.load();
    e.sb.bukaDetailMenu(13);

    assert.strictEqual(
      e.events().filter(
        (x) => x.name === "view_menu_detail"
      ).length,
      2
    );
  }
);

// 8. Tracking klik WhatsApp.
test(
  "klik WhatsApp: tidak membawa href atau teks pribadi",
  () => {
    const e = env({
      pathname: "/menu.html"
    });

    e.click(
      "https://wa.me/6281234567890?text=Halo%20Budi%20081234567890",
      {
        footer: {}
      }
    );

    const ev = e.events().filter(
      (x) => x.name === "click_whatsapp"
    );

    assert.strictEqual(ev.length, 1);

    assert.deepStrictEqual(ev[0].params, {
      source_page: "menu",
      placement: "footer",
      method: "link"
    });

    const dump = JSON.stringify(e.dl());

    assert.ok(!dump.includes("wa.me"));
    assert.ok(!dump.includes("Budi"));
    assert.ok(!dump.includes("6281234567890"));
  }
);

// 9. Tautan selain WhatsApp tidak mengirim event klik.
test(
  "tautan selain WhatsApp tidak mengirim event klik",
  () => {
    const e = env({
      pathname: "/index.html"
    });

    e.click("menu.html");
    e.click("https://www.instagram.com/acala");

    const clickEvents = e.events().filter(
      (x) => x.name.startsWith("click_")
    );

    assert.deepStrictEqual(clickEvents, []);
  }
);

// 10. Parameter di luar daftar putih dan data pribadi dibuang.
test(
  "acalaTrack: parameter di luar daftar putih dan nilai mirip data pribadi dibuang",
  () => {
    const e = env({
      pathname: "/menu.html"
    });

    e.sb.acalaTrack("click_whatsapp", {
      nama: "Budi",
      catatan: "meja dekat jendela",
      telepon: "08123456789",
      method: "0812-3456-7890",
      placement: "a@b.com",
      source_page: "menu"
    });

    const last = e.events().pop();

    assert.deepStrictEqual(last.params, {
      source_page: "menu"
    });
  }
);

// 11. Event di luar daftar putih ditolak.
test(
  "acalaTrack: nama event di luar daftar putih ditolak",
  () => {
    const e = env();

    const before = e.events().length;

    e.sb.acalaTrack("purchase", {
      page_name: "menu"
    });

    e.sb.acalaTrack("login", {});

    assert.strictEqual(e.events().length, before);
  }
);

console.log(n + " pengujian lulus");