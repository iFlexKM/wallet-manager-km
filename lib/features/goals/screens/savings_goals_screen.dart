import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/icon_resolver.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../models/savings_goal_model.dart';
import '../providers/savings_goal_provider.dart';

class SavingsGoalsScreen extends ConsumerWidget {
  const SavingsGoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final state = ref.watch(savingsGoalsProvider);
    final currency = ref.watch(currencySymbolProvider);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('Savings Goals'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'New goal',
            onPressed: () => _showGoalSheet(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showGoalSheet(context, ref),
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Goal', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: RefreshIndicator(
        color: p.accent,
        onRefresh: () => ref.read(savingsGoalsProvider.notifier).load(),
        child: state.goals.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 64),
                  AppEmptyState(
                    icon: Icons.savings_rounded,
                    title: 'Set your first savings goal',
                    subtitle:
                        'Plan for an emergency fund, new phone, vacation, or down payment and track every contribution offline.',
                    actionLabel: 'Create Goal',
                    onAction: () => _showGoalSheet(context, ref),
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TOTAL SAVED ACROSS GOALS',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              CurrencyFormatter.format(state.totalSaved, symbol: currency),
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 26,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.7,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                'of ${CurrencyFormatter.formatCompact(state.totalTarget, symbol: currency)}',
                                style: TextStyle(
                                  color: p.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: state.overallProgress,
                            minHeight: 8,
                            backgroundColor: p.surfaceSubtle,
                            valueColor: AlwaysStoppedAnimation<Color>(p.income),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(state.overallProgress * 100).toStringAsFixed(0)}% achieved • ${state.completedCount}/${state.goals.length} completed',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...state.goals.map(
                    (goal) => _GoalCard(
                      goal: goal,
                      currency: currency,
                      onEdit: () => _showGoalSheet(context, ref, existing: goal),
                      onContribute: () => _showContributeDialog(context, ref, goal, currency),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  void _showGoalSheet(
    BuildContext context,
    WidgetRef ref, {
    SavingsGoalModel? existing,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GoalEditorSheet(existing: existing),
    );
  }

  void _showContributeDialog(
    BuildContext context,
    WidgetRef ref,
    SavingsGoalModel goal,
    String currency,
  ) {
    final ctrl = TextEditingController();
    bool isSaving = false;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final p = ctx.palette;
          return AlertDialog(
            title: Text('Add to ${goal.title}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Remaining: ${CurrencyFormatter.format(goal.remainingAmount, symbol: currency)}',
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  enabled: !isSaving,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Contribution amount ($currency)',
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [500, 1000, 2500, 5000]
                      .map(
                        (amt) => ActionChip(
                          label: Text('+$currency$amt', style: const TextStyle(fontSize: 13)),
                          onPressed: isSaving ? null : () => ctrl.text = amt.toString(),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(ctx),
                child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.onAccent,
                ),
                onPressed: isSaving
                    ? null
                    : () async {
                        final amount = double.tryParse(ctrl.text.trim());
                        if (amount == null || amount <= 0) return;
                        setDialogState(() => isSaving = true);
                        try {
                          HapticFeedback.mediumImpact();
                          await ref
                              .read(savingsGoalsProvider.notifier)
                              .addContribution(goal.id, amount);
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (e) {
                          if (ctx.mounted) {
                            setDialogState(() => isSaving = false);
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text('Could not add contribution: $e')),
                            );
                          }
                        }
                      },
                child: isSaving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.onAccent,
                        ),
                      )
                    : const Text('Add'),
              ),
            ],
          );
        },
      ),
    ).whenComplete(ctrl.dispose);
  }
}

class _GoalCard extends StatelessWidget {
  final SavingsGoalModel goal;
  final String currency;
  final VoidCallback onEdit;
  final VoidCallback onContribute;

