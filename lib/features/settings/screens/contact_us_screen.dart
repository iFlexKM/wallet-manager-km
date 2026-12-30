import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';

class ContactUsScreen extends StatefulWidget {
  const ContactUsScreen({super.key});

  @override
  State<ContactUsScreen> createState() => _ContactUsScreenState();
}

class _ContactUsScreenState extends State<ContactUsScreen> {
  String _version = AppConstants.currentVersion;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = info.version);
    } catch (_) {}
  }

  Future<void> _launchEmail() async {
    final subject = Uri.encodeComponent('Wallet Manager Support (v$_version)');
    final uri = Uri.parse('mailto:${AppConstants.supportEmail}?subject=$subject');
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        await _copyEmail(fallbackNotice: 'No mail app found. Email copied to clipboard.');
      }
    } catch (_) {
      if (mounted) {
        await _copyEmail(fallbackNotice: 'No mail app found. Email copied to clipboard.');
      }
    }
  }

  Future<void> _copyEmail({String? fallbackNotice}) async {
    await Clipboard.setData(const ClipboardData(text: AppConstants.supportEmail));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(fallbackNotice ?? 'Copied ${AppConstants.supportEmail}'),
        ),
      );
  }

  Future<void> _openExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        await Clipboard.setData(ClipboardData(text: url));
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 2),
              content: Text('Could not open browser. Link copied to clipboard.'),
            ),
          );
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: url));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text('Could not open browser. Link copied to clipboard.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(title: const Text('Contact Us')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          GlassCard(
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
                      child: Icon(Icons.support_agent_rounded, color: p.accent, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'We are here to help',
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Questions, feedback, or bug reports for v$_version',
                            style: TextStyle(color: p.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.mail_outline_rounded, color: p.accent, size: 20),
                  ),
                  title: Text(
                    'Email Support',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    AppConstants.supportEmail,
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
                  ),
                  trailing: IconButton(
                    tooltip: 'Copy email',
                    icon: Icon(Icons.copy_rounded, color: p.textSecondary, size: 19),
                    onPressed: _copyEmail,
                  ),
                  onTap: _launchEmail,
                ),
                Divider(color: p.divider, indent: 64, endIndent: 12),
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.expenseSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.bug_report_outlined, color: p.expense, size: 20),
                  ),
                  title: Text(
                    'Report a Bug / GitHub Issues',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${AppConstants.githubOwner}/${AppConstants.githubRepo}/issues',
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
                  ),
                  trailing: Icon(Icons.open_in_new_rounded, color: p.textMuted, size: 18),
                  onTap: () => _openExternalUrl(AppConstants.githubIssuesUrl),
                ),
                Divider(color: p.divider, indent: 64, endIndent: 12),
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.incomeSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.public_rounded, color: p.income, size: 20),
                  ),
                  title: Text(
                    'Website & Releases',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    AppConstants.websiteUrl,
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
                  ),
                  trailing: Icon(Icons.open_in_new_rounded, color: p.textMuted, size: 18),
                  onTap: () => _openExternalUrl(AppConstants.websiteUrl),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
