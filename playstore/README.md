# Vaxshivor — Google Play'ga chiqarish

Bu papkada Play Market uchun kerakli hamma narsa tayyor: rasmlar, matnlar, so'rovnomalarga javoblar va qadamma-qadam yo'riqnoma.

## Tayyor narsalar

| Nima | Fayl yoki manzil |
|---|---|
| Ilova belgisi 512×512 | `icon-512.png` |
| Reklama rasmi 1024×500 | `feature-graphic.png` |
| Ekran rasmlari 1080×1920 (6 ta) | `screenshots/` |
| Maxfiylik siyosati | https://ibotovdavron.github.io/sofi-ollohyor-telegram/vaxshivor/privacy.html |
| Hisobni o'chirish yo'riqnomasi | https://ibotovdavron.github.io/sofi-ollohyor-telegram/vaxshivor/privacy.html#delete |
| Foydalanish shartlari | https://ibotovdavron.github.io/sofi-ollohyor-telegram/vaxshivor/terms.html |
| Digital Asset Links namunasi | `assetlinks.json` |

Ilovaning o'zida Google talab qiladigan narsalar bor:
- **Hisobni o'chirish**: «Mening hisobim» → «Hisobimni o'chirish».
- **Shikoyat qilish**: har bir e'lon va sharhda «⚠️ Shikoyat» tugmasi, shikoyatlar administrator panelida.
- **Foydalanuvchini yashirish**: shikoyat yuborishda belgilanadi.
- **Moderatsiya**: har bir e'lon administrator tasdiqlagandan keyin chiqadi.

> Ekran rasmlaridagi e'lonlar va xarita namuna sifatida chizilgan. Ilova ishga tushgach, telefoningizdan haqiqiy skrinshotlar olib, ularni almashtirsangiz yanada yaxshi bo'ladi.

---

## 1-qadam. Dasturchi hisobi

1. https://play.google.com/console saytiga Google hisobingiz bilan kiring.
2. **Shaxsiy (Personal)** hisob turini tanlang, 25 $ to'lang (bir martalik, xalqaro karta bilan).
3. Pasport bilan shaxsingizni tasdiqlang. Bu bir necha kun olishi mumkin.

## 2-qadam. Ilova faylini (.aab) yasash

1. https://www.pwabuilder.com saytini oching.
2. Manzilni kiriting: `https://ibotovdavron.github.io/sofi-ollohyor-telegram/vaxshivor/` → **Start**.
3. **Package for stores** → **Android** → **Google Play** → **Generate Package** oynasida:
   - **Package ID:** `uz.vaxshivor.app`
   - **App name:** `Vaxshivor`
   - **Launcher name:** `Vaxshivor`
   - **Display mode:** `Standalone`
   - **Status bar / Nav bar color:** `#F2F3F5`
   - **Signing key:** `Create new` (ism, tashkilot va parollarni o'zingiz to'ldirasiz)
4. **Download** bosing. Zip fayl ichida bo'ladi:
   - `*.aab` — Play Console'ga yuklanadigan fayl;
   - `signing.keystore` va `signing-key-info.txt` — imzo kaliti va uning parollari;
   - `assetlinks.json` — ilova bilan saytni bog'lash fayli.

