import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../transactions/models/transaction_model.dart';
import '../../transactions/screens/transaction_form_modal.dart';
import '../models/account_model.dart';
import '../providers/account_provider.dart';
import '../widgets/account_group_card.dart';
import 'add_edit_account_dialog.dart';

class AccountsTabScreen extends ConsumerWidget {
  const AccountsTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final symbol = ref.watch(currencySymbolProvider);
    final state = ref.watch(accountsProvider);
    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: canPop ? AppBar(title: const Text('Accounts')) : null,
      body: SafeArea(
        top: !canPop,
        bottom: false,
        child: state.isLoading
            ? Center(child: CircularProgressIndicator(color: p.accent))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  if (!canPop) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Accounts',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: p.border),
                          ),
                          child: Text(
                            '${state.accounts.length} wallets',
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Total Net Worth Card
                  AmbientMeshGlow(
                    child: GlassCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'TOTAL NET WORTH',
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            CurrencyFormatter.format(state.netWorth, symbol: symbol),
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 30,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.7,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: p.incomeSoft,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: p.income.withValues(alpha: 0.25)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.arrow_upward_rounded, size: 13, color: p.income),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Assets',
                                            style: TextStyle(
                                              color: p.textSecondary,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        CurrencyFormatter.format(state.totalAssets, symbol: symbol),
                                        style: TextStyle(
                                          color: p.income,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [FontFeature.tabularFigures()],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: p.expenseSoft,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: p.expense.withValues(alpha: 0.25)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.arrow_downward_rounded, size: 13, color: p.expense),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Liabilities',
                                            style: TextStyle(
                                              color: p.textSecondary,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        CurrencyFormatter.format(state.totalLiabilities, symbol: symbol),
                                        style: TextStyle(
                                          color: p.expense,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [FontFeature.tabularFigures()],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: p.accent,
                            foregroundColor: p.onAccent,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: () => AddEditAccountDialog.show(context),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text(
                            'Add Account',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: p.card,
                            foregroundColor: p.textPrimary,
                            side: BorderSide(color: p.border),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: () => TransactionFormModal.show(
                            context,
                            initialType: TransactionType.transfer,
                          ),
                          icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                          label: const Text(
                            'Transfer',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  if (state.accounts.isEmpty)
                    AppEmptyState(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'No wallets added yet',
                      subtitle: 'Tap Add Account above to create your Cash, Bank, or UPI wallet.',
                      actionLabel: 'Add Account',
                      onAction: () => AddEditAccountDialog.show(context),
                    ),

                  AccountGroupCard(
                    group: AccountGroup.cash,
                    accounts: state.cashAccounts,
                    onEditAccount: (acc) => AddEditAccountDialog.show(context, accountToEdit: acc),
                    onAdjustBalance: (acc) => AdjustBalanceDialog.show(context, acc),
                  ),
                  AccountGroupCard(
                    group: AccountGroup.accounts,
                    accounts: state.bankAccounts,
                    onEditAccount: (acc) => AddEditAccountDialog.show(context, accountToEdit: acc),
                    onAdjustBalance: (acc) => AdjustBalanceDialog.show(context, acc),
                  ),
                  AccountGroupCard(
                    group: AccountGroup.cards,
                    accounts: state.cardAccounts,
                    onEditAccount: (acc) => AddEditAccountDialog.show(context, accountToEdit: acc),
                    onAdjustBalance: (acc) => AdjustBalanceDialog.show(context, acc),
                  ),
                  AccountGroupCard(
                    group: AccountGroup.investments,
                    accounts: state.investmentAccounts,
                    onEditAccount: (acc) => AddEditAccountDialog.show(context, accountToEdit: acc),
                    onAdjustBalance: (acc) => AdjustBalanceDialog.show(context, acc),
                  ),
                ],
              ),
      ),
    );
  }
}
