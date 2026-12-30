import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/currency_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/csv_service.dart';
import '../../../core/services/google_drive_service.dart';
import '../../../core/services/pdf_export_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../accounts/providers/account_provider.dart';
import '../../accounts/screens/accounts_tab_screen.dart';
import '../../auth/providers/firebase_auth_provider.dart';
import '../../auth/screens/sign_in_screen.dart';
import '../../auth/services/firebase_auth_service.dart';
import '../../budgets/providers/budget_provider.dart';
import '../../budgets/screens/budgets_screen.dart';
import '../../goals/providers/savings_goal_provider.dart';
import '../../goals/screens/savings_goals_screen.dart';
import '../../recurring/providers/recurring_provider.dart';
import '../../recurring/screens/recurring_screen.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../udhaar/providers/udhaar_provider.dart';
import '../../udhaar/screens/udhaar_screen.dart';
import 'about_screen.dart';
import 'backup_sync_screen.dart';
import 'configuration_screen.dart';
import 'contact_us_screen.dart';
import 'help_faq_screen.dart';
import 'security_settings_screen.dart';

class MoreTabScreen extends ConsumerStatefulWidget {
  final VoidCallback? onOpenAccountsTab;

  const MoreTabScreen({super.key, this.onOpenAccountsTab});

  @override
  ConsumerState<MoreTabScreen> createState() => _MoreTabScreenState();
}

