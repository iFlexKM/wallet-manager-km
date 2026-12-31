import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/icon_resolver.dart';
import '../models/account_model.dart';

class AccountGroupCard extends StatefulWidget {
  final AccountGroup group;
  final List<AccountModel> accounts;
  final void Function(AccountModel account) onEditAccount;
  final void Function(AccountModel account) onAdjustBalance;

  const AccountGroupCard({
    super.key,
    required this.group,
    required this.accounts,
    required this.onEditAccount,
    required this.onAdjustBalance,
  });

  @override
  State<AccountGroupCard> createState() => _AccountGroupCardState();
}

class _AccountGroupCardState extends State<AccountGroupCard> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    if (widget.accounts.isEmpty) return const SizedBox.shrink();

    final p = context.palette;
    double groupTotal = 0.0;
    for (final acc in widget.accounts) {
      groupTotal += acc.balance;
    }

    final isLiability = widget.group.isLiability;
    final totalColor = isLiability ? p.expense : p.income;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: totalColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(widget.group.iconData, color: totalColor, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    widget.group.displayName,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    CurrencyFormatter.format(groupTotal),
                    style: TextStyle(
                      color: totalColor,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: p.textSecondary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (_isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                children: widget.accounts.map((acc) {
                  final accColor = Color(acc.colorValue);
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Material(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: () => widget.onAdjustBalance(acc),
                        onLongPress: () => widget.onEditAccount(acc),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: p.border, width: 1),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: accColor.withValues(alpha: p.isDark ? 0.2 : 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  IconResolver.resolve(
                                    acc.iconCodePoint,
                                    fallback: IconResolver.defaultAccountIcon,
                                  ),
                                  color: accColor,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      acc.name,
                                      style: TextStyle(
                                        color: p.textPrimary,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${widget.group.displayName} • Tap to adjust',
                                      style: TextStyle(
                                        color: p.textSecondary,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    CurrencyFormatter.format(acc.balance),
                                    style: TextStyle(
                                      color: acc.balance < 0 ? p.expense : p.textPrimary,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  GestureDetector(
                                    onTap: () => widget.onEditAccount(acc),
                                    child: Text(
                                      'Edit',
                                      style: TextStyle(
                                        color: p.accent,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
