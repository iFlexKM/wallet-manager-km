import 'dart:io';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../features/transactions/models/transaction_model.dart';
import '../constants/app_constants.dart';
import '../database/app_database.dart';
import '../utils/currency_formatter.dart';

class _PdfCategorySummary {
  final String name;
  final int count;
  final double amount;
  final double percent;

  const _PdfCategorySummary({
    required this.name,
    required this.count,
    required this.amount,
    required this.percent,
  });
}

/// Pure-Dart Monthly PDF Summary generator reusing `share_plus` and `path_provider`
/// so no extra native Android plugins or R8 rules are required.
class PdfExportService {
  PdfExportService._();
  static final PdfExportService instance = PdfExportService._();

  /// Replaces Unicode currency symbols unsupported by built-in PDF Helvetica fonts
  /// so exported reports never render missing-glyph boxes.
  static String safeCurrencySymbol(String symbol) {
    final trimmed = symbol.trim();
    switch (trimmed) {
      case '₹':
        return 'Rs. ';
      case '€':
        return 'EUR ';
      case '£':
        return 'GBP ';
      case '¥':
        return 'JPY ';
      case 'AED':
        return 'AED ';
      case '\$':
        return '\$';
      default:
        // Strip non-ASCII chars for Helvetica safety
        final ascii = trimmed.replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim();
        return ascii.isEmpty ? 'Rs. ' : '$ascii ';
    }
  }

  static String _formatAmount(double amount, String pdfSymbol) {
    final abs = amount.abs();
    final formatted = NumberFormat('#,##0.##', 'en_IN').format(abs);
    return '$pdfSymbol$formatted';
  }

  static String _sanitizeText(String input) {
    return input
        .replaceAll('₹', 'Rs.')
        .replaceAll('→', '->')
        .replaceAll('•', '-')
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll(RegExp(r'[^\x20-\x7E]'), '');
  }

