// Ilovaning asosiy yo‘llari testi. Ishga tushirish: node tests/smoke.js
// Haqiqiy bazaga ulanmaydi: Supabase o‘rniga xotiradagi soxta mijoz ishlaydi.
const { chromium } = require("playwright");
const http = require("http"), fs = require("fs"), path = require("path"), assert = require("assert");
const ROOT = path.join(__dirname, "..", "vaxshivor");
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".css": "text/css", ".png": "image/png", ".webp": "image/webp", ".jpg": "image/jpeg", ".mp3": "audio/mpeg", ".webmanifest": "application/json" };

function stub(cfg) {
  const T = window.__db = cfg.tables; const calls = window.__calls = [];
  const user = cfg.user ? { id: cfg.user, email: cfg.user + "@test.invalid", user_metadata: { full_name: "Ali Valiyev" } } : null;
  const from = t => {
    let op = "select", body, f = [], one = false;
    const o = {};
    for (const k of ["select", "order", "limit"]) o[k] = () => o;
    o.eq = (k, v) => (f.push(r => String(r[k]) === String(v)), o);
    o.in = (k, v) => (f.push(r => v.includes(r[k])), o);
    o.gte = () => o;
    for (const k of ["insert", "update", "upsert", "delete"]) o[k] = b => (op = k, body = b, o);
    o.single = o.maybeSingle = () => (one = true, o);
    o.then = (ok, bad) => Promise.resolve().then(() => {
      calls.push([t, op, body]);
      if (window.__offline) return { data: null, error: { message: "offline" } };
      T[t] ??= [];
      let rows = T[t].filter(r => f.every(x => x(r)));
      if (op === "upsert") T[t] = T[t].filter(r => !(body.user_id && r.user_id === body.user_id && r.listing_id === body.listing_id));
      if (op === "insert" || op === "upsert") { const row = { id: 900 + T[t].length, created_at: new Date().toISOString(), status: "new", ...body }; T[t].push(row); rows = [row]; }
      if (op === "update") rows.forEach(r => Object.assign(r, body));
      if (op === "delete") T[t] = T[t].filter(r => !rows.includes(r));
      return { data: one ? rows[0] || null : rows, error: null };
    }).then(ok, bad);
    return o;
  };
  window.supabase = { createClient: () => ({
    from,
    rpc: async n => (calls.push(["rpc", n]), n === "taxi_driver_ids" ? { data: ["driver"], error: null } : { data: n === "is_admin" && !!cfg.admin, error: null }),
    storage: { from: () => ({
      upload: async (p, b, o) => { const bm = await createImageBitmap(b); calls.push(["storage", "upload", { p, size: b.size, type: o.contentType, w: bm.width, h: bm.height }]); return { error: null }; },
      getPublicUrl: p => ({ data: { publicUrl: "https://x.invalid/storage/v1/object/public/listing-photos/" + p } }),
      remove: async p => (calls.push(["storage", "remove", p]), { error: null }) }) },
    auth: { getSession: async () => ({ data: { session: user ? { user } : null } }), onAuthStateChange() {}, signOut: async () => ({}), signInWithOAuth: async () => (calls.push(["auth", "google"]), { error: null }), signInWithPassword: async () => ({ error: { message: "x" } }) }
  }) };
}

const EVIL = '<img src=x onerror="window.__xss=1">';
const at = new Date(Date.now() - 36e5).toISOString();
const L = (id, kind, title, x = {}) => ({ id, kind, category: "Boshqa", title, description: "Tavsif " + EVIL, extra: { price: 1000 * id }, contact_name: "Botir", phone: "+998901112233", created_at: at, user_id: "u7", is_approved: true, ...x });
const tables = () => ({
  listings: [L(1, "shop", "Un"), L(2, "shop", "Guruch " + EVIL, { extra: { price: 900, old_price: 1800 } }), L(3, "ad", "Sigir"), L(4, "job", "Sotuvchi"), L(5, "master", "Elektrik"), L(6, "taxi", "Denov", { user_id: "driver" }),
    L(7, "ad", "Mening e’lonim", { user_id: "me", photo_url: "https://x.invalid/storage/v1/object/public/listing-photos/me/a.jpg" })],
  taxi_live: [{ user_id: "d1", driver_name: "Sardor", phone: "+998901112233", from_place: "A", to_place: "B", seats: 3, lat: 38.34, lng: 67.73, is_online: true, updated_at: new Date().toISOString() }], reviews: [{ id: 1, listing_id: 1, user_id: "z", rating: 5, comment: EVIL, author_name: "Z", created_at: at }], taxi_orders: [], reports: [],
  profiles: [{ id: "me", full_name: "Ali Valiyev", age: 30, phone: "+998901234567", role: "other", details: {} }, { id: "driver", full_name: "Haydovchi", phone: "+998901234567", role: "taxi", details: { car: "Cobalt", plate: "75A" } }]
});

