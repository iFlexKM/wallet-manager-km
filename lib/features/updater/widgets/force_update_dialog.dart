import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../models/github_release_model.dart';
import '../providers/update_provider.dart';

class ForceUpdateDialog extends ConsumerStatefulWidget {
  final GithubReleaseModel release;

  const ForceUpdateDialog({super.key, required this.release});

  static Future<void> show(BuildContext context, GithubReleaseModel release) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      useRootNavigator: true,
      builder: (_) => ForceUpdateDialog(release: release),
    );
  }

  @override
  ConsumerState<ForceUpdateDialog> createState() => _ForceUpdateDialogState();
}

class _ForceUpdateDialogState extends ConsumerState<ForceUpdateDialog> {
  String? _installedVersion;

  @override
  void initState() {
    super.initState();
    _loadInstalledVersion();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(updateProvider.notifier).setRelease(widget.release);
    });
  }

  Future<void> _loadInstalledVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _installedVersion = info.version);
    } catch (_) {}
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 MB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _launchGitHubReleases(BuildContext context) async {
    const releasesUrl =
        'https://github.com/${AppConstants.githubOwner}/${AppConstants.githubRepo}/releases/latest';
    final uri = Uri.tryParse(releasesUrl);
    if (uri != null) {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open GitHub Releases page.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final updateState = ref.watch(updateProvider);
    final isDownloading = updateState.status == UpdateStatus.downloading;
    final isDownloaded = updateState.status == UpdateStatus.downloaded;
    final hasError =
        updateState.status == UpdateStatus.error && updateState.errorMessage != null;
    final percent = (updateState.downloadProgress * 100).clamp(0, 100).toStringAsFixed(0);

    return Dialog(
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: p.border),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.system_update_rounded, color: p.accent, size: 30),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Update Available',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.border),
                  ),
                  child: Text(
                    'v${_installedVersion ?? AppConstants.currentVersion}',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward_rounded, size: 14, color: p.textMuted),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.accent.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    widget.release.tagName,
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              constraints: const BoxConstraints(maxHeight: 130),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border),
              ),
              child: SingleChildScrollView(
                child: Text(
                  widget.release.body.isNotEmpty
                      ? widget.release.body
                      : 'Performance improvements and bug fixes.',
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (isDownloading) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Downloading... $percent%',
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (updateState.totalBytes > 0)
                    Text(
                      '${_formatBytes(updateState.bytesReceived)} / ${_formatBytes(updateState.totalBytes)}',
                      style: TextStyle(color: p.textSecondary, fontSize: 11),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: updateState.downloadProgress > 0
                      ? updateState.downloadProgress
                      : null,
                  minHeight: 8,
                  backgroundColor: p.surfaceSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (hasError)
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: p.expenseSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.expense.withValues(alpha: 0.3)),
                ),
                child: Text(
                  updateState.errorMessage!,
                  style: TextStyle(color: p.expense, fontSize: 11.5),
                ),
              ),
            if (isDownloading)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: p.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: () => ref.read(updateProvider.notifier).cancelDownload(),
                child: Text(
                  'Cancel Download',
                  style: TextStyle(color: p.textSecondary, fontWeight: FontWeight.w600),
                ),
              )
            else
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
                onPressed: () {
                  if (isDownloaded) {
                    ref.read(updateProvider.notifier).installExistingDownload();
                  } else {
                    ref.read(updateProvider.notifier).startDownloadAndInstall();
                  }
                },
                child: Text(
                  isDownloaded ? 'Install Now' : 'Download & Install',
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (hasError)
                  TextButton(
                    onPressed: () => _launchGitHubReleases(context),
                    child: Text(
                      'Open in Browser',
                      style: TextStyle(
                        color: p.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Later', style: TextStyle(color: p.textMuted, fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
