import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/currency_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/services/csv_service.dart';
import '../../../core/services/pdf_export_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../accounts/providers/account_provider.dart';
import '../../accounts/screens/accounts_tab_screen.dart';
import '../../auth/providers/firebase_auth_provider.dart';
import '../../auth/screens/sign_in_screen.dart';
import '../../budgets/screens/budgets_screen.dart';
import '../../goals/screens/savings_goals_screen.dart';
import '../../recurring/screens/recurring_screen.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../udhaar/screens/udhaar_screen.dart';
import 'about_screen.dart';
import 'backup_sync_screen.dart';
import 'calc_box_screen.dart';
import 'configuration_screen.dart';
import 'security_settings_screen.dart';

class MoreTabScreen extends ConsumerStatefulWidget {
  final VoidCallback? onOpenAccountsTab;

  const MoreTabScreen({super.key, this.onOpenAccountsTab});

  @override
  ConsumerState<MoreTabScreen> createState() => _MoreTabScreenState();
}

class _MoreTabScreenState extends ConsumerState<MoreTabScreen> {
  String _versionLabel = AppConstants.currentVersion;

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
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to export PDF: $e')),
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to export CSV: $e')),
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
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(msg)),
                        );
                      }
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to import CSV: $e')),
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
          children: [
            Text(
              'More',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 14),

            // Firebase Account Card
            GlassCard(
              padding: const EdgeInsets.all(14),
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

            // Tools & Tracking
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

            // Preferences & Data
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
                    subtitle: 'Categories & daily evening reminder',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ConfigurationScreen()),
                    ),
                  ),
                  Divider(color: p.divider, indent: 62, endIndent: 12),
                  _SettingsRow(
                    icon: Icons.calculate_outlined,
                    color: p.income,
                    title: 'CalcBox',
                    subtitle: 'Quick utility calculator',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CalcBoxScreen()),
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
          ],
        ),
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
        style: TextStyle(
          color: p.textPrimary,
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: p.textSecondary, fontSize: 12),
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
