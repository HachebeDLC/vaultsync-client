// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'VaultSync';

  @override
  String get syncEngineDescription => 'Hardware-Accelerated Sync Engine';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get sectionServerAccount => 'Server & Account';

  @override
  String get serverUrlTitle => 'Server URL';

  @override
  String get notSet => 'Not set';

  @override
  String get accountTitle => 'Account';

  @override
  String get notLoggedIn => 'Not logged in';

  @override
  String get logoutButton => 'LOGOUT';

  @override
  String get sectionAutomation => 'Automation (Beta)';

  @override
  String get syncOnExitTitle => 'Sync on Game Exit';

  @override
  String get syncOnExitSubtitle =>
      'Upload saves automatically when you finish playing';

  @override
  String get usageAccessRequired =>
      'Usage Access is required to detect when emulators close.';

  @override
  String get grantPermissionButton => 'GRANT PERMISSION';

  @override
  String get periodicSyncTitle => 'Periodic Background Sync';

  @override
  String get periodicSyncSubtitle => 'Perform a catch-up sync every 6 hours';

  @override
  String get viewSyncHistoryTitle => 'View Sync History';

  @override
  String get viewSyncHistorySubtitle => 'Review logs of background sync events';

  @override
  String get conflictStrategyTitle => 'Conflict Strategy';

  @override
  String get conflictStrategySubtitle =>
      'Choose how to resolve save discrepancies';

  @override
  String get strategyAsk => 'Ask Every Time';

  @override
  String get strategyNewest => 'Always Newest';

  @override
  String get strategyLocal => 'Prefer Local';

  @override
  String get strategyCloud => 'Prefer Cloud';

  @override
  String get sectionHardwareBridge => 'Hardware Bridge';

  @override
  String get useShizukuTitle => 'Use Shizuku Bridge';

  @override
  String get useShizukuSubtitle =>
      'High-speed access for Android 14+ /data folders';

  @override
  String get runDiagnosticsTitle => 'Run System Diagnostics';

  @override
  String get runDiagnosticsSubtitle =>
      'Test hardware speed and SAF/Shizuku health';

  @override
  String get sectionAppearance => 'Appearance';

  @override
  String get themeModeTitle => 'Theme Mode';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get sectionLanguage => 'Language';

  @override
  String get languageTitle => 'App Language';

  @override
  String get sectionDeckyBridge => 'Decky Plugin Bridge';

  @override
  String get bridgeServiceTitle => 'Bridge Service';

  @override
  String bridgeServiceSubtitle(String status) {
    return 'Serves localhost:5437 for the Decky plugin in Game Mode\nStatus: $status';
  }

  @override
  String get statusRunning => 'Running';

  @override
  String get statusStopped => 'Stopped';

  @override
  String get statusInstalling => 'Installing...';

  @override
  String get statusNotInstalled => 'Not installed';

  @override
  String get statusChecking => 'Checking...';

  @override
  String get installEnableButton => 'Install & Enable';

  @override
  String get startButton => 'Start';

  @override
  String get uninstallButton => 'Uninstall';

  @override
  String get stopButton => 'Stop';

  @override
  String get openingShizuku =>
      'Opening Shizuku... Start the service and come back.';

  @override
  String get shizukuAuthorized => 'Shizuku authorized!';

  @override
  String get actionLogin => 'LOGIN';

  @override
  String get actionFix => 'FIX';

  @override
  String get actionSettings => 'SETTINGS';

  @override
  String get actionRetry => 'RETRY';

  @override
  String get actionDismiss => 'DISMISS';

  @override
  String get actionSetup => 'SETUP';

  @override
  String get actionOpenApp => 'OPEN APP';

  @override
  String get actionFixNow => 'FIX NOW';

  @override
  String get bridgeSetupTitle => 'Recommended: Setup Bridge';

  @override
  String bridgeSetupSubtitle(int version) {
    return 'Shizuku is required for full speed on Android $version';
  }

  @override
  String get shizukuNotRunningTitle => 'Shizuku is not running';

  @override
  String get shizukuNotRunningSubtitle =>
      'restricted folder access is disabled';

  @override
  String get shizukuPermissionTitle => 'Shizuku Permission Required';

  @override
  String get shizukuPermissionSubtitle => 'authorize VaultSync to continue';

  @override
  String get scanLibraryTooltip => 'Scan Library';

  @override
  String get notificationsTooltip => 'Notifications';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get noSystemsConfigured => 'No systems configured yet.';

  @override
  String get scanLibraryButton => 'Scan Library';

  @override
  String get syncing => 'Syncing...';

  @override
  String get systemReady => 'System Ready';

  @override
  String get stopSyncButton => 'STOP SYNC';

  @override
  String get waitingForChanges => 'Waiting for changes';

  @override
  String get syncAllButton => 'Sync All';

  @override
  String get diagnosticsTitle => 'System Diagnostics';

  @override
  String get runningStressTests => 'Running Stress Tests...';

  @override
  String get startDeltaSyncTest => 'Start Delta Sync Test';

  @override
  String refreshFailed(String error) {
    return 'Refresh failed: $error';
  }

  @override
  String get statusSynced => 'Synced';

  @override
  String get statusModified => 'Modified';

  @override
  String get statusLocalOnly => 'Local Only';

  @override
  String get statusRemoteOnly => 'Remote Only';

  @override
  String get clickToViewHistory => 'Click to view version history';

  @override
  String get stateTag => 'STATE';

  @override
  String get versionHistoryTooltip => 'Version History';

  @override
  String systemManagementTitle(String systemId) {
    return '$systemId Management';
  }

  @override
  String get syncNowButton => 'SYNC NOW';

  @override
  String get syncThisSystemTooltip => 'Sync This System';

  @override
  String get systemNotConfigured => 'System not configured.';

  @override
  String get noFilesFound => 'No files found.';

  @override
  String get registrationFailed => 'Registration failed';

  @override
  String get loginFailed => 'Login failed';

  @override
  String get createAccountTitle => 'Create Account';

  @override
  String get loginTitle => 'Login';

  @override
  String get serverSettingsTooltip => 'Server Settings';

  @override
  String get usernameLabel => 'Username';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get createAccountButton => 'CREATE ACCOUNT';

  @override
  String get loginButton => 'LOGIN';

  @override
  String get forgotPasswordButton => 'Forgot Password?';

  @override
  String get alreadyHaveAccount => 'Already have an account? Sign In';

  @override
  String get dontHaveAccount => 'Don\'t have an account? Register Now';

  @override
  String get diagnosticReportTitle => 'Diagnostic Report';

  @override
  String get diagnosticReportDescription =>
      'The following report will be submitted to GitHub. Sensitive information like emails and full paths have been redacted.';

  @override
  String get reportCopied => 'Report copied to clipboard';

  @override
  String get copyButton => 'COPY';

  @override
  String get reportToGithubButton => 'REPORT TO GITHUB';

  @override
  String get sessionEventsTitle => 'Session Events';

  @override
  String get reportButton => 'Report';

  @override
  String get clearButton => 'Clear';

  @override
  String get noEventsInSession => 'No events in this session';

  @override
  String get actionFixBridge => 'FIX BRIDGE';

  @override
  String get syncHistoryTitle => 'Sync History';

  @override
  String get clearHistoryTooltip => 'Clear History';

  @override
  String get noSyncHistoryFound => 'No sync history found.';

  @override
  String get librarySetupTitle => 'Library Setup';

  @override
  String get noSystemsFound => 'No systems found in that folder.';

  @override
  String errorGeneric(String error) {
    return 'Error: $error';
  }

  @override
  String noInstalledEmulatorsFound(String systemName) {
    return 'No installed emulators found for $systemName.';
  }

  @override
  String selectEmulatorFor(String systemName) {
    return 'Select Emulator for $systemName';
  }

  @override
  String get configureSavePathTitle => 'Configure Save Path';

  @override
  String emulatorLabel(String emulatorName) {
    return 'Emulator: $emulatorName';
  }

  @override
  String get saveFolderLabel => 'Save Folder:';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get saveButton => 'Save';

  @override
  String get finishSetupButton => 'FINISH SETUP';

  @override
  String get selectRomsRoot => 'SELECT ROMS ROOT';

  @override
  String get baseFolderDescription =>
      'Base folder containing your game subfolders (e.g. Roms/ps2, Roms/snes).';

  @override
  String get pathLabel => 'Path';

  @override
  String get scanLibraryAction => 'SCAN LIBRARY';

  @override
  String get noSystemsDetected =>
      'No systems detected yet.\nSelect your ROMs root and click \"Scan\".';

  @override
  String get detectedSystems => 'DETECTED SYSTEMS';

  @override
  String get noInstalledEmulatorsForDetected =>
      'No installed emulators found for the detected systems.';

  @override
  String get configuredStatus => 'Configured';

  @override
  String get needsSetupStatus => 'Needs Setup';

  @override
  String get deployToDeckyButton => 'Deploy to Decky';

  @override
  String get deployToDeckySubtitle => 'Installs the plugin files to Game Mode';

  @override
  String get pluginDeployedSuccess =>
      'Decky plugin deployed! Restart Decky or reload plugins to see it.';

  @override
  String deployFailed(String error) {
    return 'Deployment failed: $error';
  }

  @override
  String get sectionEcosystem => 'Ecosystem Integration';

  @override
  String get rommSyncTitle => 'RomM Integration';

  @override
  String get rommSyncSubtitle =>
      'Automatically push decrypted saves to your RomM server';

  @override
  String get rommUrlLabel => 'RomM Server URL';

  @override
  String get rommApiKeyLabel => 'RomM API Key';

  @override
  String get rommUrlHint => 'e.g., https://romm.example.com';

  @override
  String get rommApiKeyHint => 'rmm_...';

  @override
  String get rommZkWarningTitle => 'Privacy Warning';

  @override
  String get rommZkWarningBody =>
      'Enabling RomM integration requires the server to temporarily decrypt your saves in order to push them. Your saves will leave the end-to-end encrypted vault during this process.\n\nOnly enable this if you trust your VaultSync server.';

  @override
  String get rommZkWarningConfirm => 'Enable Anyway';

  @override
  String get rommZkWarningCancel => 'Cancel';

  @override
  String get batteryOptimizationDialogTitle => 'Keep Watching During Games?';

  @override
  String get batteryOptimizationDialogBody =>
      'Android sometimes stops VaultSync\'s background watcher while a game is running, so it can miss the exit. Exempting VaultSync from battery optimization lets it resume watching afterward. This is optional.';

  @override
  String get batteryOptimizationDialogConfirm => 'Allow';

  @override
  String get batteryOptimizationDialogCancel => 'Not Now';

  @override
  String get forgotPasswordTitle => 'Reset password';

  @override
  String get forgotPasswordIntro =>
      'Enter your account\'s e-mail. We\'ll send you a code to set a new password.';

  @override
  String get sendCodeButton => 'SEND CODE';

  @override
  String resetCodeSentTo(String email) {
    return 'If $email has an account, a code is on its way. It\'s valid for 15 minutes.';
  }

  @override
  String get resetCodeLabel => 'Code from the e-mail';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get confirmPasswordLabel => 'Repeat the new password';

  @override
  String get passwordsDontMatch => 'The passwords don\'t match';

  @override
  String get setNewPasswordButton => 'SET NEW PASSWORD';

  @override
  String get resendCodeButton => 'Send another code';

  @override
  String get resetCodeInvalid =>
      'The code is wrong or has expired. Ask for a new one.';

  @override
  String get resetEmailNotConfigured =>
      'This server can\'t send e-mail. Ask its administrator to set up SMTP.';

  @override
  String get appUpdateRequired =>
      'This account\'s password was reset. Update VaultSync on this device to sign in.';

  @override
  String get keyRecoveryTitle => 'Restore your encryption key';

  @override
  String get keyRecoveryIntro =>
      'Your password was reset, so this device can\'t open your saves yet. Your encryption key is only on your devices: get it from one that\'s still signed in, or use your recovery code.';

  @override
  String get fromOtherDeviceTitle => 'From another device';

  @override
  String get fromOtherDeviceSteps =>
      'On a device where VaultSync is still signed in, open Settings → Add a device and type this code:';

  @override
  String get waitingForOtherDevice => 'Waiting for the other device…';

  @override
  String get transferCodeMismatch =>
      'The code typed on the other device didn\'t match. Here\'s a new one.';

  @override
  String get useRecoveryCodeTitle => 'Use your recovery code';

  @override
  String get recoveryCodeLabel => 'Recovery code';

  @override
  String get restoreKeyButton => 'RESTORE';

  @override
  String get recoveryCodeWrong =>
      'That recovery code doesn\'t match this account.';

  @override
  String get noRecoveryCodeSet => 'This account has no recovery code.';

  @override
  String get startOverTitle => 'I can\'t get the key';

  @override
  String get startOverBody =>
      'Start over with an empty account. Every save stored on the server is deleted; the saves on your devices stay and are uploaded again.';

  @override
  String get startOverConfirmTitle => 'Delete all saves on the server?';

  @override
  String get startOverConfirmBody =>
      'This can\'t be undone. Saves that are only on the server, and their old versions, are lost.';

  @override
  String get startOverButton => 'DELETE AND START OVER';

  @override
  String get keyRestored => 'Encryption key restored';

  @override
  String get addDeviceTitle => 'Add a device';

  @override
  String get addDeviceSubtitle =>
      'Send your encryption key to a device that can\'t open your saves';

  @override
  String get addDeviceNoRequest =>
      'No device is waiting. On the new device, sign in and choose \"From another device\".';

  @override
  String addDeviceWaiting(String device) {
    return '$device is waiting for your encryption key. Type the code it shows.';
  }

  @override
  String get aNewDevice => 'A new device';

  @override
  String get transferCodeLabel => 'Code shown on the new device';

  @override
  String get sendKeyButton => 'SEND KEY';

  @override
  String get keySent =>
      'Key sent. The new device opens it if the code was right.';

  @override
  String get codeMalformed => 'That code isn\'t complete. Check it again.';

  @override
  String get checkAgainButton => 'CHECK AGAIN';

  @override
  String get recoveryCodeTitle => 'Recovery code';

  @override
  String get recoveryCodeSubtitle =>
      'Gets your saves back if you forget your password';

  @override
  String get recoveryCodeIntro =>
      'Optional. If you forget your password and no other device is signed in, this code is the only way to get your saves back: the server can\'t read them.';

  @override
  String get recoveryCodeIsSet => 'A recovery code is set up.';

  @override
  String get recoveryCodeNotSet => 'No recovery code is set up.';

  @override
  String get createRecoveryCodeButton => 'CREATE RECOVERY CODE';

  @override
  String get replaceRecoveryCodeButton => 'CREATE A NEW CODE';

  @override
  String get removeRecoveryCodeButton => 'Remove recovery code';

  @override
  String get recoveryCodeShowOnce =>
      'Write it down or keep it in a password manager. It won\'t be shown again, and the old code (if any) stops working.';

  @override
  String get recoveryCodeSavedCheckbox => 'I\'ve saved it somewhere safe';

  @override
  String get recoveryCodeDone => 'Recovery code saved';

  @override
  String get doneButton => 'DONE';

  @override
  String get skipButton => 'Skip';

  @override
  String get codeCopied => 'Code copied';
}
