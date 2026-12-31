import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/currency_provider.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/services/csv_service.dart';
import '../../../core/services/google_drive_service.dart';
import '../../../core/services/pdf_export_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/utils/date_formatters.dart';
import '../../accounts/providers/account_provider.dart';
import '../../budgets/providers/budget_provider.dart';
import '../../goals/providers/savings_goal_provider.dart';
import '../../recurring/providers/recurring_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../udhaar/providers/udhaar_provider.dart';

class BackupSyncScreen extends ConsumerStatefulWidget {
  const BackupSyncScreen({super.key});

  @override
  ConsumerState<BackupSyncScreen> createState() => _BackupSyncScreenState();
}

class _BackupSyncScreenState extends ConsumerState<BackupSyncScreen> {
  bool _isLoading = false;
  DateTime? _lastSyncTime;
  DateTime? _remoteBackupTime;
  String? _errorTitle;
  String? _errorDetail;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  void _clearError() {
    if (_errorTitle != null || _errorDetail != null) {
      setState(() {
        _errorTitle = null;
        _errorDetail = null;
      });
    }
  }

  void _showDriveError<T>(DriveOperationResult<T> result) {
    if (result.isCancelled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google Sign-In was cancelled.')),
        );
      }
      return;
    }

    final codePrefix = result.errorCode != null ? '[${result.errorCode}] ' : '';
    final message = result.errorMessage ?? 'Google Drive operation failed.';

    if (mounted) {
      setState(() {
        _errorTitle = '$codePrefix$message';
        _errorDetail = (result.errorDetail != null && result.errorDetail != message)
            ? result.errorDetail
            : null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  Future<void> _reloadAllProviders() async {
    await ref.read(accountsProvider.notifier).loadAccounts();
    await ref.read(transactionsProvider.notifier).loadTransactions();
    await ref.read(budgetsProvider.notifier).loadBudgets();
    await ref.read(recurringProvider.notifier).load();
    await ref.read(savingsGoalsProvider.notifier).load();
    await ref.read(udhaarProvider.notifier).load();
  }

  Future<void> _loadStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIso = prefs.getString(AppConstants.prefLastSyncTime);
    final parsed = savedIso != null ? DateTime.tryParse(savedIso) : null;

    if (mounted) {
      setState(() {
        _lastSyncTime = parsed;
        if (_errorTitle == null && GoogleDriveBackupService.instance.lastError != null) {
          _errorTitle = GoogleDriveBackupService.instance.lastError;
        }
      });
    }

    if (GoogleDriveBackupService.instance.currentUser != null) {
      final remote = await GoogleDriveBackupService.instance.getLastBackupTimestamp();
      if (mounted) setState(() => _remoteBackupTime = remote);
    }
  }

  String _formatTimestamp(DateTime? dt) {
    if (dt == null) return 'Never backed up yet';
    return '${DateFormatters.formatDateWithDay(dt.toLocal())} • ${DateFormatters.formatTime(dt.toLocal())}';
  }

  Future<void> _connectGoogleAccount() async {
    _clearError();
    setState(() => _isLoading = true);
    try {
      final result = await GoogleDriveBackupService.instance.signInWithResult();
      if (!mounted) return;
      if (result.success && result.data != null) {
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Connected as ${result.data!.email}')),
        );
        await _loadStatus();
      } else {
        _showDriveError(result);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _exportLocalBackup() async {
    setState(() => _isLoading = true);
    try {
      final archiveFile = await BackupService.instance.createBackupArchiveFile();
      await Share.shareXFiles(
        [XFile(archiveFile.path)],
        subject: 'Wallet Manager Full Backup',
        text:
            'Wallet Manager backup archive (database + receipt photos) generated on ${DateTime.now().toLocal()}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _exportMonthlyPdf() async {
    final now = DateTime.now();
    final recentMonths = List.generate(
      12,
      (i) => DateTime(now.year, now.month - i, 1),
    );
    DateTime? selected = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final p = ctx.palette;
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: p.border),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                  'Select Month for PDF Report',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: recentMonths.length,
                    separatorBuilder: (_, __) => Divider(color: p.divider, height: 1),
                    itemBuilder: (_, idx) {
                      final dt = recentMonths[idx];
                      final label = DateFormat('MMMM yyyy').format(dt);
                      return ListTile(
                        leading: Icon(Icons.picture_as_pdf_rounded, color: p.accent),
                        title: Text(
                          idx == 0 ? '$label (Current)' : label,
                          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600),
                        ),
                        trailing: Icon(Icons.chevron_right_rounded, color: p.textMuted),
                        onTap: () => Navigator.pop(ctx, dt),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected == null || !mounted) return;
    setState(() => _isLoading = true);
    try {
      final symbol = ref.read(currencySymbolProvider);
      await PdfExportService.instance.exportAndShareMonthlyPdf(
        year: selected.year,
        month: selected.month,
        currencySymbol: symbol,
      );
      if (mounted) {
        HapticFeedback.mediumImpact();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to export PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _exportCsv() async {
    setState(() => _isLoading = true);
    try {
      await CsvService.instance.shareCsvExport();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to export CSV: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _importLocalBackup() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.single.path == null) return;
    if (!mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final p = ctx.palette;
        return AlertDialog(
          title: const Text('Restore from Local Backup?'),
          content: Text(
            'Importing this backup (.wmbak or legacy .sqlite) will replace current records after validating the file and schema version. Continue?',
            style: TextStyle(color: p.textSecondary, fontSize: 13),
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
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Restore', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      final pickedFile = File(result.files.single.path!);
      final restoreRes = await BackupService.instance.restoreBackupFileSafely(pickedFile);
      await _reloadAllProviders();

      if (mounted) {
        HapticFeedback.mediumImpact();
        final msg = restoreRes.isArchive && restoreRes.receiptsRestored > 0
            ? 'Backup restored with ${restoreRes.receiptsRestored} receipt photo(s).'
            : 'Backup restored successfully.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to restore backup: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _syncToGoogleDrive() async {
    _clearError();
    setState(() => _isLoading = true);
    try {
      final result = await GoogleDriveBackupService.instance.uploadBackupToDrive();
      if (!mounted) return;
      if (result.success) {
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google Drive backup completed!')),
        );
        await _loadStatus();
      } else {
        _showDriveError(result);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _restoreFromGoogleDrive() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final p = ctx.palette;
        return AlertDialog(
          title: const Text('Restore from Google Drive?'),
          content: Text(
            'Restoring from Google Drive will replace your local ledger with the cloud backup. Continue?',
            style: TextStyle(color: p.textSecondary, fontSize: 13),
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
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Restore', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    _clearError();
    setState(() => _isLoading = true);
    try {
      final result = await GoogleDriveBackupService.instance.restoreBackupFromDrive();
      if (result.success) {
        await _reloadAllProviders();
      }
      if (!mounted) return;
      if (result.success) {
        HapticFeedback.mediumImpact();
        final restored = result.data;
        final msg = restored != null && restored.isArchive && restored.receiptsRestored > 0
            ? 'Google Drive backup restored with ${restored.receiptsRestored} receipt photo(s).'
            : 'Google Drive backup restored successfully.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      } else {
        _showDriveError(result);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSignOut() async {
    await GoogleDriveBackupService.instance.signOut();
    if (mounted) {
      setState(() {
        _remoteBackupTime = null;
        _errorTitle = null;
        _errorDetail = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Disconnected from Google Drive.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final user = GoogleDriveBackupService.instance.currentUser;
    final effectiveLastBackup = _remoteBackupTime ?? _lastSyncTime;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(title: const Text('Backup & Sync')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_errorTitle != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.expenseSoft,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.expense.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.error_outline_rounded, color: p.expense, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorTitle!,
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: Icon(Icons.close_rounded, color: p.textMuted, size: 18),
                            onPressed: _clearError,
                          ),
                        ],
                      ),
                      if (_errorDetail != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: p.surfaceSubtle,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: SelectableText(
                            _errorDetail!,
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 10.5,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

              AmbientMeshGlow(
                child: GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: p.accentSoft,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(Icons.cloud_done_rounded, color: p.accent, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Google Drive AppData',
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user != null ? user.email : 'Not connected • Manual backup',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.surfaceSubtle,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              effectiveLastBackup != null
                                  ? Icons.check_circle_rounded
                                  : Icons.schedule_rounded,
                              size: 18,
                              color: effectiveLastBackup != null ? p.income : p.accent,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Last Backed Up',
                                    style: TextStyle(color: p.textMuted, fontSize: 11),
                                  ),
                                  Text(
                                    _formatTimestamp(effectiveLastBackup),
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (user == null) ...[
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: p.accent,
                              foregroundColor: p.onAccent,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            onPressed: _isLoading ? null : _connectGoogleAccount,
                            icon: const Icon(Icons.login_rounded, size: 18),
                            label: const Text(
                              'Connect Google Account',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    user != null ? p.accent : p.surfaceSubtle,
                                foregroundColor:
                                    user != null ? p.onAccent : p.textPrimary,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              onPressed: _isLoading ? null : _syncToGoogleDrive,
                              icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                              label: const Text(
                                'Backup Now',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: p.textPrimary,
                                side: BorderSide(color: p.border),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              onPressed: _isLoading ? null : _restoreFromGoogleDrive,
                              icon: const Icon(Icons.cloud_download_rounded, size: 18),
                              label: const Text(
                                'Restore',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (user != null) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _isLoading ? null : _handleSignOut,
                            icon: Icon(Icons.logout_rounded, size: 16, color: p.textMuted),
                            label: Text(
                              'Disconnect Account',
                              style: TextStyle(color: p.textMuted, fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'Reports & Exports',
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GlassCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _isLoading ? null : _exportMonthlyPdf,
                        icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                        label: const Text(
                          'Monthly PDF',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.textPrimary,
                          side: BorderSide(color: p.border),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _isLoading ? null : _exportCsv,
                        icon: const Icon(Icons.table_chart_outlined, size: 18),
                        label: const Text(
                          'Export CSV',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'On-Device SQLite Backup',
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GlassCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: p.incomeSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.save_alt_rounded, color: p.income, size: 20),
                      ),
                      title: Text(
                        'Export Local SQLite File',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Save or share a full copy of your database',
                        style: TextStyle(color: p.textSecondary, fontSize: 11.5),
                      ),
                      trailing: Icon(Icons.chevron_right_rounded, color: p.textMuted),
                      onTap: _isLoading ? null : _exportLocalBackup,
                    ),
                    Divider(color: p.divider, height: 1),
                    ListTile(
                      leading: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: p.transferSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.restore_rounded, color: p.transfer, size: 20),
                      ),
                      title: Text(
                        'Restore Local SQLite File',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Validated safely with automatic rollback',
                        style: TextStyle(color: p.textSecondary, fontSize: 11.5),
                      ),
                      trailing: Icon(Icons.chevron_right_rounded, color: p.textMuted),
                      onTap: _isLoading ? null : _importLocalBackup,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassCard(
                padding: const EdgeInsets.all(14),
                borderRadius: 16,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_outline_rounded, color: p.textMuted, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Backups are manual on-demand actions using Google's hidden appDataFolder over HTTPS. No background jobs run without your consent.",
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.4),
              child: Center(child: CircularProgressIndicator(color: p.accent)),
            ),
        ],
      ),
    );
  }
}
