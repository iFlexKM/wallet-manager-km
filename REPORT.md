# Wallet Manager v2 ("Quiet Ledger") — Final Report

**Branch:** `v2-quiet-ledger` (local only — nothing pushed, merged, tagged, or released)  
**Secrets handling:** `android/app/google-services.json` was never read, modified, printed, or committed. No keystores or credentials were touched.

## Commit History on `v2-quiet-ledger`
| Commit | Stage | Summary |
| --- | --- | --- |
| `cc5ad4f` | Baseline | Initial local git baseline before changes (extracted folder had no `.git`) |
| `0d9c395` | Stage 1 | Bug fixes (recurring auto-log, anchor day, button disabling, CSV ID dedup, `.wmbak` backup with receipts & validation, delete account Drive/notification cleanup, passcode lockout, `FLAG_SECURE`) + tests |
| `7c63e4a` | Stage 2 | Quiet Ledger design system tokens, WCAG AA tests, bundled Inter 400/500/600 TTF fonts (rupee glyph verified) |
| `e9c3251` | Stage 3 | Quiet Ledger screens (Home, Bottom Nav, fast Add Transaction, Activity, Insights, More, Search, Budgets Undo), weight normalization to 400/500/600, blur/gradient removal, 360px / 1.3x font overflow test |
| `5523984` | Stage 4 | Next.js `16.5.3` update + verified static export build, truthful privacy policy, updated website copy, FAQ line, and `README.md` |

---

## What Changed

### Stage 1 — Bug Fixes
1. **Recurring auto-log lifecycle & concurrency safety** ([main.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/main.dart), [recurring_provider.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/features/recurring/providers/recurring_provider.dart), [app_database.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/core/database/app_database.dart))
   - Runs `processDueAutoLogs()` on app startup and on every `AppLifecycleState.resumed`.
   - Added `RecurringAutoLogCoordinator` single-flight guard so two runs never execute concurrently.
   - Added `logRecurringOccurrenceAtomic(...)` inside a SQLite transaction checking for existing `(recurring_id, calendar day)` entries so duplicates are prevented.
2. **Anchor day preservation** ([recurring_model.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/features/recurring/models/recurring_model.dart))
   - `RecurringModel.computeNextDueDate` now accepts `startDate` so monthly schedules preserve day 31 (`31 Jan → 28 Feb → 31 Mar → 30 Apr → 31 May`) and yearly schedules preserve leap-day `29 Feb`.
   - Wired `startDate: item.startDate` in both `processDueAutoLogs()` and `logNow()`.
3. **Disable buttons while saving**
   - Guarded Udhaar settle dialog & editor sheet ([udhaar_screen.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/features/udhaar/screens/udhaar_screen.dart)).
   - Guarded Recurring "Log now" via `state.loggingIds` & editor sheet ([recurring_screen.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/features/recurring/screens/recurring_screen.dart)).
   - Guarded Savings Goal contribute dialog & editor sheet ([savings_goals_screen.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/features/goals/screens/savings_goals_screen.dart)).
   - Guarded Transaction form save/delete/copy ([transaction_form_modal.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/features/transactions/screens/transaction_form_modal.dart)) and Account dialog ([add_edit_account_dialog.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/features/accounts/screens/add_edit_account_dialog.dart)).
4. **CSV import deduplication fix** ([csv_service.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/core/services/csv_service.dart))
   - Explicit transaction IDs are deduplicated strictly by ID (different explicit IDs are imported even when date/amount/note match). Signature deduplication applies only when Transaction ID is blank.
5. **Full backup with receipts & safe validation** ([backup_service.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/core/services/backup_service.dart), [google_drive_service.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/core/services/google_drive_service.dart), [backup_sync_screen.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/features/settings/screens/backup_sync_screen.dart))
   - Added `archive: ^4.0.0` (already transitive in `pubspec.lock`, now direct) to create `.wmbak` zip archives with `manifest.json`, WAL-checkpointed `database.sqlite`, and `receipts/*`.
   - Legacy `.sqlite` backups remain restorable both locally and from Google Drive.
   - Added zip-slip path traversal rejection, SQLite magic-header check, `PRAGMA user_version` check (rejecting newer schemas safely), and `PRAGMA integrity_check` before touching the live DB.
6. **Account deletion completeness** ([more_tab_screen.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/features/settings/screens/more_tab_screen.dart), [notification_service.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/core/services/notification_service.dart))
   - Added `cancelAllNotifications()` during account deletion.
   - Added confirmation checkbox to delete Google Drive backups (`.wmbak` and legacy `.sqlite`).
   - Added `deleteBackupFromDrive()`. If Drive deletion fails, presents Retry / Continue anyway / Cancel and surfaces a follow-up snackbar if deletion continued.
