import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ca.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
    Locale('ca'),
    Locale('es'),
  ];

  /// Nom de l'aplicació
  ///
  /// In ca, this message translates to:
  /// **'Cordada'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In ca, this message translates to:
  /// **'Sortides i seguiment per a grups excursionistes'**
  String get appSubtitle;

  /// No description provided for @loginTitle.
  ///
  /// In ca, this message translates to:
  /// **'Inicia sessió'**
  String get loginTitle;

  /// No description provided for @registerTitle.
  ///
  /// In ca, this message translates to:
  /// **'Crear compte'**
  String get registerTitle;

  /// No description provided for @profileTitle.
  ///
  /// In ca, this message translates to:
  /// **'El meu perfil'**
  String get profileTitle;

  /// No description provided for @homeTitle.
  ///
  /// In ca, this message translates to:
  /// **'Inici'**
  String get homeTitle;

  /// No description provided for @mapTab.
  ///
  /// In ca, this message translates to:
  /// **'Mapa'**
  String get mapTab;

  /// No description provided for @groupsTab.
  ///
  /// In ca, this message translates to:
  /// **'Grups'**
  String get groupsTab;

  /// No description provided for @profileTab.
  ///
  /// In ca, this message translates to:
  /// **'Perfil'**
  String get profileTab;

  /// No description provided for @usernameOrEmailLabel.
  ///
  /// In ca, this message translates to:
  /// **'Usuari o correu electrònic'**
  String get usernameOrEmailLabel;

  /// No description provided for @usernameLabel.
  ///
  /// In ca, this message translates to:
  /// **'Nom d\'usuari'**
  String get usernameLabel;

  /// No description provided for @emailLabel.
  ///
  /// In ca, this message translates to:
  /// **'Correu electrònic'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In ca, this message translates to:
  /// **'Contrasenya'**
  String get passwordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In ca, this message translates to:
  /// **'Confirma la contrasenya'**
  String get confirmPasswordLabel;

  /// No description provided for @firstNameLabel.
  ///
  /// In ca, this message translates to:
  /// **'Nom'**
  String get firstNameLabel;

  /// No description provided for @lastNameLabel.
  ///
  /// In ca, this message translates to:
  /// **'Cognoms'**
  String get lastNameLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In ca, this message translates to:
  /// **'Telèfon'**
  String get phoneLabel;

  /// No description provided for @emergencyContactLabel.
  ///
  /// In ca, this message translates to:
  /// **'Contacte d\'emergència'**
  String get emergencyContactLabel;

  /// No description provided for @languageLabel.
  ///
  /// In ca, this message translates to:
  /// **'Idioma'**
  String get languageLabel;

  /// No description provided for @languageCatalan.
  ///
  /// In ca, this message translates to:
  /// **'Català'**
  String get languageCatalan;

  /// No description provided for @languageSpanish.
  ///
  /// In ca, this message translates to:
  /// **'Castellà'**
  String get languageSpanish;

  /// No description provided for @loginButton.
  ///
  /// In ca, this message translates to:
  /// **'Entrar'**
  String get loginButton;

  /// No description provided for @registerButton.
  ///
  /// In ca, this message translates to:
  /// **'Registrar-me'**
  String get registerButton;

  /// No description provided for @logoutButton.
  ///
  /// In ca, this message translates to:
  /// **'Tancar sessió'**
  String get logoutButton;

  /// No description provided for @saveChangesButton.
  ///
  /// In ca, this message translates to:
  /// **'Desar canvis'**
  String get saveChangesButton;

  /// No description provided for @noAccountPrompt.
  ///
  /// In ca, this message translates to:
  /// **'No tens compte?'**
  String get noAccountPrompt;

  /// No description provided for @createAccountAction.
  ///
  /// In ca, this message translates to:
  /// **'Crea\'n un'**
  String get createAccountAction;

  /// No description provided for @alreadyHaveAccountPrompt.
  ///
  /// In ca, this message translates to:
  /// **'Ja tens compte?'**
  String get alreadyHaveAccountPrompt;

  /// No description provided for @signInAction.
  ///
  /// In ca, this message translates to:
  /// **'Inicia sessió'**
  String get signInAction;

  /// No description provided for @fieldRequired.
  ///
  /// In ca, this message translates to:
  /// **'Aquest camp és obligatori'**
  String get fieldRequired;

  /// No description provided for @invalidEmail.
  ///
  /// In ca, this message translates to:
  /// **'Introdueix un correu electrònic vàlid'**
  String get invalidEmail;

  /// No description provided for @passwordTooShort.
  ///
  /// In ca, this message translates to:
  /// **'La contrasenya ha de tenir almenys 4 caràcters'**
  String get passwordTooShort;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In ca, this message translates to:
  /// **'Les contrasenyes no coincideixen'**
  String get passwordsDoNotMatch;

  /// No description provided for @invalidCredentials.
  ///
  /// In ca, this message translates to:
  /// **'Usuari o contrasenya incorrectes'**
  String get invalidCredentials;

  /// No description provided for @networkError.
  ///
  /// In ca, this message translates to:
  /// **'No s\'ha pogut connectar amb el servidor. Comprova la connexió.'**
  String get networkError;

  /// No description provided for @sessionExpired.
  ///
  /// In ca, this message translates to:
  /// **'La sessió ha caducat. Torna a iniciar sessió.'**
  String get sessionExpired;

  /// No description provided for @unexpectedError.
  ///
  /// In ca, this message translates to:
  /// **'S\'ha produït un error inesperat.'**
  String get unexpectedError;

  /// No description provided for @profileUpdated.
  ///
  /// In ca, this message translates to:
  /// **'Perfil actualitzat correctament'**
  String get profileUpdated;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In ca, this message translates to:
  /// **'Tancar sessió'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmMessage.
  ///
  /// In ca, this message translates to:
  /// **'Segur que vols tancar la sessió?'**
  String get logoutConfirmMessage;

  /// No description provided for @cancel.
  ///
  /// In ca, this message translates to:
  /// **'Cancel·lar'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In ca, this message translates to:
  /// **'Confirmar'**
  String get confirm;

  /// No description provided for @welcomeUser.
  ///
  /// In ca, this message translates to:
  /// **'Hola, {name}!'**
  String welcomeUser(String name);

  /// No description provided for @mapPlaceholderTitle.
  ///
  /// In ca, this message translates to:
  /// **'Mapa i gravació GPS'**
  String get mapPlaceholderTitle;

  /// No description provided for @mapPlaceholderSubtitle.
  ///
  /// In ca, this message translates to:
  /// **'Proper pas: mapa MapLibre, posició en temps real i gravació de tracks.'**
  String get mapPlaceholderSubtitle;

  /// No description provided for @groupsPlaceholderTitle.
  ///
  /// In ca, this message translates to:
  /// **'Grups i sortides'**
  String get groupsPlaceholderTitle;

  /// No description provided for @groupsPlaceholderSubtitle.
  ///
  /// In ca, this message translates to:
  /// **'Proper pas: llista de grups excursionistes, rutes GPX i sortides actives.'**
  String get groupsPlaceholderSubtitle;

  /// No description provided for @retry.
  ///
  /// In ca, this message translates to:
  /// **'Tornar a intentar'**
  String get retry;

  /// No description provided for @loadingSession.
  ///
  /// In ca, this message translates to:
  /// **'Comprovant sessió...'**
  String get loadingSession;

  /// No description provided for @recordTab.
  ///
  /// In ca, this message translates to:
  /// **'Gravar'**
  String get recordTab;

  /// No description provided for @exploreTab.
  ///
  /// In ca, this message translates to:
  /// **'Explorar'**
  String get exploreTab;

  /// No description provided for @exploreOutingsTitle.
  ///
  /// In ca, this message translates to:
  /// **'Sortides programades'**
  String get exploreOutingsTitle;

  /// No description provided for @exploreOutingsSubtitle.
  ///
  /// In ca, this message translates to:
  /// **'Aquí apareixeran les sortides programades pel teu Grup Excursionista.'**
  String get exploreOutingsSubtitle;

  /// No description provided for @startRecording.
  ///
  /// In ca, this message translates to:
  /// **'Iniciar gravació'**
  String get startRecording;

  /// No description provided for @pauseRecording.
  ///
  /// In ca, this message translates to:
  /// **'Pausar'**
  String get pauseRecording;

  /// No description provided for @resumeRecording.
  ///
  /// In ca, this message translates to:
  /// **'Reprendre'**
  String get resumeRecording;

  /// No description provided for @stopRecording.
  ///
  /// In ca, this message translates to:
  /// **'Aturar'**
  String get stopRecording;

  /// No description provided for @stopRecordingConfirmTitle.
  ///
  /// In ca, this message translates to:
  /// **'Aturar gravació'**
  String get stopRecordingConfirmTitle;

  /// No description provided for @stopRecordingConfirmMessage.
  ///
  /// In ca, this message translates to:
  /// **'Vols finalitzar la gravació del track actual?'**
  String get stopRecordingConfirmMessage;

  /// No description provided for @recordingActiveLabel.
  ///
  /// In ca, this message translates to:
  /// **'Gravant'**
  String get recordingActiveLabel;

  /// No description provided for @recordingPausedLabel.
  ///
  /// In ca, this message translates to:
  /// **'En pausa'**
  String get recordingPausedLabel;

  /// No description provided for @centerOnLocationTooltip.
  ///
  /// In ca, this message translates to:
  /// **'Centrar a la meva posició'**
  String get centerOnLocationTooltip;

  /// No description provided for @distanceLabel.
  ///
  /// In ca, this message translates to:
  /// **'Distància'**
  String get distanceLabel;

  /// No description provided for @ascentLabel.
  ///
  /// In ca, this message translates to:
  /// **'Desnivell +'**
  String get ascentLabel;

  /// No description provided for @durationLabel.
  ///
  /// In ca, this message translates to:
  /// **'Temps'**
  String get durationLabel;

  /// No description provided for @gpsSignalWaiting.
  ///
  /// In ca, this message translates to:
  /// **'Cercant senyal GPS...'**
  String get gpsSignalWaiting;

  /// No description provided for @gpsDisabledTitle.
  ///
  /// In ca, this message translates to:
  /// **'GPS desactivat'**
  String get gpsDisabledTitle;

  /// No description provided for @gpsDisabledMessage.
  ///
  /// In ca, this message translates to:
  /// **'Cal activar la ubicació del dispositiu per mostrar la teva posició i gravar rutes.'**
  String get gpsDisabledMessage;

  /// No description provided for @openSettings.
  ///
  /// In ca, this message translates to:
  /// **'Obrir ajustos'**
  String get openSettings;

  /// No description provided for @continueAction.
  ///
  /// In ca, this message translates to:
  /// **'Continuar'**
  String get continueAction;

  /// No description provided for @permissionBasicLocationTitle.
  ///
  /// In ca, this message translates to:
  /// **'Permís d\'ubicació'**
  String get permissionBasicLocationTitle;

  /// No description provided for @permissionBasicLocationMessage.
  ///
  /// In ca, this message translates to:
  /// **'Cordada necessita accedir a la teva ubicació GPS per situar-te al mapa i seguir les rutes del grup.'**
  String get permissionBasicLocationMessage;

  /// No description provided for @permissionBackgroundTitle.
  ///
  /// In ca, this message translates to:
  /// **'Ubicació en segon pla'**
  String get permissionBackgroundTitle;

  /// No description provided for @permissionBackgroundMessage.
  ///
  /// In ca, this message translates to:
  /// **'Per continuar gravant el teu recorregut amb la pantalla apagada o l\'app en segon pla, selecciona «Permetre sempre» a la pantalla següent.'**
  String get permissionBackgroundMessage;

  /// No description provided for @permissionBackgroundSettingsTitle.
  ///
  /// In ca, this message translates to:
  /// **'Permís d\'ubicació bloquejat'**
  String get permissionBackgroundSettingsTitle;

  /// No description provided for @permissionBackgroundSettingsMessage.
  ///
  /// In ca, this message translates to:
  /// **'El permís d\'ubicació «Sempre» està bloquejat. Obre els ajustos de l\'aplicació i activa\'l per poder gravar en segon pla.'**
  String get permissionBackgroundSettingsMessage;

  /// No description provided for @permissionNotificationsTitle.
  ///
  /// In ca, this message translates to:
  /// **'Permís de notificacions'**
  String get permissionNotificationsTitle;

  /// No description provided for @permissionNotificationsMessage.
  ///
  /// In ca, this message translates to:
  /// **'Android requereix mostrar una notificació activa mentre graves perquè el sistema operatiu no tanqui el seguiment GPS en segon pla.'**
  String get permissionNotificationsMessage;

  /// No description provided for @outingsEmptyTitle.
  ///
  /// In ca, this message translates to:
  /// **'Cap sortida programada'**
  String get outingsEmptyTitle;

  /// No description provided for @outingsEmptySubtitle.
  ///
  /// In ca, this message translates to:
  /// **'Quan el teu Grup Excursionista programi una sortida, apareixerà aquí.'**
  String get outingsEmptySubtitle;

  /// No description provided for @outingsLoadError.
  ///
  /// In ca, this message translates to:
  /// **'No s\'han pogut carregar les sortides.'**
  String get outingsLoadError;

  /// No description provided for @loadRouteOnMap.
  ///
  /// In ca, this message translates to:
  /// **'Veure ruta al mapa'**
  String get loadRouteOnMap;

  /// No description provided for @routeLoadedOnMap.
  ///
  /// In ca, this message translates to:
  /// **'Ruta carregada al mapa'**
  String get routeLoadedOnMap;

  /// No description provided for @routeNoTrackAvailable.
  ///
  /// In ca, this message translates to:
  /// **'Aquesta ruta encara no té traçat GPX'**
  String get routeNoTrackAvailable;

  /// No description provided for @difficultyEasy.
  ///
  /// In ca, this message translates to:
  /// **'Fàcil'**
  String get difficultyEasy;

  /// No description provided for @difficultyModerate.
  ///
  /// In ca, this message translates to:
  /// **'Moderada'**
  String get difficultyModerate;

  /// No description provided for @difficultyHard.
  ///
  /// In ca, this message translates to:
  /// **'Difícil'**
  String get difficultyHard;

  /// No description provided for @difficultyVeryHard.
  ///
  /// In ca, this message translates to:
  /// **'Molt difícil'**
  String get difficultyVeryHard;

  /// No description provided for @statusPlanned.
  ///
  /// In ca, this message translates to:
  /// **'Planificada'**
  String get statusPlanned;

  /// No description provided for @statusActive.
  ///
  /// In ca, this message translates to:
  /// **'En curs'**
  String get statusActive;

  /// No description provided for @statusFinished.
  ///
  /// In ca, this message translates to:
  /// **'Finalitzada'**
  String get statusFinished;

  /// No description provided for @statusCancelled.
  ///
  /// In ca, this message translates to:
  /// **'Cancel·lada'**
  String get statusCancelled;

  /// No description provided for @elevationProfileTitle.
  ///
  /// In ca, this message translates to:
  /// **'Perfil d\'elevació'**
  String get elevationProfileTitle;

  /// No description provided for @elevationProfileTooltip.
  ///
  /// In ca, this message translates to:
  /// **'Veure perfil d\'elevació'**
  String get elevationProfileTooltip;

  /// No description provided for @minElevationLabel.
  ///
  /// In ca, this message translates to:
  /// **'Alt. mín.'**
  String get minElevationLabel;

  /// No description provided for @maxElevationLabel.
  ///
  /// In ca, this message translates to:
  /// **'Alt. màx.'**
  String get maxElevationLabel;

  /// No description provided for @descentLabel.
  ///
  /// In ca, this message translates to:
  /// **'Desnivell -'**
  String get descentLabel;

  /// No description provided for @closeAction.
  ///
  /// In ca, this message translates to:
  /// **'Tancar'**
  String get closeAction;

  /// No description provided for @noElevationData.
  ///
  /// In ca, this message translates to:
  /// **'Aquesta ruta no conté dades d\'altitud.'**
  String get noElevationData;

  /// No description provided for @selectOutingTitle.
  ///
  /// In ca, this message translates to:
  /// **'Selecciona una sortida'**
  String get selectOutingTitle;

  /// No description provided for @selectOutingSubtitle.
  ///
  /// In ca, this message translates to:
  /// **'Tria la sortida activa del teu grup per enviar el teu recorregut en temps real.'**
  String get selectOutingSubtitle;

  /// No description provided for @recordLocalOnly.
  ///
  /// In ca, this message translates to:
  /// **'Gravar només en local'**
  String get recordLocalOnly;

  /// No description provided for @noActiveOutings.
  ///
  /// In ca, this message translates to:
  /// **'No hi ha sortides actives o planificades al teu grup.'**
  String get noActiveOutings;

  /// No description provided for @pendingSyncLabel.
  ///
  /// In ca, this message translates to:
  /// **'{count} pendents'**
  String pendingSyncLabel(int count);

  /// No description provided for @syncedLabel.
  ///
  /// In ca, this message translates to:
  /// **'Sincronitzat'**
  String get syncedLabel;

  /// No description provided for @syncingLabel.
  ///
  /// In ca, this message translates to:
  /// **'Sincronitzant...'**
  String get syncingLabel;

  /// No description provided for @changePhotoTitle.
  ///
  /// In ca, this message translates to:
  /// **'Foto de perfil'**
  String get changePhotoTitle;

  /// No description provided for @takePhotoAction.
  ///
  /// In ca, this message translates to:
  /// **'Fer una foto'**
  String get takePhotoAction;

  /// No description provided for @chooseFromGalleryAction.
  ///
  /// In ca, this message translates to:
  /// **'Triar de la galeria'**
  String get chooseFromGalleryAction;

  /// No description provided for @removePhotoAction.
  ///
  /// In ca, this message translates to:
  /// **'Eliminar foto'**
  String get removePhotoAction;

  /// No description provided for @cropPhotoTitle.
  ///
  /// In ca, this message translates to:
  /// **'Retallar foto'**
  String get cropPhotoTitle;

  /// No description provided for @avatarUpdated.
  ///
  /// In ca, this message translates to:
  /// **'Foto de perfil actualitzada'**
  String get avatarUpdated;

  /// No description provided for @avatarRemoved.
  ///
  /// In ca, this message translates to:
  /// **'Foto de perfil eliminada'**
  String get avatarRemoved;

  /// No description provided for @elevationButton.
  ///
  /// In ca, this message translates to:
  /// **'Elevació'**
  String get elevationButton;

  /// No description provided for @privacySectionTitle.
  ///
  /// In ca, this message translates to:
  /// **'Privacitat i ubicació'**
  String get privacySectionTitle;

  /// No description provided for @privacyDefaultLabel.
  ///
  /// In ca, this message translates to:
  /// **'Qui pot veure la meva posició per defecte'**
  String get privacyDefaultLabel;

  /// No description provided for @privacyNone.
  ///
  /// In ca, this message translates to:
  /// **'Ningú'**
  String get privacyNone;

  /// No description provided for @privacyClub.
  ///
  /// In ca, this message translates to:
  /// **'El meu centre excursionista'**
  String get privacyClub;

  /// No description provided for @privacyEveryone.
  ///
  /// In ca, this message translates to:
  /// **'Tots els usuaris'**
  String get privacyEveryone;

  /// No description provided for @sessionScopeTitle.
  ///
  /// In ca, this message translates to:
  /// **'Visibilitat en aquesta sessió'**
  String get sessionScopeTitle;

  /// No description provided for @sessionScopeSubtitle.
  ///
  /// In ca, this message translates to:
  /// **'Tria qui pot veure la teva posició mentre graves ara.'**
  String get sessionScopeSubtitle;

  /// No description provided for @sessionScopeOuting.
  ///
  /// In ca, this message translates to:
  /// **'Grup de la sortida'**
  String get sessionScopeOuting;

  /// No description provided for @sessionScopeClub.
  ///
  /// In ca, this message translates to:
  /// **'El meu centre'**
  String get sessionScopeClub;

  /// No description provided for @sessionScopeAll.
  ///
  /// In ca, this message translates to:
  /// **'Tots'**
  String get sessionScopeAll;

  /// No description provided for @broadcastActiveTooltip.
  ///
  /// In ca, this message translates to:
  /// **'Compartint ubicació (mantén premut per canviar l\'abast)'**
  String get broadcastActiveTooltip;

  /// No description provided for @broadcastInactiveTooltip.
  ///
  /// In ca, this message translates to:
  /// **'Ubicació privada (només gravació local)'**
  String get broadcastInactiveTooltip;

  /// No description provided for @peersVisibleTooltip.
  ///
  /// In ca, this message translates to:
  /// **'Amagar companys al mapa'**
  String get peersVisibleTooltip;

  /// No description provided for @peersHiddenTooltip.
  ///
  /// In ca, this message translates to:
  /// **'Mostrar companys al mapa'**
  String get peersHiddenTooltip;

  /// No description provided for @peerUpdatedJustNow.
  ///
  /// In ca, this message translates to:
  /// **'Actualitzat ara mateix'**
  String get peerUpdatedJustNow;

  /// No description provided for @peerUpdatedMinutesAgo.
  ///
  /// In ca, this message translates to:
  /// **'Actualitzat fa {minutes} min'**
  String peerUpdatedMinutesAgo(int minutes);

  /// No description provided for @peerStatusRecent.
  ///
  /// In ca, this message translates to:
  /// **'En línia'**
  String get peerStatusRecent;

  /// No description provided for @peerStatusDelayed.
  ///
  /// In ca, this message translates to:
  /// **'Sincronització retardada'**
  String get peerStatusDelayed;

  /// No description provided for @syncModeOffline.
  ///
  /// In ca, this message translates to:
  /// **'En cua offline ({count})'**
  String syncModeOffline(int count);

  /// No description provided for @syncModeLocalOnly.
  ///
  /// In ca, this message translates to:
  /// **'Només local'**
  String get syncModeLocalOnly;

  /// No description provided for @privacySelectedMembers.
  ///
  /// In ca, this message translates to:
  /// **'Usuaris individuals del meu centre'**
  String get privacySelectedMembers;

  /// No description provided for @selectClubMembersHint.
  ///
  /// In ca, this message translates to:
  /// **'Tria quins companys del teu centre poden veure la teva posició:'**
  String get selectClubMembersHint;

  /// No description provided for @noClubMembersAvailable.
  ///
  /// In ca, this message translates to:
  /// **'No hi ha altres membres actius al teu centre excursionista.'**
  String get noClubMembersAvailable;

  /// No description provided for @shareLocationConfigTitle.
  ///
  /// In ca, this message translates to:
  /// **'Compartir ubicació'**
  String get shareLocationConfigTitle;

  /// No description provided for @shareWithAllClub.
  ///
  /// In ca, this message translates to:
  /// **'Compartir amb tot el grup excursionista'**
  String get shareWithAllClub;

  /// No description provided for @selectedMembersCount.
  ///
  /// In ca, this message translates to:
  /// **'{count} companys seleccionats'**
  String selectedMembersCount(int count);

  /// No description provided for @acceptAction.
  ///
  /// In ca, this message translates to:
  /// **'Acceptar'**
  String get acceptAction;

  /// No description provided for @exploreTabUpcoming.
  ///
  /// In ca, this message translates to:
  /// **'Pròximes'**
  String get exploreTabUpcoming;

  /// No description provided for @exploreTabMyGroups.
  ///
  /// In ca, this message translates to:
  /// **'Les meves colles'**
  String get exploreTabMyGroups;

  /// No description provided for @exploreTabHistory.
  ///
  /// In ca, this message translates to:
  /// **'Historial'**
  String get exploreTabHistory;

  /// No description provided for @elevationAction.
  ///
  /// In ca, this message translates to:
  /// **'Elevació'**
  String get elevationAction;

  /// No description provided for @viewOnMapAction.
  ///
  /// In ca, this message translates to:
  /// **'Veure al mapa'**
  String get viewOnMapAction;

  /// No description provided for @searchOutingsHint.
  ///
  /// In ca, this message translates to:
  /// **'Cercar sortides...'**
  String get searchOutingsHint;

  /// No description provided for @searchTooltip.
  ///
  /// In ca, this message translates to:
  /// **'Cercar'**
  String get searchTooltip;

  /// No description provided for @filterTooltip.
  ///
  /// In ca, this message translates to:
  /// **'Filtrar'**
  String get filterTooltip;

  /// No description provided for @filterTitle.
  ///
  /// In ca, this message translates to:
  /// **'Filtrar sortides'**
  String get filterTitle;

  /// No description provided for @filterDifficultyLabel.
  ///
  /// In ca, this message translates to:
  /// **'Dificultat'**
  String get filterDifficultyLabel;

  /// No description provided for @filterGroupLabel.
  ///
  /// In ca, this message translates to:
  /// **'Colla'**
  String get filterGroupLabel;

  /// No description provided for @filterAllOption.
  ///
  /// In ca, this message translates to:
  /// **'Totes'**
  String get filterAllOption;

  /// No description provided for @filterClearAction.
  ///
  /// In ca, this message translates to:
  /// **'Netejar'**
  String get filterClearAction;

  /// No description provided for @filterApplyAction.
  ///
  /// In ca, this message translates to:
  /// **'Aplicar'**
  String get filterApplyAction;

  /// No description provided for @outingsNoResultsTitle.
  ///
  /// In ca, this message translates to:
  /// **'Cap sortida trobada'**
  String get outingsNoResultsTitle;

  /// No description provided for @outingsNoResultsSubtitle.
  ///
  /// In ca, this message translates to:
  /// **'Prova de canviar els filtres o la cerca.'**
  String get outingsNoResultsSubtitle;

  /// No description provided for @outingsHistoryEmptySubtitle.
  ///
  /// In ca, this message translates to:
  /// **'Aquí apareixeran les sortides finalitzades o cancel·lades.'**
  String get outingsHistoryEmptySubtitle;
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
      <String>['ca', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ca':
      return AppLocalizationsCa();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
