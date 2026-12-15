// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Cordada';

  @override
  String get appSubtitle => 'Salidas y seguimiento para grupos excursionistas';

  @override
  String get loginTitle => 'Iniciar sesión';

  @override
  String get registerTitle => 'Crear cuenta';

  @override
  String get profileTitle => 'Mi perfil';

  @override
  String get homeTitle => 'Inicio';

  @override
  String get mapTab => 'Mapa';

  @override
  String get groupsTab => 'Grupos';

  @override
  String get profileTab => 'Perfil';

  @override
  String get usernameOrEmailLabel => 'Usuario o correo electrónico';

  @override
  String get usernameLabel => 'Nombre de usuario';

  @override
  String get emailLabel => 'Correo electrónico';

  @override
  String get passwordLabel => 'Contraseña';

  @override
  String get confirmPasswordLabel => 'Confirmar contraseña';

  @override
  String get firstNameLabel => 'Nombre';

  @override
  String get lastNameLabel => 'Apellidos';

  @override
  String get phoneLabel => 'Teléfono';

  @override
  String get emergencyContactLabel => 'Contacto de emergencia';

  @override
  String get languageLabel => 'Idioma';

  @override
  String get languageCatalan => 'Catalán';

  @override
  String get languageSpanish => 'Español';

  @override
  String get loginButton => 'Entrar';

  @override
  String get registerButton => 'Registrarme';

  @override
  String get logoutButton => 'Cerrar sesión';

  @override
  String get saveChangesButton => 'Guardar cambios';

  @override
  String get noAccountPrompt => '¿No tienes cuenta?';

  @override
  String get createAccountAction => 'Crea una';

  @override
  String get alreadyHaveAccountPrompt => '¿Ya tienes cuenta?';

  @override
  String get signInAction => 'Inicia sesión';

  @override
  String get fieldRequired => 'Este campo es obligatorio';

  @override
  String get invalidEmail => 'Introduce un correo electrónico válido';

  @override
  String get passwordTooShort =>
      'La contraseña debe tener al menos 4 caracteres';

  @override
  String get passwordsDoNotMatch => 'Las contraseñas no coinciden';

  @override
  String get invalidCredentials => 'Usuario o contraseña incorrectos';

  @override
  String get networkError =>
      'No se ha podido conectar con el servidor. Comprueba tu conexión.';

  @override
  String get sessionExpired =>
      'La sesión ha caducado. Vuelve a iniciar sesión.';

  @override
  String get unexpectedError => 'Se ha producido un error inesperado.';

  @override
  String get profileUpdated => 'Perfil actualizado correctamente';

  @override
  String get logoutConfirmTitle => 'Cerrar sesión';

  @override
  String get logoutConfirmMessage => '¿Seguro que quieres cerrar la sesión?';

  @override
  String get cancel => 'Cancelar';

  @override
  String get confirm => 'Confirmar';

  @override
  String welcomeUser(String name) {
    return '¡Hola, $name!';
  }

  @override
  String get mapPlaceholderTitle => 'Mapa y grabación GPS';

  @override
  String get mapPlaceholderSubtitle =>
      'Siguiente paso: mapa MapLibre, posición en tiempo real y grabación de tracks.';

  @override
  String get groupsPlaceholderTitle => 'Grupos y salidas';

  @override
  String get groupsPlaceholderSubtitle =>
      'Siguiente paso: lista de grupos excursionistas, rutas GPX y salidas activas.';

  @override
  String get retry => 'Reintentar';

  @override
  String get loadingSession => 'Comprobando sesión...';

  @override
  String get recordTab => 'Grabar';

  @override
  String get exploreTab => 'Explorar';

  @override
  String get exploreOutingsTitle => 'Salidas programadas';

  @override
  String get exploreOutingsSubtitle =>
      'Aquí aparecerán las salidas programadas por tu Grupo Excursionista.';

  @override
  String get startRecording => 'Iniciar grabación';

  @override
  String get pauseRecording => 'Pausar';

  @override
  String get resumeRecording => 'Reanudar';

  @override
  String get stopRecording => 'Detener';

  @override
  String get stopRecordingConfirmTitle => 'Detener grabación';

  @override
  String get stopRecordingConfirmMessage =>
      '¿Quieres finalizar la grabación del track actual?';

  @override
  String get recordingActiveLabel => 'Grabando';

  @override
  String get recordingPausedLabel => 'En pausa';

  @override
  String get centerOnLocationTooltip => 'Centrar en mi posición';

  @override
  String get distanceLabel => 'Distancia';

  @override
  String get ascentLabel => 'Desnivel +';

  @override
  String get durationLabel => 'Tiempo';

  @override
  String get gpsSignalWaiting => 'Buscando señal GPS...';

  @override
  String get gpsDisabledTitle => 'GPS desactivado';

  @override
  String get gpsDisabledMessage =>
      'Es necesario activar la ubicación del dispositivo para mostrar tu posición y grabar rutas.';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get continueAction => 'Continuar';

  @override
  String get permissionBasicLocationTitle => 'Permiso de ubicación';

  @override
  String get permissionBasicLocationMessage =>
      'Cordada necesita acceder a tu ubicación GPS para situarte en el mapa y seguir las rutas del grupo.';

  @override
  String get permissionBackgroundTitle => 'Ubicación en segundo plano';

  @override
  String get permissionBackgroundMessage =>
      'Para seguir grabando tu recorrido con la pantalla apagada o la app en segundo plano, selecciona «Permitir siempre» en la siguiente pantalla.';

  @override
  String get permissionBackgroundSettingsTitle =>
      'Permiso de ubicación bloqueado';

  @override
  String get permissionBackgroundSettingsMessage =>
      'El permiso de ubicación «Siempre» está bloqueado. Abre los ajustes de la aplicación y actívalo para poder grabar en segundo plano.';

  @override
  String get permissionNotificationsTitle => 'Permiso de notificaciones';

  @override
  String get permissionNotificationsMessage =>
      'Android requiere mostrar una notificación activa mientras grabas para que el sistema operativo no cierre el seguimiento GPS en segundo plano.';

  @override
  String get outingsEmptyTitle => 'Ninguna salida programada';

  @override
  String get outingsEmptySubtitle =>
      'Cuando tu Grupo Excursionista programe una salida, aparecerá aquí.';

  @override
  String get outingsLoadError => 'No se han podido cargar las salidas.';

  @override
  String get loadRouteOnMap => 'Ver ruta en el mapa';

  @override
  String get routeLoadedOnMap => 'Ruta cargada en el mapa';

  @override
  String get routeNoTrackAvailable => 'Esta ruta todavía no tiene trazado GPX';

  @override
  String get difficultyEasy => 'Fácil';

  @override
  String get difficultyModerate => 'Moderada';

  @override
  String get difficultyHard => 'Difícil';

  @override
  String get difficultyVeryHard => 'Muy difícil';

  @override
  String get statusPlanned => 'Planificada';

  @override
  String get statusActive => 'En curso';

  @override
  String get statusFinished => 'Finalizada';

  @override
  String get statusCancelled => 'Cancelada';

  @override
  String get elevationProfileTitle => 'Perfil de elevación';

  @override
  String get elevationProfileTooltip => 'Ver perfil de elevación';

  @override
  String get minElevationLabel => 'Alt. mín.';

  @override
  String get maxElevationLabel => 'Alt. máx.';

  @override
  String get descentLabel => 'Desnivel -';

  @override
  String get closeAction => 'Cerrar';

  @override
  String get noElevationData => 'Esta ruta no contiene datos de altitud.';

  @override
  String get selectOutingTitle => 'Selecciona una salida';

  @override
  String get selectOutingSubtitle =>
      'Elige la salida activa de tu grupo para enviar tu recorrido en tiempo real.';

  @override
  String get recordLocalOnly => 'Grabar solo en local';

  @override
  String get noActiveOutings =>
      'No hay salidas activas o planificadas en tu grupo.';

  @override
  String pendingSyncLabel(int count) {
    return '$count pendientes';
  }

  @override
  String get syncedLabel => 'Sincronizado';

  @override
  String get syncingLabel => 'Sincronizando...';

  @override
  String get changePhotoTitle => 'Foto de perfil';

  @override
  String get takePhotoAction => 'Hacer una foto';

  @override
  String get chooseFromGalleryAction => 'Elegir de la galería';

  @override
  String get removePhotoAction => 'Eliminar foto';

  @override
  String get cropPhotoTitle => 'Recortar foto';

  @override
  String get avatarUpdated => 'Foto de perfil actualizada';

  @override
  String get avatarRemoved => 'Foto de perfil eliminada';

  @override
  String get elevationButton => 'Elevación';

  @override
  String get privacySectionTitle => 'Privacidad y ubicación';

  @override
  String get privacyDefaultLabel => 'Quién puede ver mi posición por defecto';

  @override
  String get privacyNone => 'Nadie';

  @override
  String get privacyClub => 'Mi centro excursionista';

  @override
  String get privacyEveryone => 'Todos los usuarios';

  @override
  String get sessionScopeTitle => 'Visibilidad en esta sesión';

  @override
  String get sessionScopeSubtitle =>
      'Elige quién puede ver tu posición mientras grabas ahora.';

  @override
  String get sessionScopeOuting => 'Grupo de la salida';

  @override
  String get sessionScopeClub => 'Mi centro';

  @override
  String get sessionScopeAll => 'Todos';

  @override
  String get broadcastActiveTooltip =>
      'Compartiendo ubicación (mantén pulsado para cambiar el alcance)';

  @override
  String get broadcastInactiveTooltip =>
      'Ubicación privada (solo grabación local)';

  @override
  String get peersVisibleTooltip => 'Ocultar compañeros en el mapa';

  @override
  String get peersHiddenTooltip => 'Mostrar compañeros en el mapa';

  @override
  String get peerUpdatedJustNow => 'Actualizado ahora mismo';

  @override
  String peerUpdatedMinutesAgo(int minutes) {
    return 'Actualizado hace $minutes min';
  }

  @override
  String get peerStatusRecent => 'En línea';

  @override
  String get peerStatusDelayed => 'Sincronización retrasada';

  @override
  String syncModeOffline(int count) {
    return 'En cola offline ($count)';
  }

  @override
  String get syncModeLocalOnly => 'Solo local';

  @override
  String get privacySelectedMembers => 'Usuarios individuales de mi centro';

  @override
  String get selectClubMembersHint =>
      'Elige qué compañeros de tu centro pueden ver tu posición:';

  @override
  String get noClubMembersAvailable =>
      'No hay otros miembros activos en tu centro excursionista.';

  @override
  String get shareLocationConfigTitle => 'Compartir ubicación';

  @override
  String get shareWithAllClub => 'Compartir con todo el grupo excursionista';

  @override
  String selectedMembersCount(int count) {
    return '$count compañeros seleccionados';
  }

  @override
  String get acceptAction => 'Aceptar';

  @override
  String get exploreTabUpcoming => 'Próximas';

  @override
  String get exploreTabMyGroups => 'Mis grupos';

  @override
  String get exploreTabHistory => 'Historial';

  @override
  String get elevationAction => 'Elevación';

  @override
  String get viewOnMapAction => 'Ver en el mapa';

  @override
  String get searchOutingsHint => 'Buscar salidas...';

  @override
  String get searchTooltip => 'Buscar';

  @override
  String get filterTooltip => 'Filtrar';

  @override
  String get filterTitle => 'Filtrar salidas';

  @override
  String get filterDifficultyLabel => 'Dificultad';

  @override
  String get filterGroupLabel => 'Grupo';

  @override
  String get filterAllOption => 'Todas';

  @override
  String get filterClearAction => 'Limpiar';

  @override
  String get filterApplyAction => 'Aplicar';

  @override
  String get outingsNoResultsTitle => 'Ninguna salida encontrada';

  @override
  String get outingsNoResultsSubtitle =>
      'Prueba a cambiar los filtros o la búsqueda.';

  @override
  String get outingsHistoryEmptySubtitle =>
      'Aquí aparecerán las salidas finalizadas o canceladas.';
}
