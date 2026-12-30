import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';

class AmountCalculatorKeypad extends StatefulWidget {
  final String initialValue;
  final ValueChanged<String> onChanged;
  final VoidCallback onDone;

  const AmountCalculatorKeypad({
    super.key,
    required this.initialValue,
    required this.onChanged,
    required this.onDone,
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
      if (key == 'C') {
        _expression = '';
      } else if (key == '⌫') {
        if (_expression.isNotEmpty) {
          _expression = _expression.substring(0, _expression.length - 1);
        }
      } else if (key == '=') {
        widget.onDone();
        return;
      } else if (key == '.') {
        if (_expression.isEmpty) {
          _expression = '0.';
        } else if (!_expression.contains('.')) {
          _expression += '.';
        }
      } else if (key == '00') {
        if (_expression.isEmpty || _expression == '0') {
          _expression = '0';
        } else {
          _expression += '00';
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

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildRow(context, ['7', '8', '9', '⌫']),
        const SizedBox(height: 6),
        _buildRow(context, ['4', '5', '6', 'C']),
        const SizedBox(height: 6),
        _buildRow(context, ['1', '2', '3', '.']),
        const SizedBox(height: 6),
        _buildRow(context, ['00', '0', '=']),
      ],
    );
  }

  Widget _buildRow(BuildContext context, List<String> keys) {
    final p = context.palette;
    return Row(
      children: keys.map((key) {
        final isDone = key == '=';
        final isClear = key == 'C';
        final isBackspace = key == '⌫';
        final isAction = isDone || isClear || isBackspace;

        return Expanded(
          flex: (keys.length == 3 && key == '0') ? 2 : 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Material(
              color: isDone
                  ? p.accent
                  : (isAction ? p.surfaceSubtle : p.card),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () => _onKeyPress(key),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDone ? p.accent : p.border,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: isBackspace
                      ? Icon(
                          Icons.backspace_outlined,
                          size: 18,
                          color: p.textSecondary,
                        )
                      : Text(
                          isDone ? 'Done' : key,
                          style: TextStyle(
                            color: isClear
                                ? p.expense
                                : (isDone ? p.onAccent : p.textPrimary),
                            fontSize: isDone ? 14 : 18,
                            fontWeight:
                                isAction ? FontWeight.w700 : FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
