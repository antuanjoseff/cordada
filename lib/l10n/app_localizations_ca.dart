// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Catalan Valencian (`ca`).
class AppLocalizationsCa extends AppLocalizations {
  AppLocalizationsCa([String locale = 'ca']) : super(locale);

  @override
  String get appTitle => 'Cordada';

  @override
  String get appSubtitle => 'Sortides i seguiment per a grups excursionistes';

  @override
  String get loginTitle => 'Inicia sessió';

  @override
  String get registerTitle => 'Crear compte';

  @override
  String get profileTitle => 'El meu perfil';

  @override
  String get homeTitle => 'Inici';

  @override
  String get mapTab => 'Mapa';

  @override
  String get groupsTab => 'Grups';

  @override
  String get profileTab => 'Perfil';

  @override
  String get usernameOrEmailLabel => 'Usuari o correu electrònic';

  @override
  String get usernameLabel => 'Nom d\'usuari';

  @override
  String get emailLabel => 'Correu electrònic';

  @override
  String get passwordLabel => 'Contrasenya';

  @override
  String get confirmPasswordLabel => 'Confirma la contrasenya';

  @override
  String get firstNameLabel => 'Nom';

  @override
  String get lastNameLabel => 'Cognoms';

  @override
  String get phoneLabel => 'Telèfon';

  @override
  String get emergencyContactLabel => 'Contacte d\'emergència';

  @override
  String get languageLabel => 'Idioma';

  @override
  String get languageCatalan => 'Català';

  @override
  String get languageSpanish => 'Castellà';

  @override
  String get loginButton => 'Entrar';

  @override
  String get registerButton => 'Registrar-me';

  @override
  String get logoutButton => 'Tancar sessió';

  @override
  String get saveChangesButton => 'Desar canvis';

  @override
  String get noAccountPrompt => 'No tens compte?';

  @override
  String get createAccountAction => 'Crea\'n un';

  @override
  String get alreadyHaveAccountPrompt => 'Ja tens compte?';

  @override
  String get signInAction => 'Inicia sessió';

  @override
  String get fieldRequired => 'Aquest camp és obligatori';

  @override
  String get invalidEmail => 'Introdueix un correu electrònic vàlid';

  @override
  String get passwordTooShort =>
      'La contrasenya ha de tenir almenys 4 caràcters';

  @override
  String get passwordsDoNotMatch => 'Les contrasenyes no coincideixen';

  @override
  String get invalidCredentials => 'Usuari o contrasenya incorrectes';

  @override
  String get networkError =>
      'No s\'ha pogut connectar amb el servidor. Comprova la connexió.';

  @override
  String get sessionExpired => 'La sessió ha caducat. Torna a iniciar sessió.';

  @override
  String get unexpectedError => 'S\'ha produït un error inesperat.';

  @override
  String get profileUpdated => 'Perfil actualitzat correctament';

  @override
  String get logoutConfirmTitle => 'Tancar sessió';

  @override
  String get logoutConfirmMessage => 'Segur que vols tancar la sessió?';

  @override
  String get cancel => 'Cancel·lar';

  @override
  String get confirm => 'Confirmar';

  @override
  String welcomeUser(String name) {
    return 'Hola, $name!';
  }

  @override
  String get mapPlaceholderTitle => 'Mapa i gravació GPS';

  @override
  String get mapPlaceholderSubtitle =>
      'Proper pas: mapa MapLibre, posició en temps real i gravació de tracks.';

  @override
  String get groupsPlaceholderTitle => 'Grups i sortides';

  @override
  String get groupsPlaceholderSubtitle =>
      'Proper pas: llista de grups excursionistes, rutes GPX i sortides actives.';

  @override
  String get retry => 'Tornar a intentar';

  @override
  String get loadingSession => 'Comprovant sessió...';

  @override
  String get recordTab => 'Gravar';

  @override
  String get exploreTab => 'Explorar';

  @override
  String get exploreOutingsTitle => 'Sortides programades';

  @override
  String get exploreOutingsSubtitle =>
      'Aquí apareixeran les sortides programades pel teu Grup Excursionista.';

  @override
  String get startRecording => 'Iniciar gravació';

  @override
  String get pauseRecording => 'Pausar';

