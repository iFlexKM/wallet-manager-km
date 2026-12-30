import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';

/// Clean, flat, minimal 3-column Sikka-style editorial keypad.
/// Long-press backspace (`⌫`) clears the entire amount.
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
    HapticFeedback.lightImpact();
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
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.divider, width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildRow(context, const ['1', '2', '3']),
          Divider(height: 0.8, thickness: 0.8, color: p.divider),
          _buildRow(context, const ['4', '5', '6']),
          Divider(height: 0.8, thickness: 0.8, color: p.divider),
          _buildRow(context, const ['7', '8', '9']),
          Divider(height: 0.8, thickness: 0.8, color: p.divider),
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
            if (i > 0) VerticalDivider(width: 0.8, thickness: 0.8, color: p.divider),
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
        splashColor: p.accentSoft,
        highlightColor: p.surfaceSubtle,
        child: SizedBox(
          height: 44,
          child: Center(
            child: isBackspace
                ? Icon(
                    Icons.backspace_outlined,
                    size: 20,
                    color: p.textSecondary,
                  )
                : Text(
                    label,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
