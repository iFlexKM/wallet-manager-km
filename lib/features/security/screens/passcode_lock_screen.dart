import 'dart:async';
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
  Duration _lockoutRemaining = Duration.zero;
  Timer? _lockoutTimer;

  late final AnimationController _shakeController;

  bool get _isLockedOut => _lockoutRemaining > Duration.zero;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _initAuth();
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _initAuth() async {
    final remaining = await AuthService.instance.getRemainingLockoutDuration();
    if (remaining > Duration.zero && mounted) {
      _startLockoutCountdown(remaining);
    }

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

  void _startLockoutCountdown(Duration duration) {
    _lockoutTimer?.cancel();
    setState(() {
      _lockoutRemaining = duration;
      _enteredPin = '';
      _errorMessage =
          'Too many wrong tries. Try again in ${PasscodeLockoutPolicy.formatRemaining(duration)}.';
    });

    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      final remaining = await AuthService.instance.getRemainingLockoutDuration();
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (remaining <= Duration.zero) {
        timer.cancel();
        setState(() {
          _lockoutRemaining = Duration.zero;
          _errorMessage = null;
        });
      } else {
        setState(() {
          _lockoutRemaining = remaining;
          _errorMessage =
              'Too many wrong tries. Try again in ${PasscodeLockoutPolicy.formatRemaining(remaining)}.';
        });
      }
    });
  }

  void _triggerUnlock() {
    if (_unlocked) return;
    _lockoutTimer?.cancel();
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
      } else if (!_isLockedOut) {
        setState(() {
          _errorMessage = 'Biometric authentication cancelled. Enter passcode.';
        });
      }
    } catch (_) {
      if (mounted && !_isLockedOut) {
        setState(() {
          _errorMessage = 'Biometric authentication failed. Enter passcode.';
        });
      }
    }
  }

  void _onKeyPress(String key) async {
    if (_isVerifying || _unlocked || _isLockedOut || _enteredPin.length >= 4) {
      return;
    }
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
        if (!hasPin) {
          if (mounted) {
            setState(() {
              _enteredPin = '';
              _errorMessage = 'No passcode set. Use biometrics to unlock.';
            });
          }
          return;
        }

        final result = await AuthService.instance.verifyPinWithLockout(nextPin);
        if (!mounted) return;

        if (result.success) {
          _triggerUnlock();
        } else if (result.isLockedOut) {
          HapticFeedback.heavyImpact();
          _shakeController.forward(from: 0);
          _startLockoutCountdown(result.lockoutRemaining);
        } else {
          HapticFeedback.heavyImpact();
          _shakeController.forward(from: 0);
          final left =
              (PasscodeLockoutPolicy.maxFreeAttempts + 1) - result.failedAttempts;
          setState(() {
            _enteredPin = '';
            _errorMessage = left > 0
                ? 'Incorrect passcode. $left ${left == 1 ? 'try' : 'tries'} before delay.'
                : 'Incorrect passcode. Try again.';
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
    if (_isVerifying || _unlocked || _isLockedOut || _enteredPin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _errorMessage = null;
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasError = _errorMessage != null || _isLockedOut;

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
              'Enter passcode',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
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
                    duration: const Duration(milliseconds: 150),
                    width: 14,
                    height: 14,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isFilled ? dotColor : Colors.transparent,
                      border: Border.all(
                        color: isFilled
                            ? dotColor
                            : (hasError ? p.expense : p.border),
                        width: 1.5,
                      ),
                    ),
                  );
                }),
              ),
            ),
            const Spacer(),

            Opacity(
              opacity: _isLockedOut ? 0.45 : 1.0,
              child: Padding(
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
                                      border: Border.all(color: p.border),
                                    ),
                                    child: Icon(
                                      Icons.fingerprint_rounded,
                                      size: 30,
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
                            onTap: _isLockedOut ? null : _onDelete,
                            child: SizedBox(
                              width: 72,
                              height: 72,
                              child: Icon(
                                Icons.backspace_outlined,
                                size: 24,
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
        onTap: _isLockedOut ? null : () => _onKeyPress(key),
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
              fontSize: 20,
              fontWeight: FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
