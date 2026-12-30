import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatters.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../widgets/transaction_item_tile.dart';
import 'receipt_preview_screen.dart';
import 'transaction_form_modal.dart';

class CalendarViewScreen extends ConsumerStatefulWidget {
  const CalendarViewScreen({super.key});

  @override
  ConsumerState<CalendarViewScreen> createState() => _CalendarViewScreenState();
}

class _CalendarViewScreenState extends ConsumerState<CalendarViewScreen> {
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final symbol = ref.watch(currencySymbolProvider);
    final transState = ref.watch(transactionsProvider);
    final currentMonth = transState.selectedDate;
    final canPop = Navigator.canPop(context);

    final daysInMonth = DateTime(currentMonth.year, currentMonth.month + 1, 0).day;
    final firstWeekdayOfMonth = DateTime(currentMonth.year, currentMonth.month, 1).weekday;
    final startOffset = firstWeekdayOfMonth % 7;

    final Map<int, double> dayIncomes = {};
    final Map<int, double> dayExpenses = {};

    for (final tr in transState.transactions) {
      final day = tr.dateTime.day;
      if (tr.type == TransactionType.income) {
        dayIncomes[day] = (dayIncomes[day] ?? 0.0) + tr.amount;
      } else if (tr.type == TransactionType.expense) {
        dayExpenses[day] = (dayExpenses[day] ?? 0.0) + tr.amount;
      }
    }

    final selectedDayTransactions = _selectedDay == null
        ? <TransactionModel>[]
        : transState.transactions
            .where((t) => DateFormatters.isSameDay(t.dateTime, _selectedDay!))
            .toList();

    final body = Column(
      children: [
        if (canPop)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(Icons.chevron_left_rounded, color: p.textPrimary),
                    onPressed: () =>
                        ref.read(transactionsProvider.notifier).prevMonth(),
                  ),
                  Text(
                    DateFormatters.formatFullMonthYear(currentMonth),
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.chevron_right_rounded, color: p.textPrimary),
                    onPressed: () =>
                        ref.read(transactionsProvider.notifier).nextMonth(),
                  ),
                ],
              ),
            ),
          ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'].map((d) {
              final isSun = d == 'Sun';
              final isSat = d == 'Sat';
              return Expanded(
                child: Text(
                  d,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSun
                        ? p.expense
                        : (isSat ? p.income : p.textSecondary),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        GlassCard(
          margin: const EdgeInsets.symmetric(horizontal: 14),
          padding: const EdgeInsets.all(8),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 0.85,
            ),
            itemCount: startOffset + daysInMonth,
            itemBuilder: (context, index) {
              if (index < startOffset) return const SizedBox.shrink();

              final day = index - startOffset + 1;
              final dayDate = DateTime(currentMonth.year, currentMonth.month, day);
              final isSelected = _selectedDay != null &&
                  DateFormatters.isSameDay(dayDate, _selectedDay!);
              final inc = dayIncomes[day] ?? 0.0;
              final exp = dayExpenses[day] ?? 0.0;

              return GestureDetector(
                onTap: () => setState(() => _selectedDay = dayDate),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected ? p.accentSoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: isSelected ? Border.all(color: p.accent, width: 1.4) : null,
                  ),
                  padding: const EdgeInsets.all(2),
                  child: Column(
                    children: [
                      Text(
                        '$day',
                        style: TextStyle(
                          color: isSelected ? p.textPrimary : p.textSecondary,
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      if (inc > 0)
                        Text(
                          CurrencyFormatter.formatCompact(inc, symbol: ''),
                          style: TextStyle(
                            color: p.income,
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (exp > 0)
                        Text(
                          CurrencyFormatter.formatCompact(exp, symbol: ''),
                          style: TextStyle(
                            color: p.expense,
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        if (_selectedDay != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateFormatters.formatDateWithDay(_selectedDay!),
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${selectedDayTransactions.length} transactions',
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Expanded(
            child: selectedDayTransactions.isEmpty
                ? Center(
                    child: Text(
                      'No transactions on this date',
                      style: TextStyle(color: p.textSecondary, fontSize: 13),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    itemCount: selectedDayTransactions.length,
                    separatorBuilder: (_, __) => Divider(color: p.divider, height: 1),
                    itemBuilder: (context, index) {
                      final item = selectedDayTransactions[index];
                      return TransactionItemTile(
                        transaction: item,
                        currencySymbol: symbol,
                        onTap: () =>
                            TransactionFormModal.show(context, transactionToEdit: item),
                        onReceiptTap: item.hasReceipt
                            ? () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ReceiptPreviewScreen(
                                      storedPath: item.effectiveReceiptPath!,
                                    ),
                                  ),
                                )
                            : null,
                      );
                    },
                  ),
          ),
        ] else
          Expanded(
            child: Center(
              child: Text(
                'Select a day to view transactions',
                style: TextStyle(color: p.textSecondary, fontSize: 13),
              ),
            ),
          ),
      ],
    );

    if (canPop) {
      return Scaffold(
        backgroundColor: p.bg,
        appBar: AppBar(title: const Text('Calendar')),
        body: body,
      );
    }
    return body;
  }
}
