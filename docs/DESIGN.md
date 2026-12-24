# Vaxshivor dizayn tizimi

**Shaxsiyati:** ishonchli, iliq, sodda. Ranglar va naqsh qishloqning o‘zidan olingan: maqbara gumbazining firuzasi, koshin ko‘ki, g‘isht va za’faron. Sakkiz qirrali girih naqshi faqat ikki joyda ishlatiladi: katta sarlavha paneli (`--girih`) va bo‘sh/xato holati ikonkasi.

## Fayllar
| Fayl | Vazifasi |
|---|---|
| `vaxshivor/styles/design-system.css` | Tokenlar, komponentlar, kun/tun, harakat, katta ekran. **Ko‘rinishni shu yerda o‘zgartiring.** |
| `vaxshivor/styles/app.css` | Ekranlarning joylashuvi (tuzilma), kirish animatsiyasi, robot. |
| `vaxshivor/index.html` | Belgilar (`<symbol id="i-…">`) va mantiq. |

## Ranglar
Har bir rangning ikki qismi bor: to‘q (matn, ikonka) va `-soft` (fon). Tun rejimi — faqat `html.dark` ichidagi tokenlar qiymati; komponentga alohida qoida yozilmaydi.

| Token | Ma’nosi |
|---|---|
| `--brand` | asosiy tugma, havola, faol bo‘lim, E’lonlar |
| `--lapis` | Do‘kon | 
| `--saffron` / `--saffron-ink` | Taksi (fon / matn) |
| `--brick` | Ustalar |
| `--plum` | Ish |
| `--leaf` | qo‘ng‘iroq, muvaffaqiyat |
| `--garnet` | chegirma, o‘chirish, xavf |
| `--bg --card --card2 --border --line` | yuzalar |
| `--text --text-2 --muted` | matn darajalari (muted ham fonda 4.5:1 dan yuqori) |

Bitta ekranda bitta asosiy (`.primary`) tugma bo‘lsin. Yangi xom rang (`#…`) yozmang — token qo‘shing.

## Shrift
Onest (OFL, o‘zimizda saqlanadi; lotin, kirill, `o‘ g‘` belgilari bor). Sarlavha 700, siqiq harf oralig‘i (−0.02…−0.03em); matn 16px; izoh 12.5–14px.

## O‘lchamlar
Burchak: `--r-s 10`, `--r-m 14` (tugma, maydon), `--r-l 20` (karta), `--r-xl 26` (panel, oyna). Tugma balandligi kamida 44px. Soya faqat ko‘tarilgan narsada (`--shadow-lift`, `--shadow-float`); oddiy karta chegara bilan ajraladi.

## Belgilar
Bitta oila: Lucide (ISC), 1.9px chiziq. JS da `el("button", {}, "📞 Qo‘ng‘iroq")` yozilsa, belgi `ICONS` jadvali orqali avtomatik chiziqli ikonkaga aylanadi. `textContent` o‘rniga `setText(node, matn)` ishlating.

## Holatlar
`skeleton()` — yuklanish · `loadNotice(retry)` — xato/saqlangan nusxa · `.empty` — bo‘sh · `toast()` — qisqa xabar · `.status-ok / .status-pending` — holat.

## Harakat
160ms (bosish, rang) va 320ms (sahifa, oyna), `--ease`. Faqat `transform/opacity`. `prefers-reduced-motion` da hammasi o‘chadi.

## Ekranlar
< 700px telefon · 700–1023 planshet · ≥ 1024 kompyuter.
