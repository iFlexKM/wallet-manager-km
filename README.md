# Wallet Manager

[![Website](https://img.shields.io/badge/Website-walletmanager.pages.dev-175E4C)](https://walletmanager.pages.dev)

An offline-first personal finance Android app built with Flutter (package `com.kamlesh.walletmanager`), Riverpod, and SQLite (`sqflite`, schema v4), paired with its static Next.js showcase website in `website/` (hosted on Cloudflare Pages).

## Design System — Quiet Ledger

- **Calm, minimalist UI** with hairline dividers, 8pt spacing grid, 20px side padding, 16px card radius, 12px button radius, and 48px+ touch targets.
- **Bundled Inter font** (400 / 500 / 600) with tabular numerals and verified Indian Rupee (`₹`) glyph support, Indian number formatting, and WCAG AA contrast in both Light (`#F7F8F7` / `#FFFFFF`) and Dark (`#0F1311` / `#171C19`) modes.
- **Signs & icons paired with amounts** (`+`, `−`, `⇄`) so meaning is never conveyed by color alone.

## Key Features

- **Home & Fast Add** — Greeting, total balance with privacy toggle, month flow bar, one-line budget status, horizontal accounts row, 5 recent transactions, udhaar & goals rows, and a custom-keypad Add Transaction flow.
- **Activity, Search & Calendar** — Date-grouped list with daily net totals, search, type/account/category/amount/date filters, calendar view, and swipe-to-delete with Undo.
- **Insights & Budgets** — Interactive donut chart, spending/income trend chart, hairline category breakdown, and monthly category budgets with alerts and Undo on delete.
- **Recurring Bills & EMIs** — Weekly, monthly, and yearly rules that preserve the original `start_date` anchor day (e.g. `31 Jan → 28 Feb → 31 Mar`, leap-day `29 Feb`). Auto-log runs safely on app start and every resume with a concurrency guard and duplicate prevention.
- **Savings Goals & Udhaar** — Track savings progress and lent/borrowed entries with one-tap ledger settlement and double-tap-safe saving states.
- **Receipts, CSV & PDF** — Private on-device receipt photos, CSV export/import (deduplicates matching explicit IDs without skipping distinct explicit IDs; falls back to signature only when ID is blank), and monthly A4 PDF summary reports.
- **Backup & Restore** — Local and Google Drive `appDataFolder` backup archives (`.wmbak`) that include receipt photos plus `manifest.json`. Legacy `.sqlite` backups remain restorable. Invalid, corrupt, path-traversal, or newer-version backups are safely rejected.
- **Security & Privacy** — 4-digit passcode (salted SHA-256 hash in `flutter_secure_storage`) with persistent escalating lockout delay after 5 wrong tries, biometric unlock (`local_auth`), and `FLAG_SECURE` to hide balances in Recent Apps.
- **Optional Sign-In & Account Deletion** — Optional Firebase Auth (email/password or Google Sign-In; handles email and display name only—financial records stay off Firebase). `More → Delete account permanently` cancels all scheduled notifications, offers Google Drive backup deletion (and reports failures), wipes local data/receipts/settings, and deletes the Firebase account if signed in.
- **In-App Updater** — Checks GitHub Releases API, downloads the APK with progress, and launches the Android installer with user confirmation.

## Privacy Note

Local SQLite and receipt files live inside Android's private app storage without a separate app-level DB encryption password. Because `android:allowBackup` is not disabled in `AndroidManifest.xml`, Android system backup may include local app data depending on device settings. See [website/app/privacy/page.tsx](website/app/privacy/page.tsx) for the full privacy policy.

## Tech Stack

- **Mobile (Android):** Flutter, Dart (`>=3.0.0 <4.0.0`), Riverpod, `sqflite`, `archive`, `fl_chart`, `intl`, `local_auth`, `flutter_secure_storage`, `flutter_local_notifications`, `firebase_core`, `firebase_auth`, `google_sign_in`, `googleapis`, `dio`, `csv`, `pdf`, `share_plus`, `file_picker`, `image_picker`
- **Website:** Next.js 16.5.3 (static export to `out/`), React 19, TypeScript, Tailwind CSS 3, Lucide React
- **Hosting & CI:** Cloudflare Pages (`website/`), GitHub Actions (`.github/workflows/build-apk.yml`)

## Development

```bash
flutter pub get
flutter analyze
flutter test
```

For the showcase website:

```bash
cd website
npm install
npm run build
```

## License

MIT License — built by [Kamlesh Mali](https://kamleshmali.pages.dev) ([@iFlexKM](https://github.com/iFlexKM)).
