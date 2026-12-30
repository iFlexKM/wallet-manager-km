import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';

class PasscodeLockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;

  const PasscodeLockScreen({super.key, required this.onUnlocked});

  @override
  State<PasscodeLockScreen> createState() => _PasscodeLockScreenState();
}

class _PasscodeLockScreenState extends State<PasscodeLockScreen>
    with SingleTickerProviderStateMixin {
  String _enteredPin = '';
  String? _errorMessage;
  bool _canUseBiometrics = false;
  bool _isVerifying = false;
  bool _unlocked = false;

  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _initAuth();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _initAuth() async {
    final bioEnabled = await AuthService.instance.isBiometricEnabled();
    final bioAvail = await AuthService.instance.isBiometricAvailable();
    if (mounted) {
      setState(() {
        _canUseBiometrics = bioEnabled && bioAvail;
      });
    }
    if (bioEnabled && bioAvail) {
      await _tryBiometrics();
    }
  }

  void _triggerUnlock() {
    if (_unlocked) return;
    _unlocked = true;
    HapticFeedback.mediumImpact();
    widget.onUnlocked();
  }

  Future<void> _tryBiometrics() async {
    if (_isVerifying || _unlocked) return;
    try {
      final avail = await AuthService.instance.isBiometricAvailable();
      if (!avail) {
        if (mounted) {
          setState(() => _errorMessage = 'Biometrics unavailable on this device.');
        }
        return;
      }

      final success = await AuthService.instance.authenticateWithBiometrics(
        reason: 'Authenticate to open Wallet Manager',
      );
      if (!mounted) return;
      if (success) {
        _triggerUnlock();
      } else {
        setState(() {
          _errorMessage = 'Biometric authentication cancelled. Enter passcode.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Biometric authentication failed. Enter passcode.';
        });
      }
    }
  }

  void _onKeyPress(String key) async {
    if (_isVerifying || _unlocked || _enteredPin.length >= 4) return;
    HapticFeedback.lightImpact();

    final nextPin = _enteredPin + key;
    setState(() {
      _errorMessage = null;
      _enteredPin = nextPin;
    });

    if (nextPin.length == 4) {
      _isVerifying = true;
      try {
        final hasPin = await AuthService.instance.hasPin();
        final valid = hasPin && await AuthService.instance.verifyPin(nextPin);
        if (!mounted) return;

        if (valid) {
          _triggerUnlock();
        } else {
          HapticFeedback.heavyImpact();
          _shakeController.forward(from: 0);
          setState(() {
            _enteredPin = '';
            _errorMessage = hasPin
                ? 'Incorrect passcode. Try again.'
                : 'No passcode set. Use biometrics to unlock.';
          });
        }
      } catch (_) {
        if (mounted) {
          HapticFeedback.heavyImpact();
          _shakeController.forward(from: 0);
          setState(() {
            _enteredPin = '';
            _errorMessage = 'Could not verify passcode. Try again.';
          });
        }
      } finally {
        _isVerifying = false;
      }
    }
  }

  void _onDelete() {
    if (_isVerifying || _unlocked || _enteredPin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _errorMessage = null;
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasError = _errorMessage != null;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            AmbientMeshGlow(
              child: GlassCard(
                enableBlur: true,
                padding: const EdgeInsets.all(20),
                borderRadius: 40,
                child: Icon(
                  hasError ? Icons.lock_outline_rounded : Icons.lock_rounded,
                  color: hasError ? p.expense : p.accent,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Enter Passcode',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _errorMessage ?? 'Wallet Manager is locked',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: hasError ? p.expense : p.textSecondary,
                  fontSize: 13,
                  fontWeight: hasError ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(height: 28),

            AnimatedBuilder(
              animation: _shakeController,
              builder: (context, child) {
                final progress = _shakeController.value;
                final offset = progress == 0
                    ? 0.0
                    : math.sin(progress * math.pi * 6) * (1 - progress) * 12;
                return Transform.translate(
                  offset: Offset(offset, 0),
                  child: child,
                );
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  final isFilled = index < _enteredPin.length;
                  final dotColor = hasError ? p.expense : p.accent;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isFilled ? dotColor : p.surfaceSubtle,
                      border: Border.all(
                        color: isFilled
                            ? dotColor
                            : (hasError
                                ? p.expense.withValues(alpha: 0.5)
                                : p.border),
                        width: 1.5,
                      ),
                    ),
                  );
                }),
              ),
            ),
            const Spacer(),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
              child: Column(
                children: [
                  _buildKeypadRow(context, ['1', '2', '3']),
                  const SizedBox(height: 16),
                  _buildKeypadRow(context, ['4', '5', '6']),
                  const SizedBox(height: 16),
                  _buildKeypadRow(context, ['7', '8', '9']),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _canUseBiometrics
                          ? Material(
                              color: p.incomeSoft,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: _tryBiometrics,
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: p.income.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.fingerprint_rounded,
                                    size: 32,
                                    color: p.income,
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox(width: 72, height: 72),
                      _buildKeyButton(context, '0'),
                      Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _onDelete,
                          child: SizedBox(
                            width: 72,
                            height: 72,
                            child: Icon(
                              Icons.backspace_outlined,
                              size: 26,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypadRow(BuildContext context, List<String> keys) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: keys.map((k) => _buildKeyButton(context, k)).toList(),
    );
  }

  Widget _buildKeyButton(BuildContext context, String key) {
    final p = context.palette;
    return Material(
      color: p.card,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: () => _onKeyPress(key),
        customBorder: const CircleBorder(),
        splashColor: p.accentSoft,
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: p.border, width: 1),
          ),
          alignment: Alignment.center,
          child: Text(
            key,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