  const _GoalCard({
    required this.goal,
    required this.currency,
    required this.onEdit,
    required this.onContribute,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final goalColor = Color(goal.colorValue);
    final iconData = IconResolver.resolve(
      goal.iconCodePoint,
      fallback: IconResolver.defaultGoalIcon,
    );

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: goalColor.withValues(alpha: p.isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(iconData, color: goalColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.title,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        goal.isCompleted
                            ? 'Goal reached!'
                            : (goal.targetDate != null
                                ? 'Target: ${DateFormat('d MMM y').format(goal.targetDate!)}'
                                : 'No target date'),
                        style: TextStyle(
                          color: goal.isCompleted ? p.income : p.textSecondary,
                          fontSize: 12,
                          fontWeight: goal.isCompleted ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: (goal.isCompleted ? p.income : goalColor)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${goal.progressPercent.clamp(0, 999).toStringAsFixed(0)}%',
                    style: TextStyle(
                      color: goal.isCompleted ? p.income : goalColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: goal.progress,
                minHeight: 8,
                backgroundColor: p.surfaceSubtle,
                valueColor: AlwaysStoppedAnimation<Color>(
                  goal.isCompleted ? p.income : goalColor,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                      children: [
                        TextSpan(
                          text: CurrencyFormatter.format(goal.currentAmount, symbol: currency),
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text:
                              ' / ${CurrencyFormatter.format(goal.targetAmount, symbol: currency)}',
                        ),
                      ],
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onContribute,
                  style: TextButton.styleFrom(
                    foregroundColor: p.accent,
                    backgroundColor: p.accentSoft,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text(
                    'Add',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            if (!goal.isCompleted)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${CurrencyFormatter.format(goal.remainingAmount, symbol: currency)} remaining',
                  style: TextStyle(color: p.textMuted, fontSize: 11),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GoalEditorSheet extends ConsumerStatefulWidget {
  final SavingsGoalModel? existing;
  const _GoalEditorSheet({this.existing});

  @override
  ConsumerState<_GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends ConsumerState<_GoalEditorSheet> {
  final _titleCtrl = TextEditingController();
  final _targetCtrl = TextEditingController();
  final _savedCtrl = TextEditingController();
  DateTime? _targetDate;
  int _iconCodePoint = IconResolver.goalIcons.first.codePoint;
  int _colorValue = AppColors.amber.toARGB32();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _titleCtrl.text = e.title;
      _targetCtrl.text =
          e.targetAmount.toStringAsFixed(e.targetAmount.truncateToDouble() == e.targetAmount ? 0 : 2);
      _savedCtrl.text =
          e.currentAmount.toStringAsFixed(e.currentAmount.truncateToDouble() == e.currentAmount ? 0 : 2);
      _targetDate = e.targetDate;
      _iconCodePoint = e.iconCodePoint;
      _colorValue = e.colorValue;
    } else {
      _savedCtrl.text = '0';
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _targetCtrl.dispose();
    _savedCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _titleCtrl.text.trim();
    final target = double.tryParse(_targetCtrl.text.trim());
    final saved = double.tryParse(_savedCtrl.text.trim()) ?? 0;
    if (title.isEmpty || target == null || target <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a goal name and a valid target amount.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final goal = SavingsGoalModel(
        id: widget.existing?.id ?? const Uuid().v4(),
        title: title,
        targetAmount: target,
        currentAmount: saved < 0 ? 0 : saved,
        targetDate: _targetDate,
        iconCodePoint: _iconCodePoint,
        colorValue: _colorValue,
        createdAt: widget.existing?.createdAt ?? now,
        updatedAt: now,
      );
      if (widget.existing == null) {
        await ref.read(savingsGoalsProvider.notifier).addGoal(goal);
      } else {
        await ref.read(savingsGoalsProvider.notifier).updateGoal(goal);
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: p.border),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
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
            Row(
              children: [
                Text(
                  widget.existing == null ? 'Create Savings Goal' : 'Edit Goal',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (widget.existing != null)
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: p.expense),
                    onPressed: _saving
                        ? null
                        : () async {
                            setState(() => _saving = true);
                            try {
                              await ref
                                  .read(savingsGoalsProvider.notifier)
                                  .deleteGoal(widget.existing!.id);
                              if (context.mounted) Navigator.pop(context);
                            } finally {
                              if (mounted) setState(() => _saving = false);
                            }
                          },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Goal Title (e.g. Emergency Fund)'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _targetCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Target Amount'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _savedCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Saved So Far'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _targetDate ?? DateTime.now().add(const Duration(days: 90)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2040),
                );
                if (picked != null) setState(() => _targetDate = picked);
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: p.border),
                foregroundColor: p.textPrimary,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              icon: const Icon(Icons.event_rounded, size: 16),
              label: Text(
                _targetDate != null
                    ? 'Target Date: ${DateFormat('d MMM y').format(_targetDate!)}'
                    : 'Set Target Date (Optional)',
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Icon',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: IconResolver.goalIcons.map((icon) {
                final selected = icon.codePoint == _iconCodePoint;
                return InkWell(
                  onTap: () => setState(() => _iconCodePoint = icon.codePoint),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: selected ? Color(_colorValue).withValues(alpha: 0.18) : p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? Color(_colorValue) : p.border,
                      ),
                    ),
                    child: Icon(
                      icon,
                      color: selected ? Color(_colorValue) : p.textSecondary,
                      size: 20,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text(
              'Color',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: AppColors.categoryPalette.map((c) {
                final selected = c.toARGB32() == _colorValue;
                return InkWell(
                  onTap: () => setState(() => _colorValue = c.toARGB32()),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: selected ? Border.all(color: p.textPrimary, width: 2.5) : null,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.onAccent,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _saving
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.onAccent,
                      ),
                    )
                  : Text(
                      widget.existing == null ? 'Create goal' : 'Update goal',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