> ⚠️ **`signing.keystore` va `signing-key-info.txt` fayllarini xavfsiz joyda saqlang** (masalan, Google Drive'ning shaxsiy papkasida va fleshkada). Ular yo'qolsa, ilovani yangilash qiyinlashadi. Hech kimga yubormang va GitHub'ga yuklamang.

## 3-qadam. Ilova bilan saytni bog'lash (Digital Asset Links)

Busiz ilova tepasida brauzer manzil qatori ko'rinib turadi.

Fayl domenning eng ildizida turishi kerak: `https://ibotovdavron.github.io/.well-known/assetlinks.json`. Buning uchun GitHub'da **`ibotovdavron.github.io`** nomli alohida repozitoriy kerak bo'ladi.

1. Play Console'da ilovani yaratgach: **Test and release → App integrity → App signing** bo'limidan **SHA-256 certificate fingerprint**ni nusxalang (bu Google Play imzo kaliti).
2. PWABuilder bergan `signing-key-info.txt` faylidagi SHA-256 barmoq izini ham oling.
3. Ikkala barmoq izini yuboring: men `ibotovdavron.github.io` repozitoriysini ochishni taklif qilaman va faylni joylab beraman. Shablon shu papkadagi `assetlinks.json`da.

## 4-qadam. Play Console'da ilova yaratish

**Create app** → nomi: `Vaxshivor`, til: o'zbekcha, turi: **App**, narxi: **Free**.

### Do'kon sahifasi (Main store listing)

**Ilova nomi** (30 belgigacha):
```
Vaxshivor — qishloq ilovasi
```

**Qisqa tavsif** (80 belgigacha):
```
Taksi chaqirish, do‘kon, ustalar, e’lonlar va ish — Vaxshivor qishlog‘i uchun
```

**To'liq tavsif:**
```
Vaxshivor — Surxondaryo viloyati, Oltinsoy tumanidagi Vaxshivor qishlog‘i aholisi uchun bepul ilova. Kundalik kerakli xizmatlar endi bir joyda.

🚕 TAKSI
• Xaritada turgan joyingizni belgilang, borish manzilini tanlang — narx va masofa oldindan ko‘rsatiladi.
• Buyurtma liniyadagi haydovchilarga boradi, qabul qilgan haydovchi va uning yo‘li xaritada ko‘rinadi.
• Haydovchilar «Liniyaga chiqish» tugmasi bilan buyurtma qabul qiladi.

🛍️ DO‘KON
• Qishloq do‘konlari va sotuvchilarning mahsulotlari, narxlari va chegirmalari.
• Yoqqan mahsulotlarni saralanganlarga qo‘shing, baho va sharhlarni o‘qing.
• Sotuvchiga bir bosishda qo‘ng‘iroq qiling.

🔧 USTALAR
• Elektrik, santexnik, quruvchi, payvandchi, mebelchi va boshqa ustalar.
• Tajribasi, bahosi va boshqa mijozlar sharhlari bilan.

📰 E’LONLAR VA YANGILIKLAR
• Sotaman, olaman, ijara, chorva, yo‘qolgan-topilgan buyumlar va qishloq xabarlari.

💼 ISH
• Bo‘sh ish o‘rinlari, kunlik va mavsumiy ishlar, ish qidirayotganlar.

🏔️ QISHLOQ HAQIDA
• Vaxshivor tarixi, buyuk shoir So‘fi Olloyor haqida ma’lumot va qishloqqa yo‘l.

✅ XAVFSIZ VA QULAY
• Google hisobi bilan bir bosishda ro‘yxatdan o‘tish.
• Har bir e’lon saytda chiqishidan oldin tekshiriladi.
• Nomaqbul e’lon va sharhlar ustidan shikoyat qilish va foydalanuvchini yashirish mumkin.
• Hisobingizni istalgan paytda ilovaning o‘zida o‘chirishingiz mumkin.

E’lon berish bepul. Ilovada reklama yo‘q.
```

**Rasmlar:** `icon-512.png`, `feature-graphic.png`, `screenshots/` papkasidagi 6 ta rasm.

**Toifa:** Lifestyle (Turmush tarzi). **Teglar:** Taxi, Shopping, Local.

**Aloqa:** elektron pochta — Play Console'dagi dasturchi pochtangiz.

### App content (Ilova mazmuni) bo'limi

| Savol | Javob |
|---|---|
| Privacy policy | `https://ibotovdavron.github.io/sofi-ollohyor-telegram/vaxshivor/privacy.html` |
| Ads (Reklama bormi?) | **No** |
| App access (Kirish kerakmi?) | **All or some functionality is restricted** → izoh: «Ilovani kirmasdan ko'rish mumkin. E'lon berish, baho qo'yish va taksi chaqirish uchun istalgan Google hisobi bilan "Google orqali kirish" tugmasini bosing.» |
| Content rating | So'rovnomada: foydalanuvchilar o'zaro muloqot qiladi — **Yes**; foydalanuvchi kontenti (e'lon, sharh) — **Yes**; joylashuvni boshqalar bilan ulashish — **Yes** (taksi haydovchisi); zo'ravonlik, qimor, giyohvandlik — **No** |
| Target audience | **13–15, 16–17, 18+** (13 yoshdan kichiklar uchun emas) |
| News app | **No** |
| Government app | **No** |
| Financial features | **No** |
| Health | **No** |
| Account deletion | **Yes** — URL: `https://ibotovdavron.github.io/sofi-ollohyor-telegram/vaxshivor/privacy.html#delete` |

### Data safety (Ma'lumotlar xavfsizligi)

- **Ma'lumot yig'iladimi?** Yes. **Uchinchi tomonga beriladimi (shared)?** No.
- **Uzatishda shifrlanadimi?** Yes. **Foydalanuvchi o'chirishni so'ray oladimi?** Yes.

| Ma'lumot turi | Yig'iladi | Majburiymi | Maqsad |
|---|---|---|---|
| Location → Precise location | Ha | Ixtiyoriy (taksi) | App functionality |
| Personal info → Name | Ha | Majburiy | App functionality, Account management |
| Personal info → Email address | Ha | Majburiy | Account management |
| Personal info → Phone number | Ha | Majburiy | App functionality |
| Personal info → User IDs | Ha | Majburiy | Account management |
| Personal info → Other info (yosh, kasb, mashina raqami) | Ha | Majburiy | App functionality |
| Photos and videos → Photos | Ha | Ixtiyoriy | App functionality |
| App activity → Other user-generated content (e'lon, sharh, shikoyat) | Ha | Ixtiyoriy | App functionality |

## 5-qadam. Yopiq sinov (12 kishi, 14 kun)

2023-yil noyabridan keyin ochilgan shaxsiy hisoblar uchun Google talabi:

1. **Test and release → Testing → Closed testing** → yangi trek yarating.
2. `*.aab` faylini yuklang.
3. **Testers** bo'limiga kamida **12 kishining Gmail manzilini** qo'shing (qishloqdoshlaringiz bo'lsa bo'ladi).
4. Ular havola orqali ilovani o'rnatib, **14 kun** davomida ishlatib turishi kerak.

## 6-qadam. Hammaga chiqarish

14 kundan keyin **Production** → **Apply for production** → savollarga javob bering → **Send for review**. Google tekshiruvi odatda bir necha kun oladi.

---

## Keyinroq ilovani yangilash

Sayt yangilanganda ilova ham o'zi yangilanadi: ichida sayt ochiladi, qayta yuklash shart emas. Faqat ilova nomi, belgisi yoki ruxsatlari o'zgarsa, PWABuilder'da **o'sha imzo kaliti bilan** yangi `.aab` yasab, versiya raqamini oshirib yuklash kerak.

## Bilish kerak bo'lgan cheklov

Ilova yopiq turganda (fonda) haydovchining joylashuvi yuborilmaydi va yangi buyurtma xabari kelmaydi. Buning uchun alohida, to'liq Android ilovasi kerak bo'ladi.