7. **Passcode brute-force lockout** ([auth_service.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/core/services/auth_service.dart), [passcode_lock_screen.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/features/security/screens/passcode_lock_screen.dart))
   - `PasscodeLockoutPolicy`: 4 free attempts, then 30s → 60s → 120s → 300s → 900s (15 min cap).
   - Failed attempts and `lockoutUntilMs` persist in `flutter_secure_storage` across app restarts; reset on valid PIN or biometric unlock.
8. **Recent-apps privacy (`FLAG_SECURE`)** ([MainActivity.java](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/android/app/src/main/java/com/kamlesh/walletmanager/MainActivity.java))
   - Added `WindowManager.LayoutParams.FLAG_SECURE` in `onCreate`.
9. Also cleared all 6 pre-existing `DropdownButtonFormField.value` deprecation infos (`initialValue`).

### Stage 2 — Design System "Quiet Ledger"
- Bundled official open-source **Inter** static TTF weights 400 (`Inter-Regular.ttf`), 500 (`Inter-Medium.ttf`), and 600 (`Inter-SemiBold.ttf`) in `assets/fonts/` and registered them in `pubspec.yaml`.
- Verified `₹` (`U+20B9`, gid `1315`, cmap format 4) is present in all three font files via a Node TrueType cmap check.
- Applied exact Light / Dark palette tokens in [app_colors.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/core/theme/app_colors.dart) and [app_theme.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/core/theme/app_theme.dart): 40/20/15/13 sizes, 400/500/600 weights, 8pt grid, 20px side padding, 16px card radius, 12px button radius, 48px+ touch targets, tabular figures.
- Refactored `glass_widgets.dart`, `neo_widgets.dart`, and `app_empty_state.dart` to calm hairline surfaces with zero blur, zero hard shadows, zero gradients, and zero pastel blocks. Added reusable primitives in [quiet_ledger_widgets.dart](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/lib/core/widgets/quiet_ledger_widgets.dart).
- Verified WCAG AA contrast (`>= 4.5:1`) for all primary/secondary/semantic pairs in both modes via unit tests.

### Stage 3 — Screens
- Rebuilt **Home** (`dashboard_screen.dart`), **Bottom Nav** (`main_bottom_nav_scaffold.dart`), **Add Transaction** (`transaction_form_modal.dart`), **Activity** (`activity_screen.dart`), **Insights** (`stats_tab_screen.dart`), **More** (`more_tab_screen.dart`), **Search** (`transaction_search_screen.dart`), and transaction row/header/keypad widgets (`transaction_item_tile.dart`, `date_group_header.dart`, `amount_calculator_keypad.dart`).
- Added Undo + confirm dialog for budget swipe-to-delete in `budgets_screen.dart`.
- Removed remaining `BackdropFilter`, `LinearGradient`, and `blurRadius` across `lib/` and normalized all `FontWeight.w700/w800/w900` references to `FontWeight.w600`.
- Added plain-language empty, loading, and error states.
- Verified zero RenderFlex overflow at **360×800** and **1.3× font scale** in both light and dark modes (`test/stage3_screens_overflow_test.dart` caught and led us to fix an overflow in `TransactionItemTile` for large amounts, and we added matching scaling to `DateGroupHeader`).