  /// Generates a clean editorial Monthly Financial Summary PDF as bytes.
  static Future<Uint8List> buildMonthlyPdfBytes({
    required int year,
    required int month,
    required List<TransactionModel> transactions,
    String? currencySymbol,
  }) async {
    final doc = pw.Document(
      title: 'Wallet Manager Summary - ${DateFormat('MMMM yyyy').format(DateTime(year, month))}',
      author: AppConstants.appName,
    );

    final pdfSym = safeCurrencySymbol(currencySymbol ?? CurrencyFormatter.defaultSymbol);
    final periodLabel = DateFormat('MMMM yyyy').format(DateTime(year, month));
    final generatedLabel = DateFormat('d MMM yyyy, h:mm a').format(DateTime.now());

    double totalIncome = 0;
    double totalExpense = 0;
    final Map<String, double> catAmounts = {};
    final Map<String, int> catCounts = {};

    final sortedTx = List<TransactionModel>.from(transactions)
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    for (final tx in sortedTx) {
      if (tx.type == TransactionType.income) {
        totalIncome += tx.amount;
      } else if (tx.type == TransactionType.expense) {
        totalExpense += tx.amount;
        final name = _sanitizeText(tx.categoryName ?? 'Other');
        catAmounts[name] = (catAmounts[name] ?? 0) + tx.amount;
        catCounts[name] = (catCounts[name] ?? 0) + 1;
      }
    }

    final netCashFlow = totalIncome - totalExpense;
    final categories = catAmounts.entries
        .map((e) => _PdfCategorySummary(
              name: e.key.isEmpty ? 'Other' : e.key,
              count: catCounts[e.key] ?? 0,
              amount: e.value,
              percent: totalExpense > 0 ? (e.value / totalExpense) * 100 : 0,
            ))
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    final amber = PdfColor.fromHex('#D99B26');
    final incomeColor = PdfColor.fromHex('#10B981');
    final expenseColor = PdfColor.fromHex('#EF4444');
    final slateDark = PdfColor.fromHex('#111318');
    final slateMuted = PdfColor.fromHex('#6B7280');
    final borderColor = PdfColor.fromHex('#E8E6E1');
    final surfaceSoft = PdfColor.fromHex('#F8F7F4');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 10),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: borderColor, width: 0.7)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${AppConstants.appName} - Offline Financial Report',
                style: pw.TextStyle(fontSize: 9, color: slateMuted),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: pw.TextStyle(fontSize: 9, color: slateMuted),
              ),
            ],
          ),
        ),
        build: (context) => [
          // Header Banner
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    AppConstants.appName.toUpperCase(),
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: amber,
                      letterSpacing: 1.4,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Monthly Summary Report',
                    style: pw.TextStyle(
                      fontSize: 22,
                      fontWeight: pw.FontWeight.bold,
                      color: slateDark,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    periodLabel,
                    style: pw.TextStyle(fontSize: 13, color: slateMuted),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Generated',
                    style: pw.TextStyle(fontSize: 8.5, color: slateMuted),
                  ),
                  pw.Text(
                    generatedLabel,
                    style: pw.TextStyle(fontSize: 9.5, color: slateDark),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    '${sortedTx.length} transaction(s)',
                    style: pw.TextStyle(fontSize: 9.5, color: slateMuted),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Divider(color: amber, thickness: 1.5),
          pw.SizedBox(height: 16),

          // Summary KPI Row
          pw.Row(
            children: [
              pw.Expanded(
                child: _kpiCard(
                  label: 'TOTAL INCOME',
                  value: '+${_formatAmount(totalIncome, pdfSym)}',
                  valueColor: incomeColor,
                  bgColor: surfaceSoft,
                  borderColor: borderColor,
                  labelColor: slateMuted,
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: _kpiCard(
                  label: 'TOTAL EXPENSE',
                  value: '-${_formatAmount(totalExpense, pdfSym)}',
                  valueColor: expenseColor,
                  bgColor: surfaceSoft,
                  borderColor: borderColor,
                  labelColor: slateMuted,
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: _kpiCard(
                  label: 'NET CASH FLOW',
                  value:
                      '${netCashFlow >= 0 ? '+' : '-'}${_formatAmount(netCashFlow, pdfSym)}',
                  valueColor: netCashFlow >= 0 ? slateDark : expenseColor,
                  bgColor: surfaceSoft,
                  borderColor: borderColor,
                  labelColor: slateMuted,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 22),

          // Category Breakdown Section
          pw.Text(
            'EXPENSE CATEGORY BREAKDOWN',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: slateMuted,
              letterSpacing: 1.0,
            ),
          ),
          pw.SizedBox(height: 8),
          if (categories.isEmpty)
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: surfaceSoft,
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: borderColor),
              ),
              child: pw.Text(
                'No expense transactions recorded for $periodLabel.',
                style: pw.TextStyle(fontSize: 10.5, color: slateMuted),
              ),
            )
          else
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: borderColor, width: 0.6),
              headerDecoration: pw.BoxDecoration(color: surfaceSoft),
              headerStyle: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
                color: slateDark,
              ),
              cellStyle: pw.TextStyle(fontSize: 9.5, color: slateDark),
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              columnWidths: {
                0: const pw.FlexColumnWidth(3),
                1: const pw.FlexColumnWidth(1),
                2: const pw.FlexColumnWidth(1.8),
                3: const pw.FlexColumnWidth(1.2),
              },
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
                2: pw.Alignment.centerRight,
                3: pw.Alignment.centerRight,
              },
              headers: const ['Category', 'Count', 'Amount', 'Share'],
              data: categories
                  .map((c) => [
                        c.name,
                        '${c.count}',
                        _formatAmount(c.amount, pdfSym),
                        '${c.percent.toStringAsFixed(1)}%',
                      ])
                  .toList(),
            ),
          pw.SizedBox(height: 22),

          // Transactions Table Section
          pw.Text(
            'TRANSACTION LIST',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: slateMuted,
              letterSpacing: 1.0,
            ),
          ),
          pw.SizedBox(height: 8),
          if (sortedTx.isEmpty)
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: surfaceSoft,
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: borderColor),
              ),
              child: pw.Text(
                'No transactions recorded for $periodLabel.',
                style: pw.TextStyle(fontSize: 10.5, color: slateMuted),
              ),
            )
          else
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: borderColor, width: 0.6),
              headerDecoration: pw.BoxDecoration(color: surfaceSoft),
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: slateDark,
              ),
              cellStyle: pw.TextStyle(fontSize: 8.5, color: slateDark),
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.3),
                1: const pw.FlexColumnWidth(1.1),
                2: const pw.FlexColumnWidth(1.7),
                3: const pw.FlexColumnWidth(1.6),
                4: const pw.FlexColumnWidth(2.4),
                5: const pw.FlexColumnWidth(1.6),
              },
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerLeft,
                3: pw.Alignment.centerLeft,
                4: pw.Alignment.centerLeft,
                5: pw.Alignment.centerRight,
              },
              headers: const ['Date', 'Type', 'Category', 'Account', 'Note', 'Amount'],
              data: sortedTx.map((tx) {
                final prefix = tx.type == TransactionType.income
                    ? '+'
                    : (tx.type == TransactionType.expense ? '-' : '');
                final catLabel = tx.type == TransactionType.transfer
                    ? 'Transfer'
                    : _sanitizeText(tx.categoryName ?? 'Other');
                final accLabel = tx.type == TransactionType.transfer
                    ? _sanitizeText(
                        '${tx.accountName ?? 'Acct'} -> ${tx.toAccountName ?? 'Acct'}',
                      )
                    : _sanitizeText(tx.accountName ?? 'Account');
                final noteLabel = _sanitizeText(tx.note ?? '-');

                return [
                  DateFormat('d MMM').format(tx.dateTime),
                  tx.type.displayName,
                  catLabel,
                  accLabel,
                  noteLabel.isEmpty ? '-' : noteLabel,
                  '$prefix${_formatAmount(tx.amount, pdfSym)}',
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _kpiCard({
    required String label,
    required String value,
    required PdfColor valueColor,
    required PdfColor bgColor,
    required PdfColor borderColor,
    required PdfColor labelColor,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: bgColor,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: borderColor),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: labelColor,
              letterSpacing: 0.7,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 13.5,
              fontWeight: pw.FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  /// Fetches transactions for `[year, month]`, generates the PDF report in temp storage,
  /// and opens the native share sheet using `share_plus`.
  Future<File> exportAndShareMonthlyPdf({
    required int year,
    required int month,
    String? currencySymbol,
  }) async {
    final transactions = await AppDatabase.instance.getTransactionsForMonth(year, month);
    final bytes = await buildMonthlyPdfBytes(
      year: year,
      month: month,
      transactions: transactions,
      currencySymbol: currencySymbol,
    );

    final tempDir = await getTemporaryDirectory();
    final safeMonth = month.toString().padLeft(2, '0');
    final fileName = 'wallet_manager_summary_${year}_$safeMonth.pdf';
    final file = File(p.join(tempDir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);

    final periodLabel = DateFormat('MMMM yyyy').format(DateTime(year, month));
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      subject: 'Wallet Manager Summary - $periodLabel',
      text: 'Monthly financial summary report for $periodLabel',
    );
    return file;
  }
}
