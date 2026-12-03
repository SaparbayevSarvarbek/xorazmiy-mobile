# xorazmiy_app — Maktab CRM mobil ilovasi (Flutter)

Ota-ona, o'quvchi, o'qituvchi (sinf rahbari bilan), direktor, operator va moliya uchun bitta ilova.
Rol kirishdan keyin `GET /me/access/` bo'yicha aniqlanadi va pastki menyu shunga moslashadi.

## Ishga tushirish

```bash
cp .env.example .env          # API_URL ni sozlang
flutter pub get
flutter run --dart-define-from-file=.env
```

Backend lokal ishlayotgan bo'lsa (`uv run python manage.py runserver 0.0.0.0:8000`), demo akkauntlar
`seed_demo` buyrug'i bilan yaratiladi (parol `parol123`, kod — server logida va "Sinov rejimi" yozuvida).

## Tekshirish

```bash
flutter analyze
flutter test
```

## Tuzilma (feature-first)

| Papka | Nima |
|---|---|
| `lib/core/` | API mijozi (dio, refresh, oflayn kesh), sessiya, sozlamalar, tema (tokenlar), UI komponentlari, formatlash, UZ/RU |
| `lib/routing/` | go_router: marshrutlar va sessiyaga qarab yo'naltirish |
| `lib/features/auth/` | Splash, til, telefon, Telegram bot, kod, parol, o'quvchi kirishi, yangi parol, bloklangan, rejim tanlash, tizim ekranlari |
| `lib/features/shell/` | Rolga mos pastki menyu |
| `lib/features/common/` | Bildirishnomalar, e'lonlar, profil va sozlamalar, parolni o'zgartirish |
| `lib/features/shared/` | Jadval, baholar, fan, chek, umumiy modellar va provayderlar |
| `lib/features/parent/` | Ota-ona: bosh sahifa, kirish/chiqish, davomat, sababli, to'lov (Payme/Click), shartnoma, farzand profili, Telegram so'rovlari |
| `lib/features/student/` | O'quvchi: bugun, vazifalar |
| `lib/features/teacher/` | O'qituvchi: bugun, dars markazi, davomat, baho, jurnal, uy vazifasi, ish soatlari, oylik |
| `lib/features/homeroom/` | Sinf rahbari: sinfim, sinf davomati, o'quvchi, ota-onalar, hisobot, signallar |
| `lib/features/director/` | Direktor: panel, filial almashtirgich, qabul, xodimlar, qarz va tushum |
| `lib/features/leads/` | Operator va direktor: leadlar, tafsilot, uchrashuvlar, yangi lead |
| `lib/features/finance/` | Moliya: qarzdorlar, to'lovni qayd etish, kassa |

Dizayn manbasi: `design/prototype/mobile/` (v2) va `design/shared/tokens.css`. Ranglar `lib/core/theme/palette.dart` da
tokenlar bilan 1:1; brend almashtirilsa faqat shu fayl o'zgaradi. Barcha xatolar snackbarda (DEC-22).

## Hali ulanmagan

- **Push (FCM/APNs)** — Firebase loyihasi va `google-services.json` / `GoogleService-Info.plist` kerak.
  Backend tomoni tayyor (`POST /me/devices/`).
- **Do'konga chiqarish** — imzolash kalitlari, ikonka va do'kon sahifalari.
