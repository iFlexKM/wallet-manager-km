class AppConstants {
  static const String appName = 'Wallet Manager';
  static const String currentVersion = '1.5.0';
  static const int currentVersionCode = 11;

  // GitHub OTA In-App Update & Support Configuration
  static const String githubOwner = 'iFlexKM';
  static const String githubRepo = 'wallet-manager-km';
  static const String githubLatestReleaseUrl =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';
  static const String githubIssuesUrl =
      'https://github.com/$githubOwner/$githubRepo/issues';
  static const String websiteUrl = 'https://walletmanager.pages.dev';
  static const String supportEmail = 'aboutkm.in@gmail.com';

  // Database (preserves compatibility for existing users' local SQLite files)
  static const String databaseName = 'money_manager_km.db';
  static const int databaseVersion = 4;

  // Google Drive AppData
  static const String googleDriveBackupArchiveFileName = 'money_manager_backup.wmbak';
  static const String googleDriveBackupFileName = 'money_manager_backup.sqlite';
  static const String googleDriveBackupFolder = 'appDataFolder';

  // Backup Archive Format
  static const int backupFormatVersion = 1;
  static const String backupExtension = 'wmbak';

  // Default Preferences Keys
  static const String prefCurrencySymbol = 'pref_currency_symbol';
  static const String prefPasscodeEnabled = 'pref_passcode_enabled';
  static const String prefBiometricEnabled = 'pref_biometric_enabled';
  static const String prefAutoSyncEnabled = 'pref_auto_sync_enabled';
  static const String prefAutoSyncFrequency = 'pref_auto_sync_frequency'; // 'daily' or 'weekly'
  static const String prefLastSyncTime = 'pref_last_sync_time';
  static const String prefIsDarkMode = 'pref_is_dark_mode';
  static const String prefThemeMode = 'pref_theme_mode'; // 'system', 'light', 'dark'
  static const String prefReminderEnabled = 'pref_reminder_enabled';
  static const String prefReminderHour = 'pref_reminder_hour';
  static const String prefReminderMinute = 'pref_reminder_minute';
  static const String prefOnboardingCompleted = 'pref_onboarding_completed';
  static const String prefAuthSkippedOffline = 'pref_auth_skipped_offline';
}
