// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'VaultSync';

  @override
  String get syncEngineDescription =>
      'Moteur de synchronisation accéléré par le matériel';

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get sectionServerAccount => 'Serveur et Compte';

  @override
  String get serverUrlTitle => 'URL du serveur';

  @override
  String get notSet => 'Non défini';

  @override
  String get accountTitle => 'Compte';

  @override
  String get notLoggedIn => 'Pas connecté';

  @override
  String get logoutButton => 'DÉCONNEXION';

  @override
  String get sectionAutomation => 'Automatisation (Bêta)';

  @override
  String get syncOnExitTitle => 'Sync à la sortie du jeu';

  @override
  String get syncOnExitSubtitle =>
      'Télécharger les sauvegardes automatiquement à la fin du jeu';

  @override
  String get usageAccessRequired =>
      'L\'accès à l\'utilisation est requis pour détecter la fermeture des émulateurs.';

  @override
  String get grantPermissionButton => 'ACCORDER LA PERMISSION';

  @override
  String get periodicSyncTitle => 'Sync périodique en arrière-plan';

  @override
  String get periodicSyncSubtitle =>
      'Effectuer une synchronisation de rattrapage toutes les 6 heures';

  @override
  String get viewSyncHistoryTitle => 'Voir l\'historique de synchronisation';

  @override
  String get viewSyncHistorySubtitle =>
      'Consulter les journaux des événements de synchronisation';

  @override
  String get conflictStrategyTitle => 'Stratégie de conflit';

  @override
  String get conflictStrategySubtitle =>
      'Choisir comment résoudre les écarts de sauvegarde';

  @override
  String get strategyAsk => 'Demander à chaque fois';

  @override
  String get strategyNewest => 'Toujours le plus récent';

  @override
  String get strategyLocal => 'Préférer local';

  @override
  String get strategyCloud => 'Préférer le cloud';

  @override
  String get sectionHardwareBridge => 'Pont matériel';

  @override
  String get useShizukuTitle => 'Utiliser le pont Shizuku';

  @override
  String get useShizukuSubtitle =>
      'Accès haute vitesse pour les dossiers /data sur Android 14+';

  @override
  String get runDiagnosticsTitle => 'Lancer les diagnostics système';

  @override
  String get runDiagnosticsSubtitle =>
      'Tester la vitesse du matériel et la santé de SAF/Shizuku';

  @override
  String get sectionAppearance => 'Apparence';

  @override
  String get themeModeTitle => 'Mode de thème';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get sectionLanguage => 'Langue';

  @override
  String get languageTitle => 'Langue de l\'application';

  @override
  String get sectionDeckyBridge => 'Pont du plugin Decky';

  @override
  String get bridgeServiceTitle => 'Service de pont';

  @override
  String bridgeServiceSubtitle(String status) {
    return 'Sert localhost:5437 pour le plugin Decky en mode Jeu\nStatut: $status';
  }

  @override
  String get statusRunning => 'En cours';

  @override
  String get statusStopped => 'Arrêté';

  @override
  String get statusInstalling => 'Installation...';

  @override
  String get statusNotInstalled => 'Non installé';

  @override
  String get statusChecking => 'Vérification...';

  @override
  String get installEnableButton => 'Installer et activer';

  @override
  String get startButton => 'Démarrer';

  @override
  String get uninstallButton => 'Désinstaller';

  @override
  String get stopButton => 'Arrêter';

  @override
  String get openingShizuku =>
      'Ouverture de Shizuku... Démarrez le service et revenez.';

  @override
  String get shizukuAuthorized => 'Shizuku autorisé !';

  @override
  String get actionLogin => 'CONNEXION';

  @override
  String get actionFix => 'RÉPARER';

  @override
  String get actionSettings => 'PARAMÈTRES';

  @override
  String get actionRetry => 'RÉESSAYER';

  @override
  String get actionDismiss => 'IGNORER';

  @override
  String get actionSetup => 'CONFIGURER';

  @override
  String get actionOpenApp => 'OUVRIR L\'APP';

  @override
  String get actionFixNow => 'RÉPARER MAINTENANT';

  @override
  String get bridgeSetupTitle => 'Recommandé : Configurer le pont';

  @override
  String bridgeSetupSubtitle(int version) {
    return 'Shizuku est requis pour la vitesse maximale sur Android $version';
  }

  @override
  String get shizukuNotRunningTitle => 'Shizuku ne tourne pas';

  @override
  String get shizukuNotRunningSubtitle =>
      'l\'accès aux dossiers restreints est désactivé';

  @override
  String get shizukuPermissionTitle => 'Permission Shizuku requise';

  @override
  String get shizukuPermissionSubtitle => 'autorisez VaultSync pour continuer';

  @override
  String get scanLibraryTooltip => 'Scanner la bibliothèque';

  @override
  String get notificationsTooltip => 'Notifications';

  @override
  String get settingsTooltip => 'Paramètres';

  @override
  String get noSystemsConfigured => 'Aucun système configuré pour le moment.';

  @override
  String get scanLibraryButton => 'Scanner la bibliothèque';

  @override
  String get syncing => 'Synchronisation...';

  @override
  String get systemReady => 'Système prêt';

  @override
  String get stopSyncButton => 'ARRÊTER LA SYNC';

  @override
  String get waitingForChanges => 'En attente de changements';

  @override
  String get syncAllButton => 'Tout synchroniser';

  @override
  String get diagnosticsTitle => 'Diagnostics système';

  @override
  String get runningStressTests => 'Tests de stress en cours...';

  @override
  String get startDeltaSyncTest => 'Démarrer le test de sync delta';

  @override
  String refreshFailed(String error) {
    return 'Échec de l\'actualisation : $error';
  }

  @override
  String get statusSynced => 'Synchronisé';

  @override
  String get statusModified => 'Modifié';

  @override
  String get statusLocalOnly => 'Local uniquement';

  @override
  String get statusRemoteOnly => 'Distant uniquement';

  @override
  String get clickToViewHistory =>
      'Cliquez pour voir l\'historique des versions';

  @override
  String get stateTag => 'ÉTAT';

  @override
  String get versionHistoryTooltip => 'Historique des versions';

  @override
  String systemManagementTitle(String systemId) {
    return 'Gestion de $systemId';
  }

  @override
  String get syncNowButton => 'SYNC MAINTENANT';

  @override
  String get syncThisSystemTooltip => 'Synchroniser ce système';

  @override
  String get systemNotConfigured => 'Système non configuré.';

  @override
  String get noFilesFound => 'Aucun fichier trouvé.';

  @override
  String get registrationFailed => 'Échec de l\'inscription';

  @override
  String get loginFailed => 'Échec de la connexion';

  @override
  String get createAccountTitle => 'Créer un compte';

  @override
  String get loginTitle => 'Connexion';

  @override
  String get serverSettingsTooltip => 'Paramètres du serveur';

  @override
  String get usernameLabel => 'Nom d\'utilisateur';

  @override
  String get emailLabel => 'E-mail';

  @override
  String get passwordLabel => 'Mot de passe';

  @override
  String get createAccountButton => 'CRÉER UN COMPTE';

  @override
  String get loginButton => 'CONNEXION';

  @override
  String get forgotPasswordButton => 'Mot de passe oublié ?';

  @override
  String get alreadyHaveAccount => 'Déjà un compte ? Se connecter';

  @override
  String get dontHaveAccount => 'Pas de compte ? S\'inscrire maintenant';

  @override
  String get diagnosticReportTitle => 'Rapport de diagnostic';

  @override
  String get diagnosticReportDescription =>
      'Le rapport suivant sera soumis à GitHub. Les informations sensibles comme les e-mails et les chemins complets ont été rédigées.';

  @override
  String get reportCopied => 'Rapport copié dans le presse-papiers';

  @override
  String get copyButton => 'COPIER';

  @override
  String get reportToGithubButton => 'SIGNALER SUR GITHUB';

  @override
  String get sessionEventsTitle => 'Événements de session';

  @override
  String get reportButton => 'Signaler';

  @override
  String get clearButton => 'Effacer';

  @override
  String get noEventsInSession => 'Aucun événement dans cette session';

  @override
  String get actionFixBridge => 'RÉPARER LE PONT';

  @override
  String get syncHistoryTitle => 'Historique de synchronisation';

  @override
  String get clearHistoryTooltip => 'Effacer l\'historique';

  @override
  String get noSyncHistoryFound =>
      'Aucun historique de synchronisation trouvé.';

  @override
  String get librarySetupTitle => 'Configuration de la bibliothèque';

  @override
  String get noSystemsFound => 'Aucun système trouvé dans ce dossier.';

  @override
  String errorGeneric(String error) {
    return 'Erreur : $error';
  }

  @override
  String noInstalledEmulatorsFound(String systemName) {
    return 'Aucun émulateur installé trouvé pour $systemName.';
  }

  @override
  String selectEmulatorFor(String systemName) {
    return 'Sélectionner l\'émulateur pour $systemName';
  }

  @override
  String get configureSavePathTitle => 'Configurer le chemin de sauvegarde';

  @override
  String emulatorLabel(String emulatorName) {
    return 'Émulateur : $emulatorName';
  }

  @override
  String get saveFolderLabel => 'Dossier de sauvegarde :';

  @override
  String get cancelButton => 'Annuler';

  @override
  String get saveButton => 'Enregistrer';

  @override
  String get finishSetupButton => 'TERMINER LA CONFIGURATION';

  @override
  String get selectRomsRoot => 'SÉLECTIONNER LA RACINE DES ROMS';

  @override
  String get baseFolderDescription =>
      'Dossier de base contenant vos sous-dossiers de jeux (ex. Roms/ps2, Roms/snes).';

  @override
  String get pathLabel => 'Chemin';

  @override
  String get scanLibraryAction => 'SCANNER LA BIBLIOTHÈQUE';

  @override
  String get noSystemsDetected =>
      'Aucun système détecté pour l\'instant.\nSélectionnez votre racine ROMs et cliquez sur « Scanner ».';

  @override
  String get detectedSystems => 'SYSTÈMES DÉTECTÉS';

  @override
  String get noInstalledEmulatorsForDetected =>
      'Aucun émulateur installé trouvé pour les systèmes détectés.';

  @override
  String get configuredStatus => 'Configuré';

  @override
  String get needsSetupStatus => 'Configuration Requise';

  @override
  String get deployToDeckyButton => 'Installer sur Decky';

  @override
  String get deployToDeckySubtitle =>
      'Installe les fichiers du plugin dans le mode Jeu';

  @override
  String get pluginDeployedSuccess =>
      'Plugin Decky déployé ! Redémarrez Decky ou rechargez les plugins pour le voir.';

  @override
  String deployFailed(String error) {
    return 'Échec du déploiement : $error';
  }

  @override
  String get sectionEcosystem => 'Intégration Écosystème';

  @override
  String get rommSyncTitle => 'Intégration RomM';

  @override
  String get rommSyncSubtitle =>
      'Pousser automatiquement vos sauvegardes déchiffrées vers votre serveur RomM';

  @override
  String get rommUrlLabel => 'URL du serveur RomM';

  @override
  String get rommApiKeyLabel => 'Clé API RomM';

  @override
  String get rommUrlHint => 'ex., https://romm.exemple.com';

  @override
  String get rommApiKeyHint => 'rmm_...';

  @override
  String get rommZkWarningTitle => 'Avertissement de confidentialité';

  @override
  String get rommZkWarningBody =>
      'L\'activation de l\'intégration RomM nécessite que le serveur déchiffre temporairement vos sauvegardes pour les transférer. Pendant ce processus, vos sauvegardes quittent le coffre chiffré de bout en bout.\n\nN\'activez ceci que si vous faites confiance à votre serveur VaultSync.';

  @override
  String get rommZkWarningConfirm => 'Activer quand même';

  @override
  String get rommZkWarningCancel => 'Annuler';

  @override
  String get batteryOptimizationDialogTitle =>
      'Continuer la surveillance pendant les jeux ?';

  @override
  String get batteryOptimizationDialogBody =>
      'Android arrête parfois le service de surveillance de VaultSync pendant qu\'un jeu est en cours, ce qui peut faire manquer la fermeture. Exempter VaultSync de l\'optimisation de la batterie lui permet de reprendre la surveillance ensuite. Ceci est facultatif.';

  @override
  String get batteryOptimizationDialogConfirm => 'Autoriser';

  @override
  String get batteryOptimizationDialogCancel => 'Pas maintenant';

  @override
  String get forgotPasswordTitle => 'Réinitialiser le mot de passe';

  @override
  String get forgotPasswordIntro =>
      'Saisis l\'e-mail de ton compte. Nous t\'enverrons un code pour définir un nouveau mot de passe.';

  @override
  String get sendCodeButton => 'ENVOYER LE CODE';

  @override
  String resetCodeSentTo(String email) {
    return 'Si $email a un compte, un code est en route. Il est valable 15 minutes.';
  }

  @override
  String get resetCodeLabel => 'Code reçu par e-mail';

  @override
  String get newPasswordLabel => 'Nouveau mot de passe';

  @override
  String get confirmPasswordLabel => 'Répète le nouveau mot de passe';

  @override
  String get passwordsDontMatch => 'Les mots de passe ne correspondent pas';

  @override
  String get setNewPasswordButton => 'DÉFINIR LE MOT DE PASSE';

  @override
  String get resendCodeButton => 'Envoyer un autre code';

  @override
  String get resetCodeInvalid =>
      'Le code est faux ou a expiré. Demandes-en un nouveau.';

  @override
  String get resetEmailNotConfigured =>
      'Ce serveur ne peut pas envoyer d\'e-mails. Demande à son administrateur de configurer SMTP.';

  @override
  String get appUpdateRequired =>
      'Le mot de passe de ce compte a été réinitialisé. Mets à jour VaultSync sur cet appareil pour te connecter.';

  @override
  String get keyRecoveryTitle => 'Récupérer ta clé de chiffrement';

  @override
  String get keyRecoveryIntro =>
      'Ton mot de passe a été réinitialisé : cet appareil ne peut pas encore ouvrir tes sauvegardes. Ta clé n\'est que sur tes appareils : récupère-la depuis un appareil encore connecté, ou utilise ton code de récupération.';

  @override
  String get fromOtherDeviceTitle => 'Depuis un autre appareil';

  @override
  String get fromOtherDeviceSteps =>
      'Sur un appareil où VaultSync est encore connecté, ouvre Paramètres → Ajouter un appareil et saisis ce code :';

  @override
  String get waitingForOtherDevice => 'En attente de l\'autre appareil…';

  @override
  String get transferCodeMismatch =>
      'Le code saisi sur l\'autre appareil ne correspondait pas. En voici un nouveau.';

  @override
  String get useRecoveryCodeTitle => 'Utiliser le code de récupération';

  @override
  String get recoveryCodeLabel => 'Code de récupération';

  @override
  String get restoreKeyButton => 'RÉCUPÉRER';

  @override
  String get recoveryCodeWrong =>
      'Ce code de récupération ne correspond pas à ce compte.';

  @override
  String get noRecoveryCodeSet => 'Ce compte n\'a pas de code de récupération.';

  @override
  String get startOverTitle => 'Je ne peux pas récupérer la clé';

  @override
  String get startOverBody =>
      'Repartir avec un compte vide. Toutes les sauvegardes du serveur sont supprimées ; celles de tes appareils restent et sont renvoyées.';

  @override
  String get startOverConfirmTitle =>
      'Supprimer toutes les sauvegardes du serveur ?';

  @override
  String get startOverConfirmBody =>
      'C\'est irréversible. Les sauvegardes présentes uniquement sur le serveur, et leurs anciennes versions, sont perdues.';

  @override
  String get startOverButton => 'SUPPRIMER ET RECOMMENCER';

  @override
  String get keyRestored => 'Clé de chiffrement récupérée';

  @override
  String get addDeviceTitle => 'Ajouter un appareil';

  @override
  String get addDeviceSubtitle =>
      'Envoie ta clé à un appareil qui ne peut pas ouvrir tes sauvegardes';

  @override
  String get addDeviceNoRequest =>
      'Aucun appareil n\'attend. Sur le nouvel appareil, connecte-toi et choisis « Depuis un autre appareil ».';

  @override
  String addDeviceWaiting(String device) {
    return '$device attend ta clé de chiffrement. Saisis le code affiché.';
  }

  @override
  String get aNewDevice => 'Un nouvel appareil';

  @override
  String get transferCodeLabel => 'Code affiché sur le nouvel appareil';

  @override
  String get sendKeyButton => 'ENVOYER LA CLÉ';

  @override
  String get keySent =>
      'Clé envoyée. Le nouvel appareil l\'ouvrira si le code était bon.';

  @override
  String get codeMalformed => 'Ce code est incomplet. Vérifie-le.';

  @override
  String get checkAgainButton => 'VÉRIFIER À NOUVEAU';

  @override
  String get recoveryCodeTitle => 'Code de récupération';

  @override
  String get recoveryCodeSubtitle =>
      'Récupère tes sauvegardes si tu oublies ton mot de passe';

  @override
  String get recoveryCodeIntro =>
      'Facultatif. Si tu oublies ton mot de passe et qu\'aucun autre appareil n\'est connecté, ce code est le seul moyen de récupérer tes sauvegardes : le serveur ne peut pas les lire.';

  @override
  String get recoveryCodeIsSet => 'Un code de récupération est configuré.';

  @override
  String get recoveryCodeNotSet => 'Aucun code de récupération configuré.';

  @override
  String get createRecoveryCodeButton => 'CRÉER UN CODE';

  @override
  String get replaceRecoveryCodeButton => 'CRÉER UN NOUVEAU CODE';

  @override
  String get removeRecoveryCodeButton => 'Supprimer le code';

  @override
  String get recoveryCodeShowOnce =>
      'Note-le ou garde-le dans un gestionnaire de mots de passe. Il ne sera plus affiché, et l\'ancien code (s\'il existe) ne marche plus.';

  @override
  String get recoveryCodeSavedCheckbox => 'Je l\'ai mis en lieu sûr';

  @override
  String get recoveryCodeDone => 'Code de récupération enregistré';

  @override
  String get doneButton => 'TERMINÉ';

  @override
  String get skipButton => 'Passer';

  @override
  String get codeCopied => 'Code copié';
}