  @override
  String get resumeRecording => 'Reprendre';

  @override
  String get stopRecording => 'Aturar';

  @override
  String get stopRecordingConfirmTitle => 'Aturar gravació';

  @override
  String get stopRecordingConfirmMessage =>
      'Vols finalitzar la gravació del track actual?';

  @override
  String get recordingActiveLabel => 'Gravant';

  @override
  String get recordingPausedLabel => 'En pausa';

  @override
  String get centerOnLocationTooltip => 'Centrar a la meva posició';

  @override
  String get distanceLabel => 'Distància';

  @override
  String get ascentLabel => 'Desnivell +';

  @override
  String get durationLabel => 'Temps';

  @override
  String get gpsSignalWaiting => 'Cercant senyal GPS...';

  @override
  String get gpsDisabledTitle => 'GPS desactivat';

  @override
  String get gpsDisabledMessage =>
      'Cal activar la ubicació del dispositiu per mostrar la teva posició i gravar rutes.';

  @override
  String get openSettings => 'Obrir ajustos';

  @override
  String get continueAction => 'Continuar';

  @override
  String get permissionBasicLocationTitle => 'Permís d\'ubicació';

  @override
  String get permissionBasicLocationMessage =>
      'Cordada necessita accedir a la teva ubicació GPS per situar-te al mapa i seguir les rutes del grup.';

  @override
  String get permissionBackgroundTitle => 'Ubicació en segon pla';

  @override
  String get permissionBackgroundMessage =>
      'Per continuar gravant el teu recorregut amb la pantalla apagada o l\'app en segon pla, selecciona «Permetre sempre» a la pantalla següent.';

  @override
  String get permissionBackgroundSettingsTitle =>
      'Permís d\'ubicació bloquejat';

  @override
  String get permissionBackgroundSettingsMessage =>
      'El permís d\'ubicació «Sempre» està bloquejat. Obre els ajustos de l\'aplicació i activa\'l per poder gravar en segon pla.';

  @override
  String get permissionNotificationsTitle => 'Permís de notificacions';

  @override
  String get permissionNotificationsMessage =>
      'Android requereix mostrar una notificació activa mentre graves perquè el sistema operatiu no tanqui el seguiment GPS en segon pla.';

  @override
  String get outingsEmptyTitle => 'Cap sortida programada';

  @override
  String get outingsEmptySubtitle =>
      'Quan el teu Grup Excursionista programi una sortida, apareixerà aquí.';

  @override
  String get outingsLoadError => 'No s\'han pogut carregar les sortides.';

  @override
  String get loadRouteOnMap => 'Veure ruta al mapa';

  @override
  String get routeLoadedOnMap => 'Ruta carregada al mapa';

  @override
  String get routeNoTrackAvailable => 'Aquesta ruta encara no té traçat GPX';

  @override
  String get difficultyEasy => 'Fàcil';

  @override
  String get difficultyModerate => 'Moderada';

  @override
  String get difficultyHard => 'Difícil';

  @override
  String get difficultyVeryHard => 'Molt difícil';

  @override
  String get statusPlanned => 'Planificada';

  @override
  String get statusActive => 'En curs';

  @override
  String get statusFinished => 'Finalitzada';

  @override
  String get statusCancelled => 'Cancel·lada';

  @override
  String get elevationProfileTitle => 'Perfil d\'elevació';

  @override
  String get elevationProfileTooltip => 'Veure perfil d\'elevació';

  @override
  String get minElevationLabel => 'Alt. mín.';

  @override
  String get maxElevationLabel => 'Alt. màx.';

  @override
  String get descentLabel => 'Desnivell -';

  @override
  String get closeAction => 'Tancar';

  @override
  String get noElevationData => 'Aquesta ruta no conté dades d\'altitud.';

  @override
  String get selectOutingTitle => 'Selecciona una sortida';

  @override
  String get selectOutingSubtitle =>
      'Tria la sortida activa del teu grup per enviar el teu recorregut en temps real.';

  @override
  String get recordLocalOnly => 'Gravar només en local';

  @override
  String get noActiveOutings =>
      'No hi ha sortides actives o planificades al teu grup.';

