// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'VaultSync';

  @override
  String get syncEngineDescription =>
      'Motor de sincronización acelerado por hardware';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get sectionServerAccount => 'Servidor y Cuenta';

  @override
  String get serverUrlTitle => 'URL del servidor';

  @override
  String get notSet => 'No establecido';

  @override
  String get accountTitle => 'Cuenta';

  @override
  String get notLoggedIn => 'No has iniciado sesión';

  @override
  String get logoutButton => 'CERRAR SESIÓN';

  @override
  String get sectionAutomation => 'Automatización (Beta)';

  @override
  String get syncOnExitTitle => 'Sincronizar al salir del juego';

  @override
  String get syncOnExitSubtitle =>
      'Sube las partidas guardadas automáticamente al terminar de jugar';

  @override
  String get usageAccessRequired =>
      'Se requiere acceso de uso para detectar cuándo se cierran los emuladores.';

  @override
  String get grantPermissionButton => 'CONCEDER PERMISO';

  @override
  String get periodicSyncTitle => 'Sincronización periódica en segundo plano';

  @override
  String get periodicSyncSubtitle =>
      'Realizar una sincronización de actualización cada 6 horas';

  @override
  String get viewSyncHistoryTitle => 'Ver historial de sincronización';

  @override
  String get viewSyncHistorySubtitle =>
      'Revisar los registros de eventos de sincronización en segundo plano';

  @override
  String get conflictStrategyTitle => 'Estrategia de conflicto';

  @override
  String get conflictStrategySubtitle =>
      'Elige cómo resolver las discrepancias al guardar';

  @override
  String get strategyAsk => 'Preguntar siempre';

  @override
  String get strategyNewest => 'Siempre lo más nuevo';

  @override
  String get strategyLocal => 'Preferir local';

  @override
  String get strategyCloud => 'Preferir la nube';

  @override
  String get sectionHardwareBridge => 'Puente de hardware';

  @override
  String get useShizukuTitle => 'Usar el puente Shizuku';

  @override
  String get useShizukuSubtitle =>
      'Acceso de alta velocidad para carpetas /data en Android 14+';

  @override
  String get runDiagnosticsTitle => 'Ejecutar diagnósticos del sistema';

  @override
  String get runDiagnosticsSubtitle =>
      'Prueba la velocidad del hardware y la salud de SAF/Shizuku';

  @override
  String get sectionAppearance => 'Apariencia';

  @override
  String get themeModeTitle => 'Modo de tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Luz';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get sectionLanguage => 'Idioma';

  @override
  String get languageTitle => 'Idioma de la aplicación';

  @override
  String get sectionDeckyBridge => 'Puente del plugin Decky';

  @override
  String get bridgeServiceTitle => 'Servicio de puente';

  @override
  String bridgeServiceSubtitle(String status) {
    return 'Sirve localhost:5437 para el plugin Decky en modo Juego\nEstado: $status';
  }

  @override
  String get statusRunning => 'Ejecutándose';

  @override
  String get statusStopped => 'Detenido';

  @override
  String get statusInstalling => 'Instalando...';

  @override
  String get statusNotInstalled => 'No instalado';

  @override
  String get statusChecking => 'Comprobando...';

  @override
  String get installEnableButton => 'Instalar y habilitar';

  @override
  String get startButton => 'Comenzar';

  @override
  String get uninstallButton => 'Desinstalar';

  @override
  String get stopButton => 'Detener';

  @override
  String get openingShizuku =>
      'Abriendo Shizuku... Inicia el servicio y vuelve.';

  @override
  String get shizukuAuthorized => '¡Shizuku autorizado!';

  @override
  String get actionLogin => 'INICIAR SESIÓN';

  @override
  String get actionFix => 'CORREGIR';

  @override
  String get actionSettings => 'AJUSTES';

  @override
  String get actionRetry => 'REINTENTAR';

  @override
  String get actionDismiss => 'DESCARTAR';

  @override
  String get actionSetup => 'CONFIGURAR';

  @override
  String get actionOpenApp => 'ABRIR APLICACIÓN';

  @override
  String get actionFixNow => 'CORREGIR AHORA';

  @override
  String get bridgeSetupTitle => 'Recomendado: Configurar puente';

  @override
  String bridgeSetupSubtitle(int version) {
    return 'Se requiere Shizuku para máxima velocidad en Android $version';
  }

  @override
  String get shizukuNotRunningTitle => 'Shizuku no se está ejecutando';

  @override
  String get shizukuNotRunningSubtitle =>
      'el acceso a carpetas restringidas está deshabilitado';

  @override
  String get shizukuPermissionTitle => 'Se requiere permiso de Shizuku';

  @override
  String get shizukuPermissionSubtitle => 'autoriza a VaultSync para continuar';

  @override
  String get scanLibraryTooltip => 'Escanear biblioteca';

  @override
  String get notificationsTooltip => 'Notificaciones';

  @override
  String get settingsTooltip => 'Ajustes';

  @override
  String get noSystemsConfigured => 'Aún no hay sistemas configurados.';

  @override
  String get scanLibraryButton => 'Escanear biblioteca';

  @override
  String get syncing => 'Sincronizando...';

  @override
  String get systemReady => 'Sistema listo';

  @override
  String get stopSyncButton => 'DETENER SINCRONIZACIÓN';

  @override
  String get waitingForChanges => 'Esperando cambios';

  @override
  String get syncAllButton => 'Sincronizar todo';

  @override
  String get diagnosticsTitle => 'Diagnóstico del sistema';

  @override
  String get runningStressTests => 'Ejecutando pruebas de estrés...';

  @override
  String get startDeltaSyncTest => 'Iniciar prueba de sincronización delta';

  @override
  String refreshFailed(String error) {
    return 'Error al actualizar: $error';
  }

  @override
  String get statusSynced => 'Sincronizado';

  @override
  String get statusModified => 'Modificado';

  @override
  String get statusLocalOnly => 'Solo local';

  @override
  String get statusRemoteOnly => 'Solo remoto';

  @override
  String get clickToViewHistory =>
      'Haga clic para ver el historial de versiones';

  @override
  String get stateTag => 'ESTADO';

  @override
  String get versionHistoryTooltip => 'Historial de versiones';

  @override
  String systemManagementTitle(String systemId) {
    return 'Gestión de $systemId';
  }

  @override
  String get syncNowButton => 'SINCRONIZAR AHORA';

  @override
  String get syncThisSystemTooltip => 'Sincronizar este sistema';

  @override
  String get systemNotConfigured => 'Sistema no configurado.';

  @override
  String get noFilesFound => 'No se encontraron archivos.';

  @override
  String get registrationFailed => 'Error de registro';

  @override
  String get loginFailed => 'Error de inicio de sesión';

  @override
  String get createAccountTitle => 'Crear cuenta';

  @override
  String get loginTitle => 'Iniciar sesión';

  @override
  String get serverSettingsTooltip => 'Ajustes del servidor';

  @override
  String get usernameLabel => 'Nombre de usuario';

  @override
  String get emailLabel => 'Correo electrónico';

  @override
  String get passwordLabel => 'Contraseña';

  @override
  String get createAccountButton => 'CREAR CUENTA';

  @override
  String get loginButton => 'INICIAR SESIÓN';

  @override
  String get forgotPasswordButton => '¿Has olvidado tu contraseña?';

  @override
  String get alreadyHaveAccount => '¿Ya tienes una cuenta? Iniciar sesión';

  @override
  String get dontHaveAccount => '¿No tienes una cuenta? Regístrate ahora';

  @override
  String get diagnosticReportTitle => 'Informe de diagnóstico';

  @override
  String get diagnosticReportDescription =>
      'El siguiente informe se enviará a GitHub. La información confidencial, como correos electrónicos y rutas completas, ha sido redactada.';

  @override
  String get reportCopied => 'Informe copiado al portapapeles';

  @override
  String get copyButton => 'COPIAR';

  @override
  String get reportToGithubButton => 'INFORMAR A GITHUB';

  @override
  String get sessionEventsTitle => 'Eventos de sesión';

  @override
  String get reportButton => 'Informe';

  @override
  String get clearButton => 'Limpiar';

  @override
  String get noEventsInSession => 'No hay eventos en esta sesión';

  @override
  String get actionFixBridge => 'CORREGIR PUENTE';

  @override
  String get syncHistoryTitle => 'Historial de sincronización';

  @override
  String get clearHistoryTooltip => 'Limpiar historial';

  @override
  String get noSyncHistoryFound =>
      'No se encontró historial de sincronización.';

  @override
  String get librarySetupTitle => 'Configuración de la biblioteca';

  @override
  String get noSystemsFound => 'No se encontraron sistemas en esa carpeta.';

  @override
  String errorGeneric(String error) {
    return 'Error: $error';
  }

  @override
  String noInstalledEmulatorsFound(String systemName) {
    return 'No se encontraron emuladores instalados para $systemName.';
  }

  @override
  String selectEmulatorFor(String systemName) {
    return 'Seleccionar emulador para $systemName';
  }

  @override
  String get configureSavePathTitle => 'Configurar ruta de guardado';

  @override
  String emulatorLabel(String emulatorName) {
    return 'Emulador: $emulatorName';
  }

  @override
  String get saveFolderLabel => 'Carpeta de guardado:';

  @override
  String get cancelButton => 'Cancelar';

  @override
  String get saveButton => 'Guardar';

  @override
  String get finishSetupButton => 'FINALIZAR CONFIGURACIÓN';

  @override
  String get selectRomsRoot => 'SELECCIONAR CARPETA RAÍZ DE ROMS';

  @override
  String get baseFolderDescription =>
      'Carpeta base que contiene tus subcarpetas de juegos (p. ej. Roms/ps2, Roms/snes).';

  @override
  String get pathLabel => 'Ruta';

  @override
  String get scanLibraryAction => 'ESCANEAR BIBLIOTECA';

  @override
  String get noSystemsDetected =>
      'Aún no se detectaron sistemas.\nSelecciona la raíz de tus ROMs y haz clic en \"Escanear\".';

  @override
  String get detectedSystems => 'SISTEMAS DETECTADOS';

  @override
  String get noInstalledEmulatorsForDetected =>
      'No se encontraron emuladores instalados para los sistemas detectados.';

  @override
  String get configuredStatus => 'Configurado';

  @override
  String get needsSetupStatus => 'Necesita Configuración';

  @override
  String get deployToDeckyButton => 'Instalar en Decky';

  @override
  String get deployToDeckySubtitle =>
      'Instala los archivos del plugin en el Modo Juego';

  @override
  String get pluginDeployedSuccess =>
      '¡Plugin de Decky desplegado! Reinicia Decky o recarga los plugins para verlo.';

  @override
  String deployFailed(String error) {
    return 'Error al desplegar: $error';
  }

  @override
  String get sectionEcosystem => 'Integración del Ecosistema';

  @override
  String get rommSyncTitle => 'Integración con RomM';

  @override
  String get rommSyncSubtitle =>
      'Sincroniza automáticamente partidas descifradas con tu servidor RomM';

  @override
  String get rommUrlLabel => 'URL del Servidor RomM';

  @override
  String get rommApiKeyLabel => 'Clave API de RomM';

  @override
  String get rommUrlHint => 'ej., https://romm.ejemplo.com';

  @override
  String get rommApiKeyHint => 'rmm_...';

  @override
  String get rommZkWarningTitle => 'Advertencia de privacidad';

  @override
  String get rommZkWarningBody =>
      'Activar la integración con RomM requiere que el servidor descifre temporalmente tus partidas para enviarlas. Durante este proceso, tus partidas saldrán del cifrado de extremo a extremo.\n\nActiva esto solo si confías en tu servidor VaultSync.';

  @override
  String get rommZkWarningConfirm => 'Activar de todos modos';

  @override
  String get rommZkWarningCancel => 'Cancelar';

  @override
  String get batteryOptimizationDialogTitle =>
      '¿Mantener la vigilancia durante los juegos?';

  @override
  String get batteryOptimizationDialogBody =>
      'Android a veces detiene el vigilante en segundo plano de VaultSync mientras juegas, por lo que puede pasar por alto el cierre. Eximir a VaultSync de la optimización de batería le permite reanudar la vigilancia después. Esto es opcional.';

  @override
  String get batteryOptimizationDialogConfirm => 'Permitir';

  @override
  String get batteryOptimizationDialogCancel => 'Ahora no';

  @override
  String get forgotPasswordTitle => 'Restablecer contraseña';

  @override
  String get forgotPasswordIntro =>
      'Escribe el correo de tu cuenta. Te enviaremos un código para poner una contraseña nueva.';

  @override
  String get sendCodeButton => 'ENVIAR CÓDIGO';

  @override
  String resetCodeSentTo(String email) {
    return 'Si $email tiene cuenta, el código va de camino. Vale durante 15 minutos.';
  }

  @override
  String get resetCodeLabel => 'Código del correo';

  @override
  String get newPasswordLabel => 'Contraseña nueva';

  @override
  String get confirmPasswordLabel => 'Repite la contraseña nueva';

  @override
  String get passwordsDontMatch => 'Las contraseñas no coinciden';

  @override
  String get setNewPasswordButton => 'CAMBIAR CONTRASEÑA';

  @override
  String get resendCodeButton => 'Enviar otro código';

  @override
  String get resetCodeInvalid =>
      'El código no es correcto o ha caducado. Pide otro.';

  @override
  String get resetEmailNotConfigured =>
      'Este servidor no puede enviar correos. Pide a quien lo administra que configure SMTP.';

  @override
  String get appUpdateRequired =>
      'Se restableció la contraseña de esta cuenta. Actualiza VaultSync en este dispositivo para entrar.';

  @override
  String get keyRecoveryTitle => 'Recupera tu clave de cifrado';

  @override
  String get keyRecoveryIntro =>
      'Tu contraseña se ha restablecido, así que este dispositivo aún no puede abrir tus partidas. Tu clave de cifrado solo está en tus dispositivos: tráela de uno que siga con la sesión abierta o usa tu código de recuperación.';

  @override
  String get fromOtherDeviceTitle => 'Desde otro dispositivo';

  @override
  String get fromOtherDeviceSteps =>
      'En un dispositivo donde VaultSync siga con la sesión abierta, abre Ajustes → Añadir dispositivo y escribe este código:';

  @override
  String get waitingForOtherDevice => 'Esperando al otro dispositivo…';

  @override
  String get transferCodeMismatch =>
      'El código escrito en el otro dispositivo no coincidía. Aquí tienes uno nuevo.';

  @override
  String get useRecoveryCodeTitle => 'Usar el código de recuperación';

  @override
  String get recoveryCodeLabel => 'Código de recuperación';

  @override
  String get restoreKeyButton => 'RECUPERAR';

  @override
  String get recoveryCodeWrong =>
      'Ese código de recuperación no es de esta cuenta.';

  @override
  String get noRecoveryCodeSet =>
      'Esta cuenta no tiene código de recuperación.';

  @override
  String get startOverTitle => 'No puedo recuperar la clave';

  @override
  String get startOverBody =>
      'Empieza de cero con la cuenta vacía. Se borran todas las partidas guardadas en el servidor; las de tus dispositivos se quedan y se vuelven a subir.';

  @override
  String get startOverConfirmTitle =>
      '¿Borrar todas las partidas del servidor?';

  @override
  String get startOverConfirmBody =>
      'No se puede deshacer. Las partidas que solo están en el servidor, y sus versiones anteriores, se pierden.';

  @override
  String get startOverButton => 'BORRAR Y EMPEZAR DE CERO';

  @override
  String get keyRestored => 'Clave de cifrado recuperada';

  @override
  String get addDeviceTitle => 'Añadir dispositivo';

  @override
  String get addDeviceSubtitle =>
      'Envía tu clave de cifrado a un dispositivo que no puede abrir tus partidas';

  @override
  String get addDeviceNoRequest =>
      'No hay ningún dispositivo esperando. En el nuevo, inicia sesión y elige «Desde otro dispositivo».';

  @override
  String addDeviceWaiting(String device) {
    return '$device está esperando tu clave de cifrado. Escribe el código que muestra.';
  }

  @override
  String get aNewDevice => 'Un dispositivo nuevo';

  @override
  String get transferCodeLabel => 'Código que muestra el nuevo dispositivo';

  @override
  String get sendKeyButton => 'ENVIAR CLAVE';

  @override
  String get keySent =>
      'Clave enviada. El nuevo dispositivo la abrirá si el código era correcto.';

  @override
  String get codeMalformed => 'Ese código no está completo. Revísalo.';

  @override
  String get checkAgainButton => 'VOLVER A COMPROBAR';

  @override
  String get recoveryCodeTitle => 'Código de recuperación';

  @override
  String get recoveryCodeSubtitle =>
      'Recupera tus partidas si olvidas la contraseña';

  @override
  String get recoveryCodeIntro =>
      'Opcional. Si olvidas la contraseña y no tienes otro dispositivo con la sesión abierta, este código es la única forma de recuperar tus partidas: el servidor no puede leerlas.';

  @override
  String get recoveryCodeIsSet => 'Tienes un código de recuperación.';

  @override
  String get recoveryCodeNotSet => 'No tienes código de recuperación.';

  @override
  String get createRecoveryCodeButton => 'CREAR CÓDIGO';

  @override
  String get replaceRecoveryCodeButton => 'CREAR UNO NUEVO';

  @override
  String get removeRecoveryCodeButton => 'Quitar el código';

  @override
  String get recoveryCodeShowOnce =>
      'Apúntalo o guárdalo en un gestor de contraseñas. No se volverá a mostrar, y el código anterior (si había) deja de valer.';

  @override
  String get recoveryCodeSavedCheckbox => 'Lo he guardado en un sitio seguro';

  @override
  String get recoveryCodeDone => 'Código de recuperación guardado';

  @override
  String get doneButton => 'HECHO';

  @override
  String get skipButton => 'Omitir';

  @override
  String get codeCopied => 'Código copiado';
}