const tests = [];
const test = (name, cfg, fn) => tests.push({ name, cfg, fn });

test("har bir bo‘lim ochiladi, sarlavhasi to‘g‘ri va kontenti bor", { user: "me" }, async p => {
  for (const [pg, title] of [["shop", "Do‘kon"], ["master", "Ustalar"], ["ad", "E’lonlar"], ["job", "Ish o‘rinlari"], ["taxi", "Taksi"]]) {
    await p.click(`.tabbar [data-tab=${pg}]`);
    await p.waitForFunction(t => document.getElementById("appTitle").textContent === t, title);
    await p.waitForSelector("#listItems article");
  }
  for (const pg of ["add", "account", "about", "app"]) { await p.evaluate(x => go(x), pg); await p.waitForSelector(`#${pg}:not(.hidden)`); }
});
test("ko‘rinadigan har bir tugmaning amali bor", { user: "me" }, async p => {
  const dead = [];
  for (const pg of ["home", "shop", "ad", "add", "account", "about", "app"]) {
    await p.evaluate(x => go(x), pg); await p.waitForTimeout(150);
    dead.push(...await p.evaluate(pg => [...document.querySelectorAll("button")].filter(b => b.offsetParent && !b.disabled && !b.onclick && !b.__l && b.type !== "submit").map(b => pg + ": " + b.outerHTML.slice(0, 80)), pg));
    dead.push(...await p.evaluate(pg => [...document.querySelectorAll("a")].filter(a => a.offsetParent && !a.getAttribute("href")).map(a => pg + ": " + a.outerHTML.slice(0, 80)), pg));
  }
  assert.deepEqual(dead, []);
});
test("begona matn HTML sifatida ishlamaydi", { user: "me" }, async p => {
  await p.evaluate(() => go("shop")); await p.click("#listItems .cardlink"); await p.waitForSelector("#sheet .review");
  await p.waitForTimeout(200); assert.equal(await p.evaluate(() => window.__xss), undefined);
});
test("haydovchi xaritasida yo‘lovchi matni HTML sifatida ishlamaydi", { user: "driver" }, async p => {
  await p.evaluate(evil => { __db.taxi_orders.push({ id: 1, passenger_id: "x", passenger_name: evil, passenger_phone: "+998901112233", from_text: evil, from_lat: 38.3, from_lng: 67.7, to_text: "B", seats: 1, status: "new", created_at: new Date().toISOString() }); go("taxi"); }, EVIL);
  await p.waitForSelector(".leaflet-container"); await p.fill("#tTo", "Denov"); await p.click("#driverToggle");
  await p.click("#orderPopup .ride-cta"); await p.waitForSelector(".order-card.active");
  await p.click(".order-card.active button:has-text('Xaritada')").catch(() => {}); await p.waitForSelector(".leaflet-popup");
  await p.waitForTimeout(300);
  assert.equal(await p.evaluate(() => window.__xss), undefined);
  await p.click("text=Yetib keldim"); await p.click("text=Safarni yakunlash");
  await p.waitForFunction(() => __db.taxi_orders[0].status === "done");
  await p.click("#driverToggle"); await p.waitForFunction(() => __db.taxi_live.some(d => d.user_id === "driver" && !d.is_online));
});
test("yo‘lovchi taksi chaqiradi va bekor qiladi; xato yashirilmaydi", { user: "me" }, async p => {
  await p.evaluate(() => go("taxi")); await p.waitForSelector(".leaflet-container");
  await p.fill("#toText", "Denov"); await p.waitForFunction(() => !document.getElementById("rideOrder").disabled);
  await p.click("#rideOrder"); await p.waitForSelector("#rideActive:not(.hidden)");
  await p.evaluate(() => { window.__offline = true; }); await p.evaluate(() => { cancelMyOrder(); }); await p.click(".ask [type=submit]");
  await p.waitForSelector("#toast.show"); assert.equal(await p.evaluate(() => __db.taxi_orders[0].status), "new");
  await p.evaluate(() => { window.__offline = false; cancelMyOrder(); }); await p.click(".ask [type=submit]"); await p.waitForFunction(() => __db.taxi_orders.at(-1).status === "cancelled");
  assert.equal(await p.evaluate(() => __db.taxi_orders[0].status), "cancelled");
});
// navigator.geolocation o‘rniga: gps/net = [lat, lng, aniqlik] yoki xato kodi
const fakeGeo = (p, cfg) => p.evaluate(c => {
  Object.defineProperty(navigator, "geolocation", { configurable: true, value: { clearWatch() {}, watchPosition() { return 1; }, getCurrentPosition(ok, bad, o) {
    const v = o.enableHighAccuracy ? c.gps : c.net;
    setTimeout(() => Array.isArray(v) ? ok({ coords: { latitude: v[0], longitude: v[1], accuracy: v[2] } }) : bad({ code: v }), o.enableHighAccuracy ? 600 : 100);
  } } });
}, cfg);
const near = (lat, lng) => [([a, b]) => { if (!taxiMap) return false; const c = taxiMap.getCenter(); return Math.abs(c.lat - a) < .001 && Math.abs(c.lng - b) < .001; }, [lat, lng]];
test("joylashuv: bo‘lim ochilganda o‘zi topiladi, GPS ishlamasa tarmoq ishlaydi", { user: "me" }, async p => {
  await fakeGeo(p, { gps: 3, net: [38.4, 67.8, 900] });
  await p.evaluate(() => go("taxi")); await p.waitForFunction(...near(38.4, 67.8));
  assert.match(await p.textContent("#rideStatus"), /taxminiy/);
  await fakeGeo(p, { gps: [38.45, 67.85, 10], net: [38.4, 67.8, 900] });
  await p.click("#rideLocate"); await p.waitForFunction(...near(38.45, 67.85));
  await p.waitForFunction(() => document.getElementById("rideStatus").textContent === "");
});
test("joylashuv: birinchi so‘rovlar javobsiz qolsa, qayta so‘raydi", { user: "me" }, async p => {
  await fakeGeo(p, { gps: 2, net: 2 }); await p.evaluate(() => { go("taxi"); });
  await p.waitForTimeout(900); await fakeGeo(p, { gps: 2, net: [38.42, 67.82, 40] });
  await p.waitForFunction(...near(38.42, 67.82));
});
test("joylashuv: ruxsat yo‘q yoki GPS o‘chiq bo‘lsa, nima qilish aytiladi", { user: "me" }, async p => {
  await fakeGeo(p, { gps: 1, net: 1 }); await p.evaluate(() => go("taxi"));
  await p.waitForFunction(() => /ruxsat berilmagan/.test(document.getElementById("rideStatus").textContent));
  await fakeGeo(p, { gps: 3, net: 2 }); await p.click("#rideLocate");
  await p.waitForFunction(() => /GPS.*kod/.test(document.getElementById("rideStatus").textContent));
  assert.ok(!await p.evaluate(() => document.getElementById("rideLocate").classList.contains("busy")));
});
test("manzil qidirish: Surxondaryodan boshlaydi, topilmasa aytadi", { user: "me" }, async p => {
  const asked = [];
  await p.route(/nominatim.*search/, r => { const u = r.request().url(); if (/Denov|zzz/.test(u)) asked.push(u); r.fulfill({ headers: { "access-control-allow-origin": "*" }, json: /Denov/.test(u) ? [{ lat: "38.27", lon: "67.89", name: "Denov", display_name: "Denov, Surxondaryo" }] : [] }); });
  await p.evaluate(() => go("taxi")); await p.waitForSelector(".leaflet-container");
  await p.fill("#toText", "zzz"); await p.waitForFunction(() => /topilmadi/.test(document.getElementById("rideStatus").textContent));
  assert.equal(asked.length, 2); assert.match(asked[0], /bounded=1/);
  await p.fill("#toText", "Denov"); await p.waitForSelector("#toHints .hint"); assert.equal(await p.evaluate(() => rideTo.lat), null);
  await p.click("#toHints .hint"); assert.equal(await p.evaluate(() => rideTo.lat), 38.27);
  assert.equal(await p.textContent("#rideStatus"), "");
});
// Taksi bo‘limi: soxta manzil va yo‘l xizmatlari, aniq GPS
const openTaxi = async (p, geo = { gps: [38.4, 67.8, 10], net: [38.4, 67.8, 50] }) => {
  await p.route(/nominatim/, r => { const u = new URL(r.request().url()); r.fulfill({ headers: { "access-control-allow-origin": "*" }, json: u.pathname === "/reverse" ? { address: { road: "Ko‘cha " + (+u.searchParams.get("lat")).toFixed(3) } } : /Denov/.test(u.href) ? [{ lat: "38.27", lon: "67.89", name: "Denov", display_name: "Denov, Surxondaryo" }] : [] }); });
  await p.route(/project-osrm/, r => { const [a, b] = r.request().url().match(/driving\/([^?]+)/)[1].split(";").map(x => x.split(",").map(Number)); r.fulfill({ headers: { "access-control-allow-origin": "*" }, json: { routes: [{ distance: 20000, duration: 1200, geometry: { coordinates: [a, b] } }] } }); });
  await fakeGeo(p, geo); await p.evaluate(() => go("taxi"));
  if (Array.isArray(geo.net)) { await p.waitForFunction(...near(geo.net[0], geo.net[1])); await p.waitForTimeout(700); }
  else await p.waitForSelector(".leaflet-container");
};
const drag = async (p, dx, dy) => {
  const b = await p.locator("#taxiMap").boundingBox(), x = b.x + b.width / 2, y = b.y + 150;
  await p.mouse.move(x, y); await p.mouse.down(); await p.mouse.move(x + dx, y + dy, { steps: 6 }); await p.waitForTimeout(250); await p.mouse.up(); await p.waitForTimeout(150);
};
const route = p => p.evaluate(() => [rideFrom.lat, rideFrom.lng, rideTo?.lat, rideTo?.lng]);
test("yo‘nalish: tanlangan ikki nuqta xarita surilsa ham, buyurtma berilsa ham o‘zgarmaydi", { user: "me" }, async p => {
  await openTaxi(p);
  await p.click("#toPick"); await drag(p, -90, 60); await drag(p, -60, 20);
  await p.waitForFunction(() => /^Ko‘cha/.test(document.getElementById("toText").value));
  await p.click("#pickConfirm"); await p.waitForFunction(() => /so‘m/.test(document.getElementById("rideOrder").textContent));
  const want = await route(p);
  assert.ok(Math.abs(want[0] - 38.4) < 1e-4 && Math.abs(want[1] - 67.8) < 1e-4, "jo‘nash joyi GPS nuqtasida qoladi"); assert.ok(Math.abs(want[3] - 67.8) > .001);
  await drag(p, 120, 80); await p.click(".leaflet-control-zoom-out"); await p.waitForTimeout(400);
  await p.click("#rideLocate"); await p.waitForTimeout(800); await p.evaluate(() => { taxiMarkers.get("d1").openPopup(); return refreshOnline(); });
  assert.deepEqual(await route(p), want);
  await p.click("#rideOrder"); await p.waitForSelector("#rideActive:not(.hidden)"); await drag(p, 70, 40);
  const o = await p.evaluate(() => __db.taxi_orders[0]);
  assert.deepEqual([o.from_lat, o.from_lng, o.to_lat, o.to_lng], want); assert.ok(o.price_offer > 0); assert.match(o.to_text, /^Ko‘cha/);
  await p.evaluate(() => { cancelMyOrder(); }); await p.click(".ask [type=submit]"); await p.click("text=Qayta chaqirish"); assert.deepEqual(await route(p), want);
  assert.ok(await p.isVisible("#rideOrder"));
});
test("yo‘nalish: jo‘nash joyi faqat tasdiqlansa o‘zgaradi, «Orqaga» qaytaradi", { user: "me" }, async p => {
  await openTaxi(p); await p.fill("#toText", "Denov"); await p.click("#toHints .hint");
  const was = await route(p); assert.deepEqual(was.slice(2), [38.27, 67.89]);
  await p.click("#rowFrom"); await drag(p, 80, 50); assert.deepEqual(await route(p), was);
  await p.click("#pickCancel"); assert.deepEqual(await route(p), was);
  await p.click("#rowFrom"); await drag(p, 80, 50); await p.click("#pickConfirm");
  const now = await route(p); assert.notEqual(now[0], was[0]); assert.deepEqual(now.slice(2), was.slice(2));
  await p.click("#toPick"); await drag(p, 40, 0); await p.click("#pickCancel"); assert.deepEqual(await route(p), now);
});
test("yo‘nalish: turgan joy noma’lum bo‘lsa, avval tasdiq so‘raladi; ikki marta bosilsa bitta buyurtma", { user: "me" }, async p => {
  await openTaxi(p, { gps: 1, net: 1 }); await p.fill("#toText", "Denov"); await p.click("#toHints .hint");
  assert.ok(await p.isVisible("#pickConfirm")); assert.ok(!await p.isVisible("#rideOrder")); assert.match(await p.textContent("#rideStatus"), /turgan joyingizni/);
  await drag(p, 30, 30); await p.click("#pickConfirm"); await p.waitForFunction(() => /so‘m/.test(document.getElementById("rideOrder").textContent));
  await p.evaluate(() => { const b = document.getElementById("rideOrder"); b.click(); updateEta(); b.click(); });
  await p.waitForSelector("#rideActive:not(.hidden)"); assert.equal(await p.evaluate(() => __db.taxi_orders.length), 1);
});
test("internet yo‘q: xato va «Qayta yuklash»; soxta e’lon chiqmaydi", { user: "me", offline: true }, async p => {
  await p.waitForSelector("#latestList [role=alert]");
  assert.equal(await p.locator("article").count(), 0);
  await p.evaluate(() => { window.__offline = false; }); await p.click("text=Qayta yuklash"); await p.waitForSelector("#latestList article");
  await p.evaluate(() => { window.__offline = true; return loadAll(true).then(renderHome); });
  await p.waitForSelector("#latestList .notice.demo"); assert.ok(await p.locator("#latestList article").count() > 0);
});
test("oyna: «orqaga», Esc va fokus", { user: "me" }, async p => {
  await p.evaluate(() => go("shop")); await p.waitForSelector("#listItems .cardlink");
  await p.focus("#listItems .cardlink"); await p.keyboard.press("Enter"); await p.waitForSelector("#sheet:not(.hidden)");
  assert.ok(await p.evaluate(() => document.getElementById("sheet").contains(document.activeElement)));
  await p.keyboard.press("Escape"); await p.waitForSelector("#sheet", { state: "hidden" });
  await p.waitForFunction(() => document.activeElement.classList.contains("cardlink"));
  await p.click("#listItems .cardlink"); await p.goBack(); await p.waitForSelector("#sheet", { state: "hidden" });
  assert.equal(await p.evaluate(() => location.hash), "#shop");
  await p.click("#appBack"); await p.waitForSelector("#home:not(.hidden)");
});
test("robot: ochilib, javob beradi va sahifaga olib boradi", { user: "me" }, async p => {
  await p.click("#botFab"); await p.waitForSelector("#botPanel:not(.hidden)");
  await p.fill("#botText", "Taksi qanday chaqiriladi?"); await p.keyboard.press("Enter");
  await p.waitForFunction(() => document.querySelectorAll("#botMsgs .msg.bot:not(.typing)").length >= 2);
  assert.equal(await p.evaluate(() => typeof speakTts), "undefined");
  await p.goBack(); await p.waitForSelector("#botPanel", { state: "hidden" }); assert.ok(await p.isVisible("#home"));
});
test("e’lon yuborish: katta rasm kichrayadi, namuna ko‘rinadi", { user: "me" }, async p => {
  await p.evaluate(() => go("add")); await p.selectOption("#fKind", "ad");
  await p.fill("#fTitle", "Velosiped"); await p.fill("#x_price", "500000");
  const big = Buffer.from(await p.evaluate(async () => { const c = document.createElement("canvas"); c.width = 4000; c.height = 3000; const x = c.getContext("2d"); for (let i = 0; i < 4000; i++) { x.fillStyle = `hsl(${i * 37 % 360} 80% 50%)`; x.fillRect(Math.random() * 4000, Math.random() * 3000, 90, 90); } return c.toDataURL("image/png").split(",")[1]; }), "base64");
  await p.setInputFiles("#fPhoto", { name: "IMG.png", mimeType: "image/png", buffer: big }); await p.waitForSelector("#photoPreview:not(.hidden)");
  await p.click("#addSubmit"); await p.waitForFunction(() => document.getElementById("addStatus").textContent.includes("Rahmat"));
  const up = await p.evaluate(() => __calls.find(c => c[1] === "upload")[2]);
  assert.equal(up.w, 1280); assert.equal(up.type, "image/jpeg"); assert.ok(up.p.startsWith("me/")); assert.ok(up.size < big.length);
  assert.ok(await p.evaluate(() => __db.listings.some(l => l.title === "Velosiped" && l.extra.price === 500000)));
});
test("rasm bo‘lmagan fayl rad etiladi", { user: "me" }, async p => {
  await p.evaluate(() => go("add")); await p.selectOption("#fKind", "ad"); await p.fill("#fTitle", "Velosiped");
  await p.setInputFiles("#fPhoto", { name: "a.jpg", mimeType: "image/jpeg", buffer: Buffer.from("matn") });
  await p.click("#addSubmit"); await p.waitForFunction(() => document.getElementById("addStatus").textContent.includes("Rasm ochilmadi"));
  assert.ok(!await p.evaluate(() => __db.listings.some(l => l.title === "Velosiped")));
});
test("o‘z e’lonini o‘chirsa rasmi ham o‘chadi; sharh va shikoyat ishlaydi", { user: "me" }, async p => {
  await p.evaluate(() => go("account")); await p.click("#myListings button:has-text('O‘chirish')");
  await p.click(".ask button:has-text('Bekor qilish')"); await p.waitForSelector(".ask", { state: "detached" });
  assert.ok(await p.evaluate(() => __db.listings.some(l => l.id === 7)));
  await p.click("#myListings button:has-text('O‘chirish')"); await p.click(".ask button[type=submit]");
  await p.waitForFunction(() => __calls.some(c => c[1] === "remove"));
  assert.deepEqual(await p.evaluate(() => __calls.find(c => c[1] === "remove")[2]), ["me/a.jpg"]);
  await p.evaluate(() => go("ad")); await p.click("#listItems .cardlink:text('Sigir')");
  await p.click("[aria-label='4 yulduz']"); await p.click(".rform button.primary"); await p.waitForFunction(() => __db.reviews.some(r => r.rating === 4));
  await p.click("#sheet button:has-text('Shikoyat')"); await p.click(".reason"); await p.click(".report-send"); await p.waitForFunction(() => __db.reports.length === 1);
});
test("mehmon: e’lon va hisob uchun kirish so‘raladi", {}, async p => {
  await p.evaluate(() => go("add")); await p.waitForSelector("#addLogin:not(.hidden)"); assert.ok(!await p.isVisible("#addForm"));
  await p.click("#addLogin .google-btn"); await p.waitForFunction(() => __calls.some(c => c[1] === "google"));
  await p.evaluate(() => go("admin")); assert.ok(!await p.isVisible("#adminPanel"));
});
test("administrator: tasdiqlaydi", { user: "me", admin: true }, async p => {
  await p.evaluate(() => { __db.listings.push({ ...__db.listings[2], id: 50, title: "Kutayotgan", is_approved: false }); go("admin"); });
  await p.click("#pendingList button:has-text('Tasdiqlash')"); await p.waitForFunction(() => __db.listings.find(l => l.id === 50).is_approved);
});
test("telefon inglizcha bo‘lsa ham hammasi o‘zbekcha", { user: "me" }, async p => {
  assert.equal(await p.evaluate(() => navigator.language), "en-US");
  assert.equal(await p.evaluate(() => document.documentElement.translate), false);
  assert.ok(await p.locator('meta[name=google][content=notranslate]').count());
  for (const f of ["privacy.html", "terms.html"]) assert.match(fs.readFileSync(path.join(ROOT, f), "utf8"), /translate="no"/);
  await p.evaluate(() => go("add")); await p.selectOption("#fKind", "ad"); await p.fill("#fTitle", ""); await p.click("#addSubmit");
  assert.equal(await p.textContent("#fTitleError"), "Bu maydonni to‘ldiring.");
  assert.equal(await p.evaluate(() => document.activeElement.id), "fTitle");
  assert.equal(await p.textContent("#fPhotoName"), "Rasm tanlanmagan");
  await p.fill("#fTitle", "Velosiped"); assert.equal(await p.locator("#fTitleError").count(), 0);
  await p.click("#addSubmit"); await p.waitForFunction(() => __db.listings.some(l => l.title === "Velosiped"));
  assert.match(await p.evaluate(() => timeAgo("2026-03-05T09:00:00Z")), /^05\.03\.2026$|daqiqa|soat|kun|hozir/);
  assert.match(await p.evaluate(() => clock(new Date(2026, 0, 1, 15, 4, 9))), /^15:04:09$/);
});
test("savol oynasi: Esc, orqadagi oynani yopmaydi; hisobni o‘chirish yozib tasdiqlanadi", { user: "me" }, async p => {
  await p.evaluate(() => go("shop")); await p.click("#listItems .cardlink"); await p.waitForSelector("#sheet:not(.hidden)");
  await p.evaluate(() => { askUser("Sinov?").then(v => window.__a = v); }); await p.waitForSelector(".ask");
  await p.keyboard.press("Escape"); await p.waitForFunction(() => window.__a === null);
  assert.ok(await p.isVisible("#sheet")); await p.keyboard.press("Escape"); await p.waitForSelector("#sheet", { state: "hidden" });
  await p.evaluate(() => go("account")); await p.click("#deleteAccountBtn"); await p.click(".ask [type=submit]");
  await p.fill(".ask input", "yo‘q"); await p.click(".ask [type=submit]");
  await p.waitForFunction(() => document.getElementById("deleteAccountStatus").textContent === "Bekor qilindi.");
  assert.ok(!await p.evaluate(() => __calls.some(c => c[0] === "rpc" && /delete/.test(c[1]))));
});