  @override
  String pendingSyncLabel(int count) {
    return '$count pendents';
  }

  @override
  String get syncedLabel => 'Sincronitzat';

  @override
  String get syncingLabel => 'Sincronitzant...';

  @override
  String get changePhotoTitle => 'Foto de perfil';

  @override
  String get takePhotoAction => 'Fer una foto';

  @override
  String get chooseFromGalleryAction => 'Triar de la galeria';

  @override
  String get removePhotoAction => 'Eliminar foto';

  @override
  String get cropPhotoTitle => 'Retallar foto';

  @override
  String get avatarUpdated => 'Foto de perfil actualitzada';

  @override
  String get avatarRemoved => 'Foto de perfil eliminada';

  @override
  String get elevationButton => 'Elevació';

  @override
  String get privacySectionTitle => 'Privacitat i ubicació';

  @override
  String get privacyDefaultLabel => 'Qui pot veure la meva posició per defecte';

  @override
  String get privacyNone => 'Ningú';

  @override
  String get privacyClub => 'El meu centre excursionista';

  @override
  String get privacyEveryone => 'Tots els usuaris';

  @override
  String get sessionScopeTitle => 'Visibilitat en aquesta sessió';

  @override
  String get sessionScopeSubtitle =>
      'Tria qui pot veure la teva posició mentre graves ara.';

  @override
  String get sessionScopeOuting => 'Grup de la sortida';

  @override
  String get sessionScopeClub => 'El meu centre';

  @override
  String get sessionScopeAll => 'Tots';

  @override
  String get broadcastActiveTooltip =>
      'Compartint ubicació (mantén premut per canviar l\'abast)';

  @override
  String get broadcastInactiveTooltip =>
      'Ubicació privada (només gravació local)';

  @override
  String get peersVisibleTooltip => 'Amagar companys al mapa';

  @override
  String get peersHiddenTooltip => 'Mostrar companys al mapa';

  @override
  String get peerUpdatedJustNow => 'Actualitzat ara mateix';

  @override
  String peerUpdatedMinutesAgo(int minutes) {
    return 'Actualitzat fa $minutes min';
  }

  @override
  String get peerStatusRecent => 'En línia';

  @override
  String get peerStatusDelayed => 'Sincronització retardada';

  @override
  String syncModeOffline(int count) {
    return 'En cua offline ($count)';
  }

  @override
  String get syncModeLocalOnly => 'Només local';

  @override
  String get privacySelectedMembers => 'Usuaris individuals del meu centre';

  @override
  String get selectClubMembersHint =>
      'Tria quins companys del teu centre poden veure la teva posició:';

  @override
  String get noClubMembersAvailable =>
      'No hi ha altres membres actius al teu centre excursionista.';

  @override
  String get shareLocationConfigTitle => 'Compartir ubicació';

  @override
  String get shareWithAllClub => 'Compartir amb tot el grup excursionista';

  @override
  String selectedMembersCount(int count) {
    return '$count companys seleccionats';
  }

  @override
  String get acceptAction => 'Acceptar';

  @override
  String get exploreTabUpcoming => 'Pròximes';

  @override
  String get exploreTabMyGroups => 'Les meves colles';

  @override
  String get exploreTabHistory => 'Historial';

  @override
  String get elevationAction => 'Elevació';

  @override
  String get viewOnMapAction => 'Veure al mapa';

  @override
  String get searchOutingsHint => 'Cercar sortides...';

  @override
  String get searchTooltip => 'Cercar';

  @override
  String get filterTooltip => 'Filtrar';

  @override
  String get filterTitle => 'Filtrar sortides';

  @override
  String get filterDifficultyLabel => 'Dificultat';

  @override
  String get filterGroupLabel => 'Colla';

  @override
  String get filterAllOption => 'Totes';

  @override
  String get filterClearAction => 'Netejar';

  @override
  String get filterApplyAction => 'Aplicar';

  @override
  String get outingsNoResultsTitle => 'Cap sortida trobada';

  @override
  String get outingsNoResultsSubtitle =>
      'Prova de canviar els filtres o la cerca.';

  @override
  String get outingsHistoryEmptySubtitle =>
      'Aquí apareixeran les sortides finalitzades o cancel·lades.';
}
