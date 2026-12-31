import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// Clean hairline 3-column keypad with 48px+ touch targets.
/// Long-press backspace clears the entire amount.
class AmountCalculatorKeypad extends StatefulWidget {
  final String initialValue;
  final ValueChanged<String> onChanged;
  final VoidCallback? onDone;

  const AmountCalculatorKeypad({
    super.key,
    required this.initialValue,
    required this.onChanged,
    this.onDone,
  });

  @override
  State<AmountCalculatorKeypad> createState() => _AmountCalculatorKeypadState();
}

class _AmountCalculatorKeypadState extends State<AmountCalculatorKeypad> {
  late String _expression;

  @override
  void initState() {
    super.initState();
    _expression = widget.initialValue == '0' ? '' : widget.initialValue;
  }

  @override
  void didUpdateWidget(covariant AmountCalculatorKeypad oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue &&
        widget.initialValue != (_expression.isEmpty ? '0' : _expression)) {
      _expression = widget.initialValue == '0' ? '' : widget.initialValue;
    }
  }

  void _onKeyPress(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (key == '⌫') {
        if (_expression.isNotEmpty) {
          _expression = _expression.substring(0, _expression.length - 1);
        }
      } else if (key == '.') {
        if (_expression.isEmpty) {
          _expression = '0.';
        } else if (!_expression.contains('.')) {
          _expression += '.';
        }
      } else {
        if (_expression == '0') {
          _expression = key;
        } else {
          // Limit decimal places to 2 for clean currency entry
          final dotIdx = _expression.indexOf('.');
          if (dotIdx >= 0 && _expression.length - dotIdx > 2) return;
          if (_expression.length >= 12) return;
          _expression += key;
        }
      }
    });

    widget.onChanged(_expression.isEmpty ? '0' : _expression);
  }

  void _onClearAll() {
    if (_expression.isEmpty) return;
    HapticFeedback.mediumImpact();
    setState(() => _expression = '');
    widget.onChanged('0');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: p.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildRow(context, const ['1', '2', '3']),
          Divider(height: 1, thickness: 1, color: p.divider),
          _buildRow(context, const ['4', '5', '6']),
          Divider(height: 1, thickness: 1, color: p.divider),
          _buildRow(context, const ['7', '8', '9']),
          Divider(height: 1, thickness: 1, color: p.divider),
          _buildRow(context, const ['.', '0', '⌫']),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, List<String> keys) {
    final p = context.palette;
    return IntrinsicHeight(
      child: Row(
        children: [
          for (int i = 0; i < keys.length; i++) ...[
            if (i > 0) VerticalDivider(width: 1, thickness: 1, color: p.divider),
            Expanded(
              child: _KeypadCell(
                label: keys[i],
                onTap: () => _onKeyPress(keys[i]),
                onLongPress: keys[i] == '⌫' ? _onClearAll : null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _KeypadCell extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _KeypadCell({
    required this.label,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isBackspace = label == '⌫';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          height: 52,
          child: Center(
            child: isBackspace
                ? Semantics(
                    label: 'Backspace',
                    child: Icon(
                      Icons.backspace_outlined,
                      size: 20,
                      color: p.textSecondary,
                    ),
                  )
                : Text(
                    label,
                    style: AppTypography.title(
                      p.textPrimary,
                      weight: FontWeight.w500,
                      tabular: true,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