### Stage 4 — Website & Docs (`website/` + `README.md`)
- Updated `website/package.json` from Next.js `16.3.8` to `16.5.3` and verified `npm install && npm run build` produces a complete static export (`8/8` pages in `website/out/`).
- Rewrote [privacy/page.tsx](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/website/app/privacy/page.tsx) and [PrivacyModal.tsx](file:///c:/Users/Admin/Downloads/Wallet%20Manager/wallet-manager-km-main/website/components/PrivacyModal.tsx) to truthfully cover local SQLite/receipts (no app-level DB encryption password), optional Firebase Auth (email, display name), optional Google Drive `.wmbak`/`.sqlite` backup, Android system backup default (`android:allowBackup` not disabled), `FLAG_SECURE`, and full deletion instructions.
- Removed overstated / outdated claims across `FeatureGrid.tsx`, `SecuritySection.tsx`, `GoogleDriveSyncSection.tsx`, `FaqSection.tsx`, `Hero.tsx`, `InteractiveShowcase.tsx`, `Footer.tsx`, `layout.tsx`, `terms/page.tsx`, `useGitHubRelease.ts`, `help_faq_screen.dart`, and `README.md`.

---

## Verification Results (actually executed)
- `flutter analyze`: **No issues found!** (0 errors, 0 warnings, 0 infos)
- `flutter test`: **48/48 passed!**
  - Baseline: 33 tests
  - Added Stage 1 tests (`test/stage1_bug_fixes_test.dart`, updated `test/csv_service_test.dart`): +9 tests
  - Added Stage 2 tests (`test/quiet_ledger_theme_test.dart`): +4 tests
  - Added Stage 3 tests (`test/stage3_screens_overflow_test.dart`): +2 widget tests at 360px & 1.3x font scale
- `website/` build (`npm.cmd install && npm.cmd run build`): **Succeeded** (`Next.js 16.5.3`, 8/8 static pages prerendered into `website/out/`)
- `assets/fonts/Inter-{Regular,Medium,SemiBold}.ttf`: **Verified `U+20B9` (`₹`, gid `1315`)** present in all 3 weights
- `git` branch: **`v2-quiet-ledger`** (local commits only; nothing pushed)

---

## Unfinished / Environment Limitations
- **Debug APK build not run:** `flutter doctor -v` reported `Unable to locate Android SDK` (`C:\Android` is empty and no Android Studio SDK is installed on this machine). Run `flutter build apk --debug` on a machine with Android SDK or use `.github/workflows/build-apk.yml`.
- **Website `npm audit`:** Reports 1 moderate severity advisory in a transitive dependency (`npm install` output). Left unforced to avoid breaking Next/Tailwind peer deps; review with `npm audit` when convenient.
- **Website visual theme:** Website components keep the existing landing layout structure while updating copy, privacy policy, and Next.js version. It can be restyled to Quiet Ledger colors in a separate visual pass if desired.
- **Android `sqflite` runtime tests:** Live SQLite migration/backup-swap tests against a real Android SQLite engine were not run in pure Dart unit tests (pure-Dart validation, manifest, zip-slip, schema version, and archive round-trips are unit tested). Test real device backup/restore below.

---

## Manual Test Checklist for You
1. **Fresh install / upgrade**: Install the APK over your existing Wallet Manager install and confirm all existing accounts, transactions, budgets, goals, udhaar, recurring rules, and receipts remain intact.
2. **Rupee sign & typography**: Check `₹` renders crisply in Inter across Home balance, Add Transaction (40px), Activity rows, Insights, PDF export (`Rs.`), and Dark/Light themes.
3. **360px / 1.3x font scale**: Set Android Display Size to Small/Default and Font Size to Large (~1.3x). Inspect Home, Activity, Insights, Add Transaction, More, Accounts, Budgets, Recurring, Goals, and Udhaar for clipping/overflow.
4. **Fast Add (<5s)**: Tap center `+` → enter amount on keypad → tap category chip → tap account chip → tap Save. Confirm Home updates immediately.
5. **Recurring auto-log & anchor day**:
   - Create a monthly auto-log rule starting on `31 Jan` (or today minus 1 day). Close app and reopen, then background and resume repeatedly. Confirm it logs **exactly once** with no duplicates.
   - Verify the next due date preserves the original start day (`31 Jan → 28 Feb → 31 Mar`).
   - Tap `Log now` rapidly twice and confirm the button disables during save and logs only once.
6. **Button double-tap guards**: Test rapid taps on Udhaar "Mark settled", Savings Goal "Add", Transaction "Save" / "Delete", and editor sheets.
7. **CSV import ID handling**: Export CSV, duplicate a row with a **new unique Transaction ID**, and re-import. Confirm the row with the new ID imports while the row with the existing ID is skipped.
8. **Backup & restore**:
   - Attach a receipt photo to an expense. Export local backup (`.wmbak`). Delete the expense (or reinstall). Restore the `.wmbak` file and confirm both the transaction AND receipt photo return.
   - Restore an older `.sqlite` backup and confirm it works.
   - Try restoring a random file (e.g. `.txt`/`.jpg`) and confirm it is rejected cleanly without corrupting current data.
9. **Account deletion**:
   - Sign in with a test account and connect Google Drive backup. Open `More → Delete account permanently`.
   - Confirm the "Also delete Google Drive backup" checkbox appears, type `DELETE`, and delete.
   - Verify scheduled daily/recurring notifications no longer fire, local data/receipts are wiped, and Drive backup is removed (or test in airplane mode to confirm the failure dialog shows Retry / Continue anyway / Cancel).
10. **Passcode lockout & `FLAG_SECURE`**:
    - Enable passcode lock. Enter 5 wrong PINs → confirm a 30s delay starts. Force-close and reopen the app → confirm the countdown persists! Enter a 6th wrong PIN → confirm 60s delay. Unlock with correct PIN or biometrics → confirm counter resets.
    - Open Android Recent Apps switcher → confirm the Wallet Manager preview is blank/hidden (`FLAG_SECURE`) and screenshots are blocked.
11. **OAuth / Drive / Updater**: Test real Google Sign-In, Drive upload/restore, and GitHub Releases update check on a signed build with your SHA-1 configured.