(async () => {
  const srv = http.createServer((q, r) => {
    const f = path.join(ROOT, decodeURIComponent(q.url.split(/[?#]/)[0]).replace(/\/$/, "/index.html"));
    if (!f.startsWith(ROOT) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); }
    r.writeHead(200, { "content-type": TYPES[path.extname(f)] || "application/octet-stream" }); fs.createReadStream(f).pipe(r);
  }).listen(0);
  const base = `http://127.0.0.1:${srv.address().port}/`;
  const browser = await chromium.launch();
  let failed = 0;
  const run = async ({ name, cfg, fn }) => {
    const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, locale: "en-US", serviceWorkers: "block", geolocation: { latitude: 38.34, longitude: 67.73 }, permissions: ["geolocation"] });
    ctx.setDefaultTimeout(8000);
    const errs = [], missing = [];
    await ctx.route(u => !u.href.startsWith(base) && !/^(data|blob):/.test(u.protocol), r => r.abort());
    await ctx.route(/vendor\/supabase/, r => r.fulfill({ contentType: "text/javascript", body: `window.__offline=${!!cfg.offline};(${stub})(${JSON.stringify({ ...cfg, tables: tables() })})` }));
    await ctx.addInitScript(() => {
      sessionStorage.setItem("introPlayed", "1"); sessionStorage.setItem("botHinted", "1"); localStorage.setItem("welcomed", "1"); localStorage.setItem("tourDone", "1");
      const add = EventTarget.prototype.addEventListener;
      EventTarget.prototype.addEventListener = function (t, ...a) { if (t === "click" && this instanceof Element) this.__l = true; return add.call(this, t, ...a); };
    });
    const p = await ctx.newPage();
    p.on("pageerror", e => errs.push(e.message)); p.on("dialog", d => { errs.push("telefon tilidagi oyna ochildi: " + d.message()); d.accept(); });
    p.on("response", r => { if (r.status() === 404) missing.push(r.url()); });
    try {
      await p.goto(base); await p.waitForFunction(() => document.getElementById("splash").classList.contains("out"));
      await fn(p); assert.deepEqual(errs, []); assert.deepEqual(missing, []);
      console.log("✓", name);
    } catch (e) { failed++; console.log("✗", name, "\n   ", String(e.message).split("\n").slice(0, 8).join("\n    "), errs); }
    await ctx.close();
  };
  const queue = [...tests];
  await Promise.all([1, 2, 3].map(async () => { while (queue.length) await run(queue.shift()); }));
  await browser.close(); srv.close();
  console.log(failed ? `${failed} ta test o‘tmadi` : `Hammasi o‘tdi: ${tests.length} ta test`);
  process.exit(failed ? 1 : 0);
})();
