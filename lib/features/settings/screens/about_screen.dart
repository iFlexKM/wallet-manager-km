import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../updater/services/github_update_service.dart';
import '../../updater/widgets/force_update_dialog.dart';

class AboutScreen extends ConsumerStatefulWidget {
  const AboutScreen({super.key});

  @override
  ConsumerState<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends ConsumerState<AboutScreen> {
  bool _isChecking = false;
  String? _statusMessage;
  String? _installedVersion;
  String? _installedBuildNumber;

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _installedVersion = info.version;
          _installedBuildNumber = info.buildNumber;
        });
      }
    } catch (_) {}
  }

  String get _displayVersion => _installedVersion ?? AppConstants.currentVersion;
  String get _displayBuild => _installedBuildNumber ?? '${AppConstants.currentVersionCode}';

  Future<void> _checkForUpdates() async {
    setState(() {
      _isChecking = true;
      _statusMessage = null;
    });
    try {
      final release = await GithubUpdateService.instance.fetchLatestRelease();
      if (release != null) {
        final needsUpdate = await GithubUpdateService.instance.isUpdateAvailable(release);
        if (needsUpdate && release.apkDownloadUrl != null && mounted) {
          ForceUpdateDialog.show(context, release);
          return;
        }
      }
      if (mounted) {
        setState(() => _statusMessage = 'You are on the latest version (v$_displayVersion)!');
      }
    } catch (_) {
      if (mounted) {
        setState(() =>
            _statusMessage = 'Could not check for updates. Please verify your connection.');
      }
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(title: const Text('About & Updates')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: AmbientMeshGlow(
              child: Container(
                width: 92,
                height: 92,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  color: p.card,
                  border: Border.all(
                    color: p.accent.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/icons/app_icon.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.account_balance_wallet_rounded,
                      color: p.accent,
                      size: 42,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'Wallet Manager',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 23,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Version $_displayVersion (Build $_displayBuild)',
              style: TextStyle(color: p.textSecondary, fontSize: 13),
            ),
          ),
          const SizedBox(height: 26),
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.system_update_rounded, color: p.accent, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'GitHub Releases OTA Updates',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Checks ${AppConstants.githubOwner}/${AppConstants.githubRepo} directly for signed APK releases.',
                  style: TextStyle(color: p.textSecondary, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 14),
                if (_statusMessage != null)
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: p.incomeSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.income.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      _statusMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: p.income,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: _isChecking ? null : _checkForUpdates,
                  child: _isChecking
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(p.onAccent),
                          ),
                        )
                      : const Text(
                          'Check for Updates Now',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Developer & Architecture',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                const _InfoLine(label: 'Developer', value: 'Kamlesh Mali (@iFlexKM)'),
                const _InfoLine(label: 'Storage', value: 'Offline-First SQLite (Double-Entry)'),
                const _InfoLine(label: 'State Engine', value: 'Flutter Riverpod'),
                const _InfoLine(label: 'Cloud Sync', value: 'Google Drive AppData'),
                const _InfoLine(label: 'License', value: 'MIT Open Source'),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: p.border),
                          foregroundColor: p.accent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        onPressed: () =>
                            _openUrl('https://github.com/iFlexKM/wallet-manager-km'),
                        icon: const Icon(Icons.code_rounded, size: 16),
                        label: const Text('GitHub', style: TextStyle(fontSize: 12.5)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: p.border),
                          foregroundColor: p.textPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        onPressed: () => _openUrl('https://walletmanager.pages.dev'),
                        icon: const Icon(Icons.public_rounded, size: 16),
                        label: const Text('Website', style: TextStyle(fontSize: 12.5)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: TextStyle(color: p.textMuted, fontSize: 12.5)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