class _MoreTabScreenState extends ConsumerState<MoreTabScreen> {
  String _versionLabel = AppConstants.currentVersion;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _versionLabel = info.version);
    } catch (_) {}
  }

  Future<void> _startDeleteAccountFlow() async {
    final user = FirebaseAuthService.instance.currentUser;
    final hasFirebaseUser = user != null;

    final confirmed = await _showDeleteConfirmDialog(hasFirebaseUser);
    if (!confirmed || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      if (hasFirebaseUser) {
        var result = await ref.read(authControllerProvider.notifier).deleteFirebaseAccount();
        if (!result.success && result.errorCode == 'requires-recent-login') {
          if (!mounted) return;
          final reauthed = await _promptReauthentication();
          if (!reauthed || !mounted) return;
          result = await ref.read(authControllerProvider.notifier).deleteFirebaseAccount();
        }
        if (!result.success) {
          if (mounted) {
            ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(
                SnackBar(
                  duration: const Duration(seconds: 3),
                  content: Text(result.errorMessage ?? 'Could not delete Firebase account.'),
                ),
              );
          }
          return;
        }
      }

      await _wipeAllLocalState();

      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const SignInScreen()),
        (route) => false,
      );
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<bool> _showDeleteConfirmDialog(bool hasFirebaseUser) async {
    final confirmCtrl = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final p = ctx.palette;
          final canDelete = confirmCtrl.text.trim().toUpperCase() == 'DELETE';
          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: p.expense, size: 22),
                const SizedBox(width: 8),
                const Expanded(child: Text('Delete Account Permanently?')),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasFirebaseUser
                        ? 'This action cannot be undone. It will permanently delete:'
                        : 'You are in offline mode. This action cannot be undone and will permanently wipe:',
                    style: TextStyle(color: p.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  if (hasFirebaseUser)
                    _BulletLine(text: 'Your Firebase authentication account'),
                  const _BulletLine(text: 'All local SQLite transactions, accounts, budgets, goals & Udhaar'),
                  const _BulletLine(text: 'All attached offline receipt photos'),
                  const _BulletLine(text: 'Passcode lock, preferences & Google Drive session'),
                  const SizedBox(height: 8),
                  Text(
                    'Note: Any backup previously uploaded to your personal Google Drive AppData remains in your Drive until you remove app data there.',
                    style: TextStyle(color: p.textMuted, fontSize: 11.5, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: confirmCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Type DELETE to confirm',
                      hintText: 'DELETE',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.expense,
                  foregroundColor: Colors.white,
                ),
                onPressed: canDelete ? () => Navigator.pop(ctx, true) : null,
                child: const Text(
                  'Delete Permanently',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        },
      ),
    );
    confirmCtrl.dispose();
    return result == true;
  }

  Future<bool> _promptReauthentication() async {
    final isGoogle = FirebaseAuthService.instance.isCurrentUserGoogleProvider;
    if (isGoogle) {
      final res = await FirebaseAuthService.instance.reauthenticateWithGoogle();
      if (!res.success && mounted && !res.isCancelled) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 3),
              content: Text(res.errorMessage ?? 'Google re-authentication failed.'),
            ),
          );
      }
      return res.success;
    }

    final passCtrl = TextEditingController();
    String? err;
    bool busy = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final p = ctx.palette;
          return AlertDialog(
            title: const Text('Confirm Your Password'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'For security, please re-enter your password to delete your account.',
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    errorText: err,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(ctx, false),
                child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.expense,
                  foregroundColor: Colors.white,
                ),
                onPressed: busy
                    ? null
                    : () async {
                        setDialogState(() {
                          busy = true;
                          err = null;
                        });
                        final res = await FirebaseAuthService.instance
                            .reauthenticateWithPassword(passCtrl.text);
                        if (res.success) {
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } else {
                          setDialogState(() {
                            busy = false;
                            err = res.errorMessage ?? 'Incorrect password.';
                          });
                        }
                      },
                child: const Text('Verify & Delete'),
              ),
            ],
          );
        },
      ),
    );
    passCtrl.dispose();
    return ok == true;
  }

  Future<void> _wipeAllLocalState() async {
    await GoogleDriveBackupService.instance.signOut();
    await FirebaseAuthService.instance.signOut();
    await AuthService.instance.clearAll();
    await AppDatabase.instance.deleteAllLocalData();

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    CurrencyFormatter.defaultSymbol = '₹';

    // Re-initialize fresh database and reload Riverpod providers cleanly
    await AppDatabase.instance.database;
    await ref.read(accountsProvider.notifier).loadAccounts();
    await ref.read(transactionsProvider.notifier).loadTransactions();
    await ref.read(budgetsProvider.notifier).loadBudgets();
    await ref.read(recurringProvider.notifier).load();
    await ref.read(savingsGoalsProvider.notifier).load();
    await ref.read(udhaarProvider.notifier).load();
  }

  void _handleCsvExportImport(BuildContext context) {
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: p.border),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: _LeadingIconPill(icon: Icons.picture_as_pdf_rounded, color: p.accent),
                title: Text(
                  'Export Monthly PDF Summary',
                  style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Income, expense, net cash flow, category table & transactions',
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                ),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  try {
                    final now = DateTime.now();
                    await PdfExportService.instance.exportAndShareMonthlyPdf(
                      year: now.year,
                      month: now.month,
                      currencySymbol: ref.read(currencySymbolProvider),
                    );
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            duration: const Duration(seconds: 2),
                            content: Text('Failed to export PDF: $e'),
                          ),
                        );
                    }
                  }
                },
              ),
              Divider(color: p.divider),
              ListTile(
                leading: _LeadingIconPill(icon: Icons.share_rounded, color: p.income),
                title: Text(
                  'Export & Share CSV Ledger',
                  style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Compatible with Excel and Google Sheets (preserves IDs & accounts)',
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                ),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  try {
                    await CsvService.instance.shareCsvExport();
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            duration: const Duration(seconds: 2),
                            content: Text('Failed to export CSV: $e'),
                          ),
                        );
                    }
                  }
                },
              ),
              Divider(color: p.divider),
              ListTile(
                leading: _LeadingIconPill(icon: Icons.file_upload_rounded, color: p.expense),
                title: Text(
                  'Import Transactions from CSV',
                  style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Maps accounts, categories & transfers with duplicate protection',
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                ),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  try {
                    final result = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: ['csv'],
                    );
                    if (result != null && result.files.single.path != null) {
                      final file = File(result.files.single.path!);
                      final csvText = await file.readAsString();
                      final importResult =
                          await CsvService.instance.importTransactionsFromCsv(csvText);
                      ref.read(transactionsProvider.notifier).loadTransactions();
                      ref.read(accountsProvider.notifier).loadAccounts();
                      if (context.mounted) {
                        final msg = importResult.skipped > 0
                            ? 'Imported ${importResult.imported} row(s), skipped ${importResult.skipped} duplicate(s).'
                            : 'Imported ${importResult.imported} transaction(s).';
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 2),
                              content: Text(msg),
                            ),
                          );
                      }
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            duration: const Duration(seconds: 2),
                            content: Text('Failed to import CSV: $e'),
                          ),
                        );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCurrencyPicker(BuildContext context, String current) {
    final p = context.palette;
    const options = ['₹', '\$', '€', '£', '¥', 'AED '];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: p.border),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Currency Symbol',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: options.map((sym) {
                  final selected = sym == current;
                  return ChoiceChip(
                    label: Text(
                      sym.trim(),
                      style: TextStyle(
                        color: selected ? p.onAccent : p.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    selected: selected,
                    selectedColor: p.accent,
                    backgroundColor: p.surfaceSubtle,
                    side: BorderSide(color: selected ? p.accent : p.border),
                    onSelected: (_) async {
                      await ref.read(currencySymbolProvider.notifier).setSymbol(sym);
                      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final symbol = ref.watch(currencySymbolProvider);
    final themePref = ref.watch(themeModeProvider);
    final authUser = ref.watch(firebaseUserProvider).valueOrNull;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              children: [
                Text(
                  'More',
                  style: AppTypography.title(p.textPrimary),
                ),
                const SizedBox(height: AppSpacing.md),

                // Firebase Account Card
                GlassCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: p.accentSoft,
                        child: Icon(
                          authUser != null ? Icons.person_rounded : Icons.person_outline_rounded,
                          color: p.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              authUser != null
                                  ? (authUser.displayName?.isNotEmpty == true
                                      ? authUser.displayName!
                                      : (authUser.email ?? 'Signed In'))
                                  : 'Offline Mode',
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              authUser?.email ?? 'All data stored locally on device',
                              style: TextStyle(color: p.textSecondary, fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          if (authUser != null) {
                            await ref.read(authControllerProvider.notifier).signOut();
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SignInScreen(returnToCaller: true),
                              ),
                            );
                          }
                        },
                        child: Text(
                          authUser != null ? 'Sign Out' : 'Sign In',
                          style: TextStyle(
                            color: authUser != null ? p.expense : p.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Appearance selector (System / Light / Dark)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                  child: Text(
                    'APPEARANCE',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                GlassCard(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    children: AppThemePreference.values.map((pref) {
                      final selected = themePref == pref;
                      final icon = switch (pref) {
                        AppThemePreference.system => Icons.brightness_auto_rounded,
                        AppThemePreference.light => Icons.light_mode_rounded,
                        AppThemePreference.dark => Icons.dark_mode_rounded,
                      };
                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            ref.read(themeModeProvider.notifier).setPreference(pref);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: selected ? p.accent : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  icon,
                                  size: 16,
                                  color: selected ? p.onAccent : p.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  pref.label,
                                  style: TextStyle(
                                    color: selected ? p.onAccent : p.textSecondary,
                                    fontSize: 12.5,
                                    fontWeight:
                                        selected ? FontWeight.w700 : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 16),

                // Plan & Track
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                  child: Text(
                    'PLAN & TRACK',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: Icons.event_repeat_rounded,
                        color: p.accent,
                        title: 'Recurring & EMIs',
                        subtitle: 'Bills, subscriptions & auto-log reminders',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const RecurringScreen()),
                        ),
                      ),
                      Divider(color: p.divider, indent: 62, endIndent: 12),
                      _SettingsRow(
                        icon: Icons.savings_rounded,
                        color: p.income,
                        title: 'Savings Goals',
                        subtitle: 'Track targets & contributions offline',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SavingsGoalsScreen()),
                        ),
                      ),
                      Divider(color: p.divider, indent: 62, endIndent: 12),
                      _SettingsRow(
                        icon: Icons.handshake_outlined,
                        color: p.transfer,
                        title: 'Udhaar Tracker',
                        subtitle: 'Lent & borrowed money with one-tap settle',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const UdhaarScreen()),
                        ),
                      ),
                      Divider(color: p.divider, indent: 62, endIndent: 12),
                      _SettingsRow(
                        icon: Icons.account_balance_wallet_outlined,
                        color: const Color(0xFF0EA5E9),
                        title: 'Accounts & Balance Sheet',
                        subtitle: 'Cash, banks, cards & net worth',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AccountsTabScreen()),
                        ),
                      ),
                      Divider(color: p.divider, indent: 62, endIndent: 12),
                      _SettingsRow(
                        icon: Icons.track_changes_rounded,
                        color: p.expense,
                        title: 'Monthly Budgets',
                        subtitle: 'Category spending limits & alerts',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const BudgetsScreen()),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Settings & Data
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                  child: Text(
                    'SETTINGS & DATA',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: Icons.currency_exchange_rounded,
                        color: p.accent,
                        title: 'Currency Symbol',
                        subtitle: 'Current: ${symbol.trim()}',
                        onTap: () => _showCurrencyPicker(context, symbol),
                      ),
                      Divider(color: p.divider, indent: 62, endIndent: 12),
                      _SettingsRow(
                        icon: Icons.tune_rounded,
                        color: const Color(0xFF64748B),
                        title: 'Configuration',
                        subtitle: 'Currency, theme & daily evening reminder',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ConfigurationScreen()),
                        ),
                      ),
                      Divider(color: p.divider, indent: 62, endIndent: 12),
                      _SettingsRow(
                        icon: Icons.lock_outline_rounded,
                        color: p.expense,
                        title: 'Passcode & Lock',
                        subtitle: 'PIN & biometric protection',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SecuritySettingsScreen()),
                        ),
                      ),
                      Divider(color: p.divider, indent: 62, endIndent: 12),
                      _SettingsRow(
                        icon: Icons.cloud_upload_outlined,
                        color: const Color(0xFF0EA5E9),
                        title: 'Backup & Sync',
                        subtitle: 'Google Drive AppData backup & restore',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const BackupSyncScreen()),
                        ),
                      ),
                      Divider(color: p.divider, indent: 62, endIndent: 12),
                      _SettingsRow(
                        icon: Icons.summarize_outlined,
                        color: p.income,
                        title: 'Reports & CSV',
                        subtitle: 'Export monthly PDF, or export/import CSV',
                        onTap: () => _handleCsvExportImport(context),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Support & About
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                  child: Text(
                    'SUPPORT & ABOUT',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: Icons.help_outline_rounded,
                        color: p.accent,
                        title: 'Help & FAQ',
                        subtitle: 'Offline storage, backups, reminders & PDF guide',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const HelpFaqScreen()),
                        ),
                      ),
                      Divider(color: p.divider, indent: 62, endIndent: 12),
                      _SettingsRow(
                        icon: Icons.mail_outline_rounded,
                        color: const Color(0xFF0EA5E9),
                        title: 'Contact Us',
                        subtitle: 'Email support, bug reports & links',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ContactUsScreen()),
                        ),
                      ),
                      Divider(color: p.divider, indent: 62, endIndent: 12),
                      _SettingsRow(
                        icon: Icons.info_outline_rounded,
                        color: p.textSecondary,
                        title: 'About App',
                        subtitle: 'Version $_versionLabel • Check for updates',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AboutScreen()),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Account & Data Deletion (Play Store Compliance)
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  borderColor: p.expense.withValues(alpha: 0.35),
                  child: ListTile(
                    leading: _LeadingIconPill(
                      icon: Icons.delete_forever_rounded,
                      color: p.expense,
                    ),
                    title: Text(
                      'Delete Account Permanently',
                      style: TextStyle(
                        color: p.expense,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      authUser != null
                          ? 'Erase Firebase account, local database & receipts'
                          : 'Permanently wipe all local app data & receipts',
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                    trailing: Icon(Icons.chevron_right_rounded, color: p.expense, size: 20),
                    onTap: _isDeleting ? null : _startDeleteAccountFlow,
                  ),
                ),
              ],
            ),
            if (_isDeleting)
              Container(
                color: Colors.black.withValues(alpha: 0.45),
                child: Center(child: CircularProgressIndicator(color: p.accent)),
              ),
          ],
        ),
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  final String text;
  const _BulletLine({required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ', style: TextStyle(color: p.expense, fontWeight: FontWeight.w800)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: p.textPrimary, fontSize: 12.5, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListTile(
      leading: _LeadingIconPill(icon: icon, color: color),
      title: Text(
        title,
        style: AppTypography.body(p.textPrimary, weight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: AppTypography.caption(
          p.textSecondary.withValues(alpha: 0.85),
          weight: FontWeight.w400,
        ),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: p.textMuted, size: 20),
      onTap: onTap,
    );
  }
}

class _LeadingIconPill extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _LeadingIconPill({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: color, size: 19),
    );
  }
}
