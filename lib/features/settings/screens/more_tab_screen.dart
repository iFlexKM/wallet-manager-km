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
import '../../../core/services/notification_service.dart';
import '../../../core/services/pdf_export_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/quiet_ledger_widgets.dart';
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
    final hasDriveSession = GoogleDriveBackupService.instance.currentUser != null;

    final choice = await _showDeleteConfirmDialog(
      hasFirebaseUser,
      hasDriveSession: hasDriveSession,
    );
    if (choice == null || !choice.confirmed || !mounted) return;

    setState(() => _isDeleting = true);
    String? driveFailureMessage;
    try {
      if (choice.deleteDriveBackup) {
        var keepTrying = true;
        while (keepTrying) {
          final driveRes =
              await GoogleDriveBackupService.instance.deleteBackupFromDrive();
          if (driveRes.success) {
            keepTrying = false;
          } else {
            driveFailureMessage = driveRes.errorMessage ??
                'Could not delete the backup stored in your Google Drive.';
            if (!mounted) return;
            setState(() => _isDeleting = false);
            final action = await _showDriveDeleteFailedDialog(driveFailureMessage);
            if (action == _DriveDeleteFailAction.retry && mounted) {
              setState(() => _isDeleting = true);
              driveFailureMessage = null;
              continue;
            } else if (action == _DriveDeleteFailAction.continueAnyway &&
                mounted) {
              setState(() => _isDeleting = true);
              keepTrying = false;
            } else {
              return;
            }
          }
        }
      }

      if (hasFirebaseUser) {
        var result =
            await ref.read(authControllerProvider.notifier).deleteFirebaseAccount();
        if (!result.success && result.errorCode == 'requires-recent-login') {
          if (!mounted) return;
          final reauthed = await _promptReauthentication();
          if (!reauthed || !mounted) return;
          result = await ref
              .read(authControllerProvider.notifier)
              .deleteFirebaseAccount();
        }
        if (!result.success) {
          if (mounted) {
            ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(
                SnackBar(
                  duration: const Duration(seconds: 4),
                  content: Text(
                    result.errorMessage ?? 'Could not delete Firebase account.',
                  ),
                ),
              );
          }
          return;
        }
      }

      await _wipeAllLocalState();

      if (!mounted) return;
      HapticFeedback.mediumImpact();
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.maybeOf(context);
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const SignInScreen()),
        (route) => false,
      );
      if (driveFailureMessage != null) {
        messenger
          ?..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 6),
              content: Text(
                'Account and local data deleted, but Google Drive backup could not be removed: $driveFailureMessage',
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<_DriveDeleteFailAction?> _showDriveDeleteFailedDialog(
    String errorMessage,
  ) {
    return showDialog<_DriveDeleteFailAction>(
      context: context,
      builder: (ctx) {
        final p = ctx.palette;
        return AlertDialog(
          title: const Text('Drive backup not deleted'),
          content: Text(
            'Could not remove your backup from Google Drive:\n\n$errorMessage\n\nYou can retry, cancel deletion, or continue deleting your account and local data anyway.',
            style: AppTypography.caption(p.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, _DriveDeleteFailAction.cancel),
              child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, _DriveDeleteFailAction.retry),
              child: const Text('Retry'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.expense,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  Navigator.pop(ctx, _DriveDeleteFailAction.continueAnyway),
              child: const Text('Continue anyway'),
            ),
          ],
        );
      },
    );
  }

  Future<_DeleteConfirmChoice?> _showDeleteConfirmDialog(
    bool hasFirebaseUser, {
    required bool hasDriveSession,
  }) async {
    final confirmCtrl = TextEditingController();
    bool deleteDriveBackup = hasDriveSession;

    final result = await showDialog<_DeleteConfirmChoice>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final p = ctx.palette;
          final canDelete = confirmCtrl.text.trim().toUpperCase() == 'DELETE';
          return AlertDialog(
            title: const Text('Delete account permanently?'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasFirebaseUser
                        ? 'This cannot be undone. It deletes:'
                        : 'You are offline. This cannot be undone. It deletes:',
                    style: AppTypography.caption(p.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (hasFirebaseUser)
                    const _BulletLine(text: 'Your Firebase sign-in account'),
                  const _BulletLine(
                    text: 'Local transactions, accounts, budgets, goals and udhaar',
                  ),
                  const _BulletLine(text: 'Attached receipt photos'),
                  const _BulletLine(
                    text: 'Scheduled reminders, passcode lock and settings',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: deleteDriveBackup,
                    onChanged: (v) =>
                        setDialogState(() => deleteDriveBackup = v ?? false),
                    title: Text(
                      'Also delete Google Drive backup',
                      style: AppTypography.caption(
                        p.textPrimary,
                        weight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      hasDriveSession
                          ? 'Removes backups from your Google Drive appDataFolder.'
                          : 'Signs in to Google to find and remove any saved backup.',
                      style: AppTypography.caption(p.textSecondary),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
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
                onPressed: () => Navigator.pop(ctx),
                child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.expense,
                  foregroundColor: Colors.white,
                ),
                onPressed: canDelete
                    ? () => Navigator.pop(
                          ctx,
                          _DeleteConfirmChoice(
                            confirmed: true,
                            deleteDriveBackup: deleteDriveBackup,
                          ),
                        )
                    : null,
                child: const Text('Delete permanently'),
              ),
            ],
          );
        },
      ),
    );
    confirmCtrl.dispose();
    return result;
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
            title: const Text('Confirm your password'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Re-enter your password to delete your account.',
                  style: AppTypography.caption(p.textSecondary),
                ),
                const SizedBox(height: AppSpacing.md),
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
                child: const Text('Verify and delete'),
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
    await NotificationService.instance.cancelAllNotifications();
    await GoogleDriveBackupService.instance.signOut();
    await FirebaseAuthService.instance.signOut();
    await AuthService.instance.clearAll();
    await AppDatabase.instance.deleteAllLocalData();

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    CurrencyFormatter.defaultSymbol = '₹';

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
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              leading: Icon(Icons.picture_as_pdf_outlined, color: p.accent),
              title: const Text('Export monthly PDF summary'),
              subtitle: const Text('Income, expense, categories and transactions'),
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
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Could not export PDF: $e')),
                    );
                  }
                }
              },
            ),
            Divider(color: p.divider, indent: 56),
            ListTile(
              leading: Icon(Icons.file_download_outlined, color: p.income),
              title: const Text('Export CSV ledger'),
              subtitle: const Text('Opens in Excel or Google Sheets'),
              onTap: () async {
                Navigator.pop(sheetCtx);
                try {
                  await CsvService.instance.shareCsvExport();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Could not export CSV: $e')),
                    );
                  }
                }
              },
            ),
            Divider(color: p.divider, indent: 56),
            ListTile(
              leading: Icon(Icons.file_upload_outlined, color: p.textSecondary),
              title: const Text('Import CSV ledger'),
              subtitle: const Text('Preserves transaction IDs and accounts'),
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
                    final importResult = await CsvService.instance
                        .importTransactionsFromCsv(csvText);
                    ref.read(transactionsProvider.notifier).loadTransactions();
                    ref.read(accountsProvider.notifier).loadAccounts();
                    if (context.mounted) {
                      final msg = importResult.skipped > 0
                          ? 'Imported ${importResult.imported}, skipped ${importResult.skipped} duplicate(s).'
                          : 'Imported ${importResult.imported} transaction(s).';
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(msg)),
                      );
                    }
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Could not import CSV: $e')),
                    );
                  }
                }
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  void _showCurrencyPicker(BuildContext context, String current) {
    final p = context.palette;
    const options = ['₹', '\$', '€', '£', '¥', 'AED '];
    showModalBottomSheet(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.side),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Currency symbol', style: AppTypography.title(p.textPrimary)),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: options.map((sym) {
                  final selected = sym == current;
                  return ChoiceChip(
                    label: Text(
                      sym.trim(),
                      style: AppTypography.body(
                        selected ? p.onAccent : p.textPrimary,
                        weight: FontWeight.w500,
                      ),
                    ),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: p.accent,
                    backgroundColor: p.surfaceSubtle,
                    side: BorderSide(color: selected ? p.accent : p.border),
                    onSelected: (_) async {
                      await ref
                          .read(currencySymbolProvider.notifier)
                          .setSymbol(sym);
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
                AppSpacing.side,
                AppSpacing.sm,
                AppSpacing.side,
                AppSpacing.xl,
              ),
              children: [
                Text('More', style: AppTypography.title(p.textPrimary)),
                const SizedBox(height: AppSpacing.md),

                // Account card
                LedgerCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: p.surfaceSubtle,
                        child: Icon(
                          authUser != null
                              ? Icons.person_outline_rounded
                              : Icons.person_off_outlined,
                          size: 20,
                          color: p.textSecondary,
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
                                      : (authUser.email ?? 'Signed in'))
                                  : 'Offline mode',
                              style: AppTypography.body(
                                p.textPrimary,
                                weight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              authUser?.email ?? 'Data stored on this device',
                              style: AppTypography.caption(p.textSecondary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          if (authUser != null) {
                            await ref
                                .read(authControllerProvider.notifier)
                                .signOut();
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const SignInScreen(returnToCaller: true),
                              ),
                            );
                          }
                        },
                        child: Text(
                          authUser != null ? 'Sign out' : 'Sign in',
                          style: TextStyle(
                            color: authUser != null ? p.expense : p.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Appearance
                const LedgerSectionHeader(title: 'Appearance'),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: p.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    children: AppThemePreference.values.map((pref) {
                      final selected = themePref == pref;
                      return Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(9),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            ref
                                .read(themeModeProvider.notifier)
                                .setPreference(pref);
                          },
                          child: AnimatedContainer(
                            duration: AppSpacing.motionDuration,
                            constraints: const BoxConstraints(minHeight: 40),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected ? p.card : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                              border:
                                  selected ? Border.all(color: p.border) : null,
                            ),
                            child: Text(
                              pref.label,
                              style: AppTypography.caption(
                                selected ? p.textPrimary : p.textSecondary,
                                weight:
                                    selected ? FontWeight.w600 : FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Plan & track
                const LedgerSectionHeader(title: 'Plan and track'),
                LedgerCard(
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: Icons.event_repeat_outlined,
                        title: 'Recurring and EMIs',
                        subtitle: 'Bills, subscriptions and reminders',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RecurringScreen(),
                          ),
                        ),
                      ),
                      Divider(color: p.divider, indent: 56),
                      _SettingsRow(
                        icon: Icons.savings_outlined,
                        title: 'Savings goals',
                        subtitle: 'Targets and contributions',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SavingsGoalsScreen(),
                          ),
                        ),
                      ),
                      Divider(color: p.divider, indent: 56),
                      _SettingsRow(
                        icon: Icons.handshake_outlined,
                        title: 'Udhaar tracker',
                        subtitle: 'Money lent and borrowed',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const UdhaarScreen(),
                          ),
                        ),
                      ),
                      Divider(color: p.divider, indent: 56),
                      _SettingsRow(
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Accounts',
                        subtitle: 'Cash, banks, cards and investments',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AccountsTabScreen(),
                          ),
                        ),
                      ),
                      Divider(color: p.divider, indent: 56),
                      _SettingsRow(
                        icon: Icons.track_changes_outlined,
                        title: 'Monthly budgets',
                        subtitle: 'Category spending limits',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const BudgetsScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Settings & data
                const LedgerSectionHeader(title: 'Settings and data'),
                LedgerCard(
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: Icons.currency_exchange_outlined,
                        title: 'Currency symbol',
                        subtitle: 'Current: ${symbol.trim()}',
                        onTap: () => _showCurrencyPicker(context, symbol),
                      ),
                      Divider(color: p.divider, indent: 56),
                      _SettingsRow(
                        icon: Icons.tune_rounded,
                        title: 'Configuration',
                        subtitle: 'Currency, theme and daily reminder',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ConfigurationScreen(),
                          ),
                        ),
                      ),
                      Divider(color: p.divider, indent: 56),
                      _SettingsRow(
                        icon: Icons.lock_outline_rounded,
                        title: 'Passcode and lock',
                        subtitle: 'PIN and biometric unlock',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SecuritySettingsScreen(),
                          ),
                        ),
                      ),
                      Divider(color: p.divider, indent: 56),
                      _SettingsRow(
                        icon: Icons.cloud_upload_outlined,
                        title: 'Backup and sync',
                        subtitle: 'Google Drive and local backup',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const BackupSyncScreen(),
                          ),
                        ),
                      ),
                      Divider(color: p.divider, indent: 56),
                      _SettingsRow(
                        icon: Icons.summarize_outlined,
                        title: 'Reports and CSV',
                        subtitle: 'PDF summary and CSV export/import',
                        onTap: () => _handleCsvExportImport(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Support & about
                const LedgerSectionHeader(title: 'Support and about'),
                LedgerCard(
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: Icons.help_outline_rounded,
                        title: 'Help and FAQ',
                        subtitle: 'Storage, backups, reminders and PDF',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HelpFaqScreen(),
                          ),
                        ),
                      ),
                      Divider(color: p.divider, indent: 56),
                      _SettingsRow(
                        icon: Icons.mail_outline_rounded,
                        title: 'Contact us',
                        subtitle: 'Support email and bug reports',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ContactUsScreen(),
                          ),
                        ),
                      ),
                      Divider(color: p.divider, indent: 56),
                      _SettingsRow(
                        icon: Icons.info_outline_rounded,
                        title: 'About',
                        subtitle: 'Version $_versionLabel',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AboutScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Account deletion
                LedgerCard(
                  child: ListTile(
                    leading: Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: p.expense,
                    ),
                    title: Text(
                      'Delete account permanently',
                      style: AppTypography.body(
                        p.expense,
                        weight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      authUser != null
                          ? 'Delete sign-in account, local data and Drive backup'
                          : 'Delete all local data and receipts',
                      style: AppTypography.caption(p.textSecondary),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: p.expense,
                      size: 18,
                    ),
                    onTap: _isDeleting ? null : _startDeleteAccountFlow,
                  ),
                ),
              ],
            ),
            if (_isDeleting)
              ColoredBox(
                color: p.bg.withValues(alpha: 0.7),
                child: const LedgerLoadingState(message: 'Deleting account…'),
              ),
          ],
        ),
      ),
    );
  }
}

enum _DriveDeleteFailAction { retry, continueAnyway, cancel }

class _DeleteConfirmChoice {
  final bool confirmed;
  final bool deleteDriveBackup;

  const _DeleteConfirmChoice({
    required this.confirmed,
    required this.deleteDriveBackup,
  });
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
          Text('· ', style: AppTypography.caption(p.expense, weight: FontWeight.w600)),
          Expanded(
            child: Text(text, style: AppTypography.caption(p.textPrimary)),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListTile(
      leading: Icon(icon, size: 20, color: p.textSecondary),
      title: Text(
        title,
        style: AppTypography.body(p.textPrimary, weight: FontWeight.w500),
      ),
      subtitle: Text(
        subtitle,
        style: AppTypography.caption(p.textSecondary),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: p.textSecondary,
        size: 18,
      ),
      onTap: onTap,
    );
  }
}
