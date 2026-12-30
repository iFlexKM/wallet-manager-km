import 'package:flutter/material.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';

class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  bool _isPasscodeEnabled = false;
  bool _isBiometricEnabled = false;
  bool _hasBiometrics = false;
  final TextEditingController _pinController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _loadState() async {
    final pass = await AuthService.instance.isPasscodeEnabled();
    final bio = await AuthService.instance.isBiometricEnabled();
    final avail = await AuthService.instance.isBiometricAvailable();
    if (mounted) {
      setState(() {
        _isPasscodeEnabled = pass;
        _isBiometricEnabled = bio;
        _hasBiometrics = avail;
      });
    }
  }

  Future<bool> _verifyBeforeDisable() async {
    final bioEnabled = await AuthService.instance.isBiometricEnabled();
    final bioAvail = await AuthService.instance.isBiometricAvailable();
    if (bioEnabled && bioAvail) {
      final bioSuccess = await AuthService.instance.authenticateWithBiometrics(
        reason: 'Verify identity to disable passcode lock',
      );
      if (bioSuccess) return true;
    }

    if (!mounted) return false;
    final verifyController = TextEditingController();
    bool isError = false;

    final verified = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final p = ctx.palette;
          return AlertDialog(
            title: const Text('Verify Current Passcode'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Enter your 4-digit passcode to turn off lock protection.',
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: verifyController,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                  autofocus: true,
                  style: TextStyle(
                    color: p.textPrimary,
                    letterSpacing: 16,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    counterText: '',
                    errorText: isError ? 'Incorrect passcode' : null,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.onAccent,
                ),
                onPressed: () async {
                  if (verifyController.text.trim().length == 4) {
                    final ok =
                        await AuthService.instance.verifyPin(verifyController.text.trim());
                    if (ok) {
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } else {
                      setDialogState(() {
                        isError = true;
                        verifyController.clear();
                      });
                    }
                  }
                },
                child: const Text('Verify', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          );
        },
      ),
    );
    verifyController.dispose();
    return verified == true;
  }

  void _showSetPinDialog() {
    _pinController.clear();
    showDialog(
      context: context,
      builder: (ctx) {
        final p = ctx.palette;
        return AlertDialog(
          title: const Text('Set 4-Digit Passcode'),
          content: TextField(
            controller: _pinController,
            keyboardType: TextInputType.number,
            maxLength: 4,
            obscureText: true,
            style: TextStyle(
              color: p.textPrimary,
              letterSpacing: 16,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
            decoration: const InputDecoration(counterText: ''),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.onAccent,
              ),
              onPressed: () async {
                final pin = _pinController.text.trim();
                if (pin.length == 4) {
                  await AuthService.instance.savePin(pin);
                  await AuthService.instance.setPasscodeEnabled(true);
                  setState(() => _isPasscodeEnabled = true);
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              child: const Text('Confirm', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(title: const Text('Security & Lock')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: p.expenseSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.lock_rounded, color: p.expense, size: 20),
                  ),
                  title: Text(
                    'Passcode Protection',
                    style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Require 4-digit PIN to open app',
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
                  ),
                  value: _isPasscodeEnabled,
                  activeColor: p.accent,
                  onChanged: (val) async {
                    if (val) {
                      _showSetPinDialog();
                    } else {
                      final verified = await _verifyBeforeDisable();
                      if (verified) {
                        await AuthService.instance.setPasscodeEnabled(false);
                        if (mounted) setState(() => _isPasscodeEnabled = false);
                      }
                    }
                  },
                ),
                if (_isPasscodeEnabled) ...[
                  Divider(color: p.divider, height: 1),
                  ListTile(
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.transferSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.password_rounded, color: p.transfer, size: 20),
                    ),
                    title: Text(
                      'Change Passcode',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: Icon(Icons.chevron_right_rounded, size: 20, color: p.textMuted),
                    onTap: _showSetPinDialog,
                  ),
                ],
                Divider(color: p.divider, height: 1),
                SwitchListTile(
                  secondary: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: p.incomeSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.fingerprint_rounded, color: p.income, size: 20),
                  ),
                  title: Text(
                    'Biometric Authentication',
                    style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _hasBiometrics
                        ? 'Use Fingerprint or Face ID'
                        : 'Biometrics not available on this device',
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
                  ),
                  value: _isBiometricEnabled && _hasBiometrics,
                  activeColor: p.income,
                  onChanged: _hasBiometrics
                      ? (val) async {
                          if (val) {
                            final success = await AuthService.instance
                                .authenticateWithBiometrics(
                              reason: 'Verify identity to enable biometrics',
                            );
                            if (success) {
                              await AuthService.instance.setBiometricEnabled(true);
                              setState(() => _isBiometricEnabled = true);
                            }
                          } else {
                            await AuthService.instance.setBiometricEnabled(false);
                            setState(() => _isBiometricEnabled = false);
                          }
                        }
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
