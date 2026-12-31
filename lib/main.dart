import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/app_constants.dart';
import 'core/database/app_database.dart';
import 'core/providers/theme_provider.dart';
import 'core/services/auth_service.dart';
import 'core/services/google_drive_service.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/currency_formatter.dart';
import 'features/auth/services/firebase_auth_service.dart';
import 'features/recurring/providers/recurring_provider.dart';
import 'features/security/screens/passcode_lock_screen.dart';
import 'features/security/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Preload theme mode & currency preference before first frame to avoid flicker
  await ThemeModeNotifier.loadFromPrefs();
  try {
    final prefs = await SharedPreferences.getInstance();
    final savedCurrency = prefs.getString(AppConstants.prefCurrencySymbol);
    if (savedCurrency != null && savedCurrency.isNotEmpty) {
      CurrencyFormatter.defaultSymbol = savedCurrency;
    }
  } catch (_) {}

  // Initialize Firebase safely (app continues offline if unavailable)
  try {
    await Firebase.initializeApp();
    FirebaseAuthService.isFirebaseReady = true;
  } catch (e) {
    FirebaseAuthService.isFirebaseReady = false;
    debugPrint('Firebase initialization skipped: $e');
  }

  // Initialize SQLite database (runs safe v4 migration when upgrading)
  await AppDatabase.instance.database;

  // Initialize Google Drive silent sign-in
  await GoogleDriveBackupService.instance.init();

  // Initialize NotificationService & daily reminder
  await NotificationService.instance.init();

  runApp(
    const ProviderScope(
      child: WalletManagerApp(),
    ),
  );
}

class WalletManagerApp extends ConsumerStatefulWidget {
  const WalletManagerApp({super.key});

  @override
  ConsumerState<WalletManagerApp> createState() => _WalletManagerAppState();
}

class _WalletManagerAppState extends ConsumerState<WalletManagerApp>
    with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  bool _wasPaused = false;
  bool _isLockScreenVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _processRecurringAutoLogs();
    });
  }

  Future<void> _processRecurringAutoLogs() async {
    try {
      await ref.read(recurringProvider.notifier).processDueAutoLogs();
    } catch (e) {
      debugPrint('Recurring auto-log skipped: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _wasPaused = true;
    } else if (state == AppLifecycleState.resumed) {
      _processRecurringAutoLogs();
      if (_wasPaused) {
        _wasPaused = false;
        _lockIfRequired();
      }
    }
  }

  Future<void> _lockIfRequired() async {
    if (_isLockScreenVisible) return;

    final passcodeEnabled = await AuthService.instance.isPasscodeEnabled();
    final hasPin = await AuthService.instance.hasPin();
    final biometricEnabled = await AuthService.instance.isBiometricEnabled();
    final hasBio = await AuthService.instance.isBiometricAvailable();

    final requiresLock =
        (passcodeEnabled && hasPin) || (biometricEnabled && hasBio);
    if (!requiresLock) return;

    final nav = _navigatorKey.currentState;
    if (nav == null) return;

    _isLockScreenVisible = true;
    nav.push(
      PageRouteBuilder(
        opaque: true,
        pageBuilder: (ctx, _, __) => PopScope(
          canPop: false,
          child: PasscodeLockScreen(
            onUnlocked: () {
              _isLockScreenVisible = false;
              if (ctx.mounted && Navigator.of(ctx).canPop()) {
                Navigator.of(ctx).pop();
              }
            },
          ),
        ),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 200),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themePref = ref.watch(themeModeProvider);
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final effectiveBrightness = themePref == AppThemePreference.system
        ? platformBrightness
        : (themePref == AppThemePreference.dark
            ? Brightness.dark
            : Brightness.light);

    SystemChrome.setSystemUIOverlayStyle(
      AppTheme.overlayStyleFor(effectiveBrightness),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyleFor(effectiveBrightness),
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'Wallet Manager',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themePref.themeMode,
        home: const SplashScreen(),
      ),
    );
  }
}
