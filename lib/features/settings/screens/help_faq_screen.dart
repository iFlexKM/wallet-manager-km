import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';

class _FaqEntry {
  final String question;
  final String answer;

  const _FaqEntry({required this.question, required this.answer});
}

class HelpFaqScreen extends StatelessWidget {
  const HelpFaqScreen({super.key});

  static const List<_FaqEntry> _faqs = [
    _FaqEntry(
      question: 'Is my data stored online or offline?',
      answer:
          'Wallet Manager is offline-first. Your accounts, transactions, budgets, recurring bills, savings goals, udhaar entries, and receipt photos are stored locally in a private SQLite database on your device. Signing in with Firebase Auth or backing up to Google Drive is completely optional.',
    ),
    _FaqEntry(
      question: 'How do Google Drive backups work?',
      answer:
          'When you connect your Google Account in More → Backup & Sync, your SQLite database is uploaded on demand to your private Google Drive appDataFolder—a hidden app-only folder that neither other apps nor anyone else can browse. You can restore it anytime.',
    ),
    _FaqEntry(
      question: 'How do Recurring Transactions & Reminders work?',
      answer:
          'Create weekly, monthly, or yearly bills, EMIs, or income items in Recurring & EMIs. Choose Reminder-only mode to receive a 9:00 AM notification on the due date, or enable Auto-log so due entries are recorded automatically when you open the app.',
    ),
    _FaqEntry(
      question: 'How do Receipts & Monthly PDF Export work?',
      answer:
          'When adding or editing a transaction, tap Attach to snap a photo or pick one from your gallery. Images are compressed and saved privately inside the app folder—never cluttering your gallery. For reports, open More → Reports & CSV (or Backup & Sync) and tap Monthly PDF to generate and share a formatted A4 summary.',
    ),
    _FaqEntry(
      question: 'How do I switch Light / Dark / System theme?',
      answer:
          'Open More → Appearance (or More → Configuration → Appearance) and choose System, Light, or Dark. Your preference is saved immediately with zero launch flicker.',
    ),
    _FaqEntry(
      question: 'How do I permanently delete my account & data?',
      answer:
          'Open More → Delete Account Permanently, review the items to be erased, and type DELETE to confirm. This deletes your Firebase Auth account (if signed in), local SQLite database, offline receipt photos, PIN lock data, and preferences. If you used Google Drive backup, you can also disconnect or remove app data from your Google Drive settings.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(title: const Text('Help & FAQ')),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        itemCount: _faqs.length,
        itemBuilder: (context, index) {
          final item = _faqs[index];
          return GlassCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: EdgeInsets.zero,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                initiallyExpanded: index == 0,
                tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                iconColor: p.accent,
                collapsedIconColor: p.textSecondary,
                title: Text(
                  item.question,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                children: [
                  Text(
                    item.answer,
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
