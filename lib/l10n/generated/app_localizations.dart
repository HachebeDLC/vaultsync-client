import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it')
  ];

  /// The title of the application
  ///
  /// In en, this message translates to:
  /// **'VaultSync'**
  String get appTitle;

  /// Description of the sync engine
  ///
  /// In en, this message translates to:
  /// **'Hardware-Accelerated Sync Engine'**
  String get syncEngineDescription;

  /// Title of the settings screen
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @sectionServerAccount.
  ///
  /// In en, this message translates to:
  /// **'Server & Account'**
  String get sectionServerAccount;

  /// No description provided for @serverUrlTitle.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get serverUrlTitle;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountTitle;

  /// No description provided for @notLoggedIn.
  ///
  /// In en, this message translates to:
  /// **'Not logged in'**
  String get notLoggedIn;

  /// No description provided for @logoutButton.
  ///
  /// In en, this message translates to:
  /// **'LOGOUT'**
  String get logoutButton;

  /// No description provided for @sectionAutomation.
  ///
  /// In en, this message translates to:
  /// **'Automation (Beta)'**
  String get sectionAutomation;

  /// No description provided for @syncOnExitTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync on Game Exit'**
  String get syncOnExitTitle;

  /// No description provided for @syncOnExitSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Upload saves automatically when you finish playing'**
  String get syncOnExitSubtitle;

  /// No description provided for @usageAccessRequired.
  ///
  /// In en, this message translates to:
  /// **'Usage Access is required to detect when emulators close.'**
  String get usageAccessRequired;

  /// No description provided for @grantPermissionButton.
  ///
  /// In en, this message translates to:
  /// **'GRANT PERMISSION'**
  String get grantPermissionButton;

  /// No description provided for @periodicSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'Periodic Background Sync'**
  String get periodicSyncTitle;

  /// No description provided for @periodicSyncSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Perform a catch-up sync every 6 hours'**
  String get periodicSyncSubtitle;

  /// No description provided for @viewSyncHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'View Sync History'**
  String get viewSyncHistoryTitle;

  /// No description provided for @viewSyncHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review logs of background sync events'**
  String get viewSyncHistorySubtitle;

  /// No description provided for @conflictStrategyTitle.
  ///
  /// In en, this message translates to:
  /// **'Conflict Strategy'**
  String get conflictStrategyTitle;

  /// No description provided for @conflictStrategySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how to resolve save discrepancies'**
  String get conflictStrategySubtitle;

  /// No description provided for @strategyAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask Every Time'**
  String get strategyAsk;

  /// No description provided for @strategyNewest.
  ///
  /// In en, this message translates to:
  /// **'Always Newest'**
  String get strategyNewest;

  /// No description provided for @strategyLocal.
  ///
  /// In en, this message translates to:
  /// **'Prefer Local'**
  String get strategyLocal;

  /// No description provided for @strategyCloud.
  ///
  /// In en, this message translates to:
  /// **'Prefer Cloud'**
  String get strategyCloud;

  /// No description provided for @sectionHardwareBridge.
  ///
  /// In en, this message translates to:
  /// **'Hardware Bridge'**
  String get sectionHardwareBridge;

  /// No description provided for @useShizukuTitle.
  ///
  /// In en, this message translates to:
  /// **'Use Shizuku Bridge'**
  String get useShizukuTitle;

  /// No description provided for @useShizukuSubtitle.
  ///
  /// In en, this message translates to:
  /// **'High-speed access for Android 14+ /data folders'**
  String get useShizukuSubtitle;

  /// No description provided for @runDiagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Run System Diagnostics'**
  String get runDiagnosticsTitle;

  /// No description provided for @runDiagnosticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Test hardware speed and SAF/Shizuku health'**
  String get runDiagnosticsSubtitle;

  /// No description provided for @sectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get sectionAppearance;

  /// No description provided for @themeModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme Mode'**
  String get themeModeTitle;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @sectionLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get sectionLanguage;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'App Language'**
  String get languageTitle;

  /// No description provided for @sectionDeckyBridge.
  ///
  /// In en, this message translates to:
  /// **'Decky Plugin Bridge'**
  String get sectionDeckyBridge;

  /// No description provided for @bridgeServiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Bridge Service'**
  String get bridgeServiceTitle;

  /// No description provided for @bridgeServiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Serves localhost:5437 for the Decky plugin in Game Mode\nStatus: {status}'**
  String bridgeServiceSubtitle(String status);

  /// No description provided for @statusRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get statusRunning;

  /// No description provided for @statusStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get statusStopped;

  /// No description provided for @statusInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing...'**
  String get statusInstalling;

  /// No description provided for @statusNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get statusNotInstalled;

  /// No description provided for @statusChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking...'**
  String get statusChecking;

  /// No description provided for @installEnableButton.
  ///
  /// In en, this message translates to:
  /// **'Install & Enable'**
  String get installEnableButton;

  /// No description provided for @startButton.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startButton;

  /// No description provided for @uninstallButton.
  ///
  /// In en, this message translates to:
  /// **'Uninstall'**
  String get uninstallButton;

  /// No description provided for @stopButton.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopButton;

  /// No description provided for @openingShizuku.
  ///
  /// In en, this message translates to:
  /// **'Opening Shizuku... Start the service and come back.'**
  String get openingShizuku;

  /// No description provided for @shizukuAuthorized.
  ///
  /// In en, this message translates to:
  /// **'Shizuku authorized!'**
  String get shizukuAuthorized;

  /// No description provided for @actionLogin.
  ///
  /// In en, this message translates to:
  /// **'LOGIN'**
  String get actionLogin;

  /// No description provided for @actionFix.
  ///
  /// In en, this message translates to:
  /// **'FIX'**
  String get actionFix;

  /// No description provided for @actionSettings.
  ///
  /// In en, this message translates to:
  /// **'SETTINGS'**
  String get actionSettings;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'RETRY'**
  String get actionRetry;

  /// No description provided for @actionDismiss.
  ///
  /// In en, this message translates to:
  /// **'DISMISS'**
  String get actionDismiss;

  /// No description provided for @actionSetup.
  ///
  /// In en, this message translates to:
  /// **'SETUP'**
  String get actionSetup;

  /// No description provided for @actionOpenApp.
  ///
  /// In en, this message translates to:
  /// **'OPEN APP'**
  String get actionOpenApp;

  /// No description provided for @actionFixNow.
  ///
  /// In en, this message translates to:
  /// **'FIX NOW'**
  String get actionFixNow;

  /// No description provided for @bridgeSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Recommended: Setup Bridge'**
  String get bridgeSetupTitle;

  /// No description provided for @bridgeSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shizuku is required for full speed on Android {version}'**
  String bridgeSetupSubtitle(int version);

  /// No description provided for @shizukuNotRunningTitle.
  ///
  /// In en, this message translates to:
  /// **'Shizuku is not running'**
  String get shizukuNotRunningTitle;

  /// No description provided for @shizukuNotRunningSubtitle.
  ///
  /// In en, this message translates to:
  /// **'restricted folder access is disabled'**
  String get shizukuNotRunningSubtitle;

  /// No description provided for @shizukuPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Shizuku Permission Required'**
  String get shizukuPermissionTitle;

  /// No description provided for @shizukuPermissionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'authorize VaultSync to continue'**
  String get shizukuPermissionSubtitle;

  /// No description provided for @scanLibraryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Scan Library'**
  String get scanLibraryTooltip;

  /// No description provided for @notificationsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTooltip;

  /// No description provided for @settingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTooltip;

  /// No description provided for @noSystemsConfigured.
  ///
  /// In en, this message translates to:
  /// **'No systems configured yet.'**
  String get noSystemsConfigured;

  /// No description provided for @scanLibraryButton.
  ///
  /// In en, this message translates to:
  /// **'Scan Library'**
  String get scanLibraryButton;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncing;

  /// No description provided for @systemReady.
  ///
  /// In en, this message translates to:
  /// **'System Ready'**
  String get systemReady;

  /// No description provided for @stopSyncButton.
  ///
  /// In en, this message translates to:
  /// **'STOP SYNC'**
  String get stopSyncButton;

  /// No description provided for @waitingForChanges.
  ///
  /// In en, this message translates to:
  /// **'Waiting for changes'**
  String get waitingForChanges;

  /// No description provided for @syncAllButton.
  ///
  /// In en, this message translates to:
  /// **'Sync All'**
  String get syncAllButton;

  /// No description provided for @diagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'System Diagnostics'**
  String get diagnosticsTitle;

  /// No description provided for @runningStressTests.
  ///
  /// In en, this message translates to:
  /// **'Running Stress Tests...'**
  String get runningStressTests;

  /// No description provided for @startDeltaSyncTest.
  ///
  /// In en, this message translates to:
  /// **'Start Delta Sync Test'**
  String get startDeltaSyncTest;

  /// No description provided for @refreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Refresh failed: {error}'**
  String refreshFailed(String error);

  /// No description provided for @statusSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get statusSynced;

  /// No description provided for @statusModified.
  ///
  /// In en, this message translates to:
  /// **'Modified'**
  String get statusModified;

  /// No description provided for @statusLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Local Only'**
  String get statusLocalOnly;

  /// No description provided for @statusRemoteOnly.
  ///
  /// In en, this message translates to:
  /// **'Remote Only'**
  String get statusRemoteOnly;

  /// No description provided for @clickToViewHistory.
  ///
  /// In en, this message translates to:
  /// **'Click to view version history'**
  String get clickToViewHistory;

  /// No description provided for @stateTag.
  ///
  /// In en, this message translates to:
  /// **'STATE'**
  String get stateTag;

  /// No description provided for @versionHistoryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Version History'**
  String get versionHistoryTooltip;

  /// No description provided for @systemManagementTitle.
  ///
  /// In en, this message translates to:
  /// **'{systemId} Management'**
  String systemManagementTitle(String systemId);

  /// No description provided for @syncNowButton.
  ///
  /// In en, this message translates to:
  /// **'SYNC NOW'**
  String get syncNowButton;

  /// No description provided for @syncThisSystemTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sync This System'**
  String get syncThisSystemTooltip;

  /// No description provided for @systemNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'System not configured.'**
  String get systemNotConfigured;

  /// No description provided for @noFilesFound.
  ///
  /// In en, this message translates to:
  /// **'No files found.'**
  String get noFilesFound;

  /// No description provided for @registrationFailed.
  ///
  /// In en, this message translates to:
  /// **'Registration failed'**
  String get registrationFailed;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed'**
  String get loginFailed;

  /// No description provided for @createAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccountTitle;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get loginTitle;

  /// No description provided for @serverSettingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Server Settings'**
  String get serverSettingsTooltip;

  /// No description provided for @usernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @createAccountButton.
  ///
  /// In en, this message translates to:
  /// **'CREATE ACCOUNT'**
  String get createAccountButton;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'LOGIN'**
  String get loginButton;

  /// No description provided for @forgotPasswordButton.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPasswordButton;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign In'**
  String get alreadyHaveAccount;

  /// No description provided for @dontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Register Now'**
  String get dontHaveAccount;

  /// No description provided for @diagnosticReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic Report'**
  String get diagnosticReportTitle;

  /// No description provided for @diagnosticReportDescription.
  ///
  /// In en, this message translates to:
  /// **'The following report will be submitted to GitHub. Sensitive information like emails and full paths have been redacted.'**
  String get diagnosticReportDescription;

  /// No description provided for @reportCopied.
  ///
  /// In en, this message translates to:
  /// **'Report copied to clipboard'**
  String get reportCopied;

  /// No description provided for @copyButton.
  ///
  /// In en, this message translates to:
  /// **'COPY'**
  String get copyButton;

  /// No description provided for @reportToGithubButton.
  ///
  /// In en, this message translates to:
  /// **'REPORT TO GITHUB'**
  String get reportToGithubButton;

  /// No description provided for @sessionEventsTitle.
  ///
  /// In en, this message translates to:
  /// **'Session Events'**
  String get sessionEventsTitle;

  /// No description provided for @reportButton.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportButton;

  /// No description provided for @clearButton.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearButton;

  /// No description provided for @noEventsInSession.
  ///
  /// In en, this message translates to:
  /// **'No events in this session'**
  String get noEventsInSession;

  /// No description provided for @actionFixBridge.
  ///
  /// In en, this message translates to:
  /// **'FIX BRIDGE'**
  String get actionFixBridge;

  /// No description provided for @syncHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync History'**
  String get syncHistoryTitle;

  /// No description provided for @clearHistoryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get clearHistoryTooltip;

  /// No description provided for @noSyncHistoryFound.
  ///
  /// In en, this message translates to:
  /// **'No sync history found.'**
  String get noSyncHistoryFound;

  /// No description provided for @librarySetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Library Setup'**
  String get librarySetupTitle;

  /// No description provided for @noSystemsFound.
  ///
  /// In en, this message translates to:
  /// **'No systems found in that folder.'**
  String get noSystemsFound;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String errorGeneric(String error);

  /// No description provided for @noInstalledEmulatorsFound.
  ///
  /// In en, this message translates to:
  /// **'No installed emulators found for {systemName}.'**
  String noInstalledEmulatorsFound(String systemName);

  /// No description provided for @selectEmulatorFor.
  ///
  /// In en, this message translates to:
  /// **'Select Emulator for {systemName}'**
  String selectEmulatorFor(String systemName);

  /// No description provided for @configureSavePathTitle.
  ///
  /// In en, this message translates to:
  /// **'Configure Save Path'**
  String get configureSavePathTitle;

  /// No description provided for @emulatorLabel.
  ///
  /// In en, this message translates to:
  /// **'Emulator: {emulatorName}'**
  String emulatorLabel(String emulatorName);

  /// No description provided for @saveFolderLabel.
  ///
  /// In en, this message translates to:
  /// **'Save Folder:'**
  String get saveFolderLabel;

  /// No description provided for @cancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// No description provided for @saveButton.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveButton;

  /// No description provided for @finishSetupButton.
  ///
  /// In en, this message translates to:
  /// **'FINISH SETUP'**
  String get finishSetupButton;

  /// No description provided for @selectRomsRoot.
  ///
  /// In en, this message translates to:
  /// **'SELECT ROMS ROOT'**
  String get selectRomsRoot;

  /// No description provided for @baseFolderDescription.
  ///
  /// In en, this message translates to:
  /// **'Base folder containing your game subfolders (e.g. Roms/ps2, Roms/snes).'**
  String get baseFolderDescription;

  /// No description provided for @pathLabel.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get pathLabel;

  /// No description provided for @scanLibraryAction.
  ///
  /// In en, this message translates to:
  /// **'SCAN LIBRARY'**
  String get scanLibraryAction;

  /// No description provided for @noSystemsDetected.
  ///
  /// In en, this message translates to:
  /// **'No systems detected yet.\nSelect your ROMs root and click \"Scan\".'**
  String get noSystemsDetected;

  /// No description provided for @detectedSystems.
  ///
  /// In en, this message translates to:
  /// **'DETECTED SYSTEMS'**
  String get detectedSystems;

  /// No description provided for @noInstalledEmulatorsForDetected.
  ///
  /// In en, this message translates to:
  /// **'No installed emulators found for the detected systems.'**
  String get noInstalledEmulatorsForDetected;

  /// No description provided for @configuredStatus.
  ///
  /// In en, this message translates to:
  /// **'Configured'**
  String get configuredStatus;

  /// No description provided for @needsSetupStatus.
  ///
  /// In en, this message translates to:
  /// **'Needs Setup'**
  String get needsSetupStatus;

  /// No description provided for @deployToDeckyButton.
  ///
  /// In en, this message translates to:
  /// **'Deploy to Decky'**
  String get deployToDeckyButton;

  /// No description provided for @deployToDeckySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Installs the plugin files to Game Mode'**
  String get deployToDeckySubtitle;

  /// No description provided for @pluginDeployedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Decky plugin deployed! Restart Decky or reload plugins to see it.'**
  String get pluginDeployedSuccess;

  /// No description provided for @deployFailed.
  ///
  /// In en, this message translates to:
  /// **'Deployment failed: {error}'**
  String deployFailed(String error);

  /// No description provided for @sectionEcosystem.
  ///
  /// In en, this message translates to:
  /// **'Ecosystem Integration'**
  String get sectionEcosystem;

  /// No description provided for @rommSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'RomM Integration'**
  String get rommSyncTitle;

  /// No description provided for @rommSyncSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Automatically push decrypted saves to your RomM server'**
  String get rommSyncSubtitle;

  /// No description provided for @rommUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'RomM Server URL'**
  String get rommUrlLabel;

  /// No description provided for @rommApiKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'RomM API Key'**
  String get rommApiKeyLabel;

  /// No description provided for @rommUrlHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., https://romm.example.com'**
  String get rommUrlHint;

  /// No description provided for @rommApiKeyHint.
  ///
  /// In en, this message translates to:
  /// **'rmm_...'**
  String get rommApiKeyHint;

  /// No description provided for @rommZkWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Warning'**
  String get rommZkWarningTitle;

  /// No description provided for @rommZkWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Enabling RomM integration requires the server to temporarily decrypt your saves in order to push them. Your saves will leave the end-to-end encrypted vault during this process.\n\nOnly enable this if you trust your VaultSync server.'**
  String get rommZkWarningBody;

  /// No description provided for @rommZkWarningConfirm.
  ///
  /// In en, this message translates to:
  /// **'Enable Anyway'**
  String get rommZkWarningConfirm;

  /// No description provided for @rommZkWarningCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get rommZkWarningCancel;

  /// No description provided for @batteryOptimizationDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep Watching During Games?'**
  String get batteryOptimizationDialogTitle;

  /// No description provided for @batteryOptimizationDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Android sometimes stops VaultSync\'s background watcher while a game is running, so it can miss the exit. Exempting VaultSync from battery optimization lets it resume watching afterward. This is optional.'**
  String get batteryOptimizationDialogBody;

  /// No description provided for @batteryOptimizationDialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get batteryOptimizationDialogConfirm;

  /// No description provided for @batteryOptimizationDialogCancel.
  ///
  /// In en, this message translates to:
  /// **'Not Now'**
  String get batteryOptimizationDialogCancel;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter your account\'s e-mail. We\'ll send you a code to set a new password.'**
  String get forgotPasswordIntro;

  /// No description provided for @sendCodeButton.
  ///
  /// In en, this message translates to:
  /// **'SEND CODE'**
  String get sendCodeButton;

  /// No description provided for @resetCodeSentTo.
  ///
  /// In en, this message translates to:
  /// **'If {email} has an account, a code is on its way. It\'s valid for 15 minutes.'**
  String resetCodeSentTo(String email);

  /// No description provided for @resetCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code from the e-mail'**
  String get resetCodeLabel;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat the new password'**
  String get confirmPasswordLabel;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords don\'t match'**
  String get passwordsDontMatch;

  /// No description provided for @setNewPasswordButton.
  ///
  /// In en, this message translates to:
  /// **'SET NEW PASSWORD'**
  String get setNewPasswordButton;

  /// No description provided for @resendCodeButton.
  ///
  /// In en, this message translates to:
  /// **'Send another code'**
  String get resendCodeButton;

  /// No description provided for @resetCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'The code is wrong or has expired. Ask for a new one.'**
  String get resetCodeInvalid;

  /// No description provided for @resetEmailNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'This server can\'t send e-mail. Ask its administrator to set up SMTP.'**
  String get resetEmailNotConfigured;

  /// No description provided for @appUpdateRequired.
  ///
  /// In en, this message translates to:
  /// **'This account\'s password was reset. Update VaultSync on this device to sign in.'**
  String get appUpdateRequired;

  /// No description provided for @keyRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore your encryption key'**
  String get keyRecoveryTitle;

  /// No description provided for @keyRecoveryIntro.
  ///
  /// In en, this message translates to:
  /// **'Your password was reset, so this device can\'t open your saves yet. Your encryption key is only on your devices: get it from one that\'s still signed in, or use your recovery code.'**
  String get keyRecoveryIntro;

  /// No description provided for @fromOtherDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'From another device'**
  String get fromOtherDeviceTitle;

  /// No description provided for @fromOtherDeviceSteps.
  ///
  /// In en, this message translates to:
  /// **'On a device where VaultSync is still signed in, open Settings → Add a device and type this code:'**
  String get fromOtherDeviceSteps;

  /// No description provided for @waitingForOtherDevice.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the other device…'**
  String get waitingForOtherDevice;

  /// No description provided for @transferCodeMismatch.
  ///
  /// In en, this message translates to:
  /// **'The code typed on the other device didn\'t match. Here\'s a new one.'**
  String get transferCodeMismatch;

  /// No description provided for @useRecoveryCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Use your recovery code'**
  String get useRecoveryCodeTitle;

  /// No description provided for @recoveryCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Recovery code'**
  String get recoveryCodeLabel;

  /// No description provided for @restoreKeyButton.
  ///
  /// In en, this message translates to:
  /// **'RESTORE'**
  String get restoreKeyButton;

  /// No description provided for @recoveryCodeWrong.
  ///
  /// In en, this message translates to:
  /// **'That recovery code doesn\'t match this account.'**
  String get recoveryCodeWrong;

  /// No description provided for @noRecoveryCodeSet.
  ///
  /// In en, this message translates to:
  /// **'This account has no recovery code.'**
  String get noRecoveryCodeSet;

  /// No description provided for @startOverTitle.
  ///
  /// In en, this message translates to:
  /// **'I can\'t get the key'**
  String get startOverTitle;

  /// No description provided for @startOverBody.
  ///
  /// In en, this message translates to:
  /// **'Start over with an empty account. Every save stored on the server is deleted; the saves on your devices stay and are uploaded again.'**
  String get startOverBody;

  /// No description provided for @startOverConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all saves on the server?'**
  String get startOverConfirmTitle;

  /// No description provided for @startOverConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be undone. Saves that are only on the server, and their old versions, are lost.'**
  String get startOverConfirmBody;

  /// No description provided for @startOverButton.
  ///
  /// In en, this message translates to:
  /// **'DELETE AND START OVER'**
  String get startOverButton;

  /// No description provided for @keyRestored.
  ///
  /// In en, this message translates to:
  /// **'Encryption key restored'**
  String get keyRestored;

  /// No description provided for @addDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a device'**
  String get addDeviceTitle;

  /// No description provided for @addDeviceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send your encryption key to a device that can\'t open your saves'**
  String get addDeviceSubtitle;

  /// No description provided for @addDeviceNoRequest.
  ///
  /// In en, this message translates to:
  /// **'No device is waiting. On the new device, sign in and choose \"From another device\".'**
  String get addDeviceNoRequest;

  /// No description provided for @addDeviceWaiting.
  ///
  /// In en, this message translates to:
  /// **'{device} is waiting for your encryption key. Type the code it shows.'**
  String addDeviceWaiting(String device);

  /// No description provided for @aNewDevice.
  ///
  /// In en, this message translates to:
  /// **'A new device'**
  String get aNewDevice;

  /// No description provided for @transferCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code shown on the new device'**
  String get transferCodeLabel;

  /// No description provided for @sendKeyButton.
  ///
  /// In en, this message translates to:
  /// **'SEND KEY'**
  String get sendKeyButton;

  /// No description provided for @keySent.
  ///
  /// In en, this message translates to:
  /// **'Key sent. The new device opens it if the code was right.'**
  String get keySent;

  /// No description provided for @codeMalformed.
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t complete. Check it again.'**
  String get codeMalformed;

  /// No description provided for @checkAgainButton.
  ///
  /// In en, this message translates to:
  /// **'CHECK AGAIN'**
  String get checkAgainButton;

  /// No description provided for @recoveryCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery code'**
  String get recoveryCodeTitle;

  /// No description provided for @recoveryCodeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Gets your saves back if you forget your password'**
  String get recoveryCodeSubtitle;

  /// No description provided for @recoveryCodeIntro.
  ///
  /// In en, this message translates to:
  /// **'Optional. If you forget your password and no other device is signed in, this code is the only way to get your saves back: the server can\'t read them.'**
  String get recoveryCodeIntro;

  /// No description provided for @recoveryCodeIsSet.
  ///
  /// In en, this message translates to:
  /// **'A recovery code is set up.'**
  String get recoveryCodeIsSet;

  /// No description provided for @recoveryCodeNotSet.
  ///
  /// In en, this message translates to:
  /// **'No recovery code is set up.'**
  String get recoveryCodeNotSet;

  /// No description provided for @createRecoveryCodeButton.
  ///
  /// In en, this message translates to:
  /// **'CREATE RECOVERY CODE'**
  String get createRecoveryCodeButton;

  /// No description provided for @replaceRecoveryCodeButton.
  ///
  /// In en, this message translates to:
  /// **'CREATE A NEW CODE'**
  String get replaceRecoveryCodeButton;

  /// No description provided for @removeRecoveryCodeButton.
  ///
  /// In en, this message translates to:
  /// **'Remove recovery code'**
  String get removeRecoveryCodeButton;

  /// No description provided for @recoveryCodeShowOnce.
  ///
  /// In en, this message translates to:
  /// **'Write it down or keep it in a password manager. It won\'t be shown again, and the old code (if any) stops working.'**
  String get recoveryCodeShowOnce;

  /// No description provided for @recoveryCodeSavedCheckbox.
  ///
  /// In en, this message translates to:
  /// **'I\'ve saved it somewhere safe'**
  String get recoveryCodeSavedCheckbox;

  /// No description provided for @recoveryCodeDone.
  ///
  /// In en, this message translates to:
  /// **'Recovery code saved'**
  String get recoveryCodeDone;

  /// No description provided for @doneButton.
  ///
  /// In en, this message translates to:
  /// **'DONE'**
  String get doneButton;

  /// No description provided for @skipButton.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipButton;

  /// No description provided for @codeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get codeCopied;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'es', 'fr', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
