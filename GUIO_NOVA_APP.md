# Guió per a la nova aplicació de grups excursionistes

## Objectiu
Crear una aplicació nova i simplificada (Flutter + backend Django) enfocada a sortides en grup:
- Gravar tracks propis i fer seguiment de rutes importades/planificades.
- Sistema d'usuaris registrats agrupats en **grups excursionistes** gestionats a Django.
- Cada grup planifica una ruta, la puja al servidor i els membres la descarreguen per seguir-la.
- Enviament periòdic (cada *X* segons) de les últimes posicions de cada usuari al servidor.
- En cas que un membre es perdi, qualsevol company del grup pot veure el recorregut que ha seguit i l'última posició coneguda per anar-lo a buscar.

---

## Punts clau de disseny per a muntanya
- **Cua offline d'enviament**: a la muntanya la cobertura és intermitent. Cal desar els punts captats en una cua local (SQLite) i enviar-los en lots (*batch*) quan hi hagi connexió, marcant-los com a sincronitzats quan el servidor confirmi la recepció.
- **Consum de bateria**: capturar GPS per distància (p. ex. cada 5–10 m) i enviar lots HTTP a intervals més espaiats (p. ex. cada 30–60 s), reservant intervals curts per a un mode d'emergència/rescat.
- **Privacitat i sessions**: només compartir posició mentre hi ha una sortida activa del grup, i mostrar al mapa l'antiguitat de l'última lectura de cada participant.

---

## Què es pot aprofitar de `strackrec`
- **GPS natiu en segon pla (Android)**: `TrackingService.kt`, `TrackingPlugin.kt`, `lib/services/native_gps_channel.dart` i flux de permisos (`lib/services/permissions_service.dart`, `lib/notifiers/permissions_notifier.dart`).
- **Gravació i models**: `lib/models/track.dart`, `lib/models/user_position.dart`, versió simplificada de `lib/notifiers/recording_notifier.dart` i `lib/services/gpx_exporter.dart`.
- **Importació i seguiment de rutes**: `lib/services/gpx_import_service.dart`, `lib/notifiers/imported_track_notifier.dart`, `lib/services/track_navigation_engine.dart` i `lib/notifiers/navigation_notifier.dart` (simplificat als avisos essencials).
- **Motor de mapa MapLibre i mapes offline**: `lib/utils/map_animator.dart`, versió neta de `lib/utils/map_layers.dart` i `lib/services/offline_maps_service.dart`.
- **Utilitats geomètriques**: `lib/utils/calculations.dart`, `lib/utils/distance_utils.dart` i `lib/utils/geo_utils.dart`.

### Què convé deixar fora
- Sistema d'alarmes i fites (`alarm_engine.dart`, `alarm_settings_*`, `fita_waypoint_selection_screen.dart`).
- Perfil d'elevació interactiu, tisores, retícula i estadístiques de tram (`elevation_selection_provider.dart`, `elevation_magnet_helper.dart`, `map_selection_tool_notifier.dart`, `segment_stats_*`).
- Fusió baromètrica i DEM (`barometer_*`, `cog_service.dart`), tret que es necessiti precisió fina de desnivell.

---

## Fases de desenvolupament

### Fase 0 · Decisions inicials
- Definir rols dins el grup (administrador/guia que puja rutes vs membre).
- Definir el cicle de vida d'una sortida: `planned` → `active` → `finished`.
- Fixar freqüències per defecte: captura GPS (5–10 m) i enviament en lot (30–60 s).
- Fixar llindars d'antiguitat de senyal (verd = recent, taronja = >5 min, gris = >15 min).

### Fase 1 · Backend Django (API + Base de dades)
1. Crear projecte **Django + Django REST Framework + `simplejwt`** + PostgreSQL (recomanat **PostGIS / GeoDjango**).
2. Models mínims:
   - `HikingGroup` i `GroupMembership` (usuari, grup, rol).
   - `Outing` (grup, nom, data, estat `planned`/`active`/`finished`, fitxer GPX o geometria de ruta).
   - `UserTrackPoint` (`outing`, `user`, `lat`, `lon`, `altitude`, `accuracy`, `recorded_at`, amb índex per `(outing, user, recorded_at)` i restricció única per evitar duplicats).
3. Endpoints mínims:
   - `POST /api/auth/login/` i `POST /api/auth/refresh/`
   - `GET /api/groups/` i `GET /api/groups/{id}/outings/`
   - `POST /api/outings/{id}/route/` (pujar GPX) i `GET /api/outings/{id}/route/` (descarregar GPX)
   - `POST /api/outings/{id}/points/` (recepció de lots de punts)
   - `GET /api/outings/{id}/members/latest/` (última posició + hora de cada membre)
   - `GET /api/outings/{id}/members/{user_id}/track/` (recorregut complet d'un membre)
4. Validar l'API amb Django Admin i `curl`/Postman abans de començar el client mòbil.

### Fase 2 · Projecte Flutter nou + nucli reutilitzat
1. Crear un repositori Flutter nou (Riverpod + MapLibre).
2. Portar-hi el nucli GPS natiu, permisos, models de track, gravació simplificada, importació/seguiment GPX i capes base de MapLibre.
3. **Validació**: provar en mòbil real que grava en segon pla amb pantalla apagada i mostra una ruta GPX importada.

### Fase 3 · Connexió amb Django (Auth + Grups + Ruta)
1. Afegir client HTTP amb gestió de tokens JWT (`flutter_secure_storage`).
2. Implementar pantalles mínimes: **Login** → **Els meus grups / Sortides actives** → **Obrir sortida**.
3. Descarregar el GPX de la sortida en local (disponible offline) i carregar-lo al mapa.

### Fase 4 · Enviament periòdic de posicions (cua offline)
1. Taula SQLite local `pending_points` (`outing_id`, `lat`, `lon`, `alt`, `accuracy`, `recorded_at`, `synced`).
2. Guardar cada punt GPS nou a `pending_points` mentre la sortida està activa.
3. Temporitzador cada *X* segons que envia en bloc els punts amb `synced = 0` a `POST /api/outings/{id}/points/` i els marca com a sincronitzats quan rep confirmació.
4. **Validació**: caminar 5 minuts en mode avió, reactivar dades i verificar al servidor que arriba tot el tram acumulat sense forats.

### Fase 5 · Visualització de companys i localització en cas de pèrdua
1. Afegir dues capes a MapLibre:
   - `members_positions`: marcador per company amb nom/inicials i color segons antiguitat del senyal.
   - `selected_member_track`: línia diferenciada amb el recorregut del company seleccionat.
2. *Polling* suau (cada 15–30 s mentre el mapa és visible) contra `GET /api/outings/{id}/members/latest/`.
3. En seleccionar un company (al mapa o en una llista del grup):
   - Consultar `GET /api/outings/{id}/members/{user_id}/track/` i pintar la seva ruta seguida.
   - Mostrar distància en línia recta, hora de l'últim senyal i botó per centrar-hi la càmera.

### Fase 6 · Millores opcionals post-MVP
- Integrar `offline_maps_service.dart` per disposar de mapes sense cobertura.
- Botó **SOS / Estic perdut** amb alerta prioritària al grup.
- Exportació GPX del track propi en acabar la sortida.

---

## Com crear el projecte nou i migrar el codi des de `strackrec`

### 1. Crear el projecte Flutter nou
En una carpeta germana (p. ex. `/home/toni/git/<nom_nova_app>`):
```bash
flutter create --org app.antuanjoseff <nom_nova_app>
```

### 2. Configurar `pubspec.yaml`
- **Dependències aprofitades de `strackrec`**: `flutter_riverpod`, `maplibre_gl: 0.25.0`, `geolocator`, `permission_handler`, `http`, `gpx`, `xml`, `path_provider`, `shared_preferences`, `audioplayers` *(opcional, avisos de fora de ruta)* i `archive` *(opcional, mapes offline)*.
  - Mantenir `dependency_overrides: permission_handler_android: 13.0.1` si s'usa AGP 8.x.
- **Dependències noves**: `sqflite` (cua offline de punts) i `flutter_secure_storage` (tokens JWT de Django).
- **Dependències descartades**: `fl_chart`, `flutter_colorpicker`, `reorderable_grid_view`, `pedometer`, `app_links`, etc.

### 3. Portar el GPS natiu d'Android
1. Copiar `TrackingService.kt` i `TrackingPlugin.kt` al paquet Kotlin del projecte nou i actualitzar la declaració `package ...` a tots dos fitxers.
2. Al nou `MainActivity.kt`:
   - Registrar `flutterEngine.plugins.add(TrackingPlugin())` dins `configureFlutterEngine`.
   - Aturar el servei a `onDestroy()` quan `isFinishing`: `stopService(Intent(this, TrackingService::class.java))`.
3. A `android/app/src/main/AndroidManifest.xml`:
   - Declarar `<service android:name=".TrackingService" android:enabled="true" android:exported="false" android:foregroundServiceType="location" android:stopWithTask="true" />`.
   - Afegir `<meta-data android:name="io.flutter.embedding.android.EnableImpeller" android:value="false" />` per evitar crashes de MapLibre en alguns Samsung.
   - Copiar els permisos: `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `POST_NOTIFICATIONS`, `WAKE_LOCK`, `INTERNET` i `ACCESS_NETWORK_STATE`.

### 4. Copiar el codi Dart per capes (executant `flutter analyze` a cada pas)
Substituir `package:strack_rec/...` per `package:<nom_nova_app>/...`:
1. **Models i utilitats pures**:
   - `lib/models/`: `user_position.dart`, `track.dart`, `waypoint.dart`, `navigation_state.dart`.
   - `lib/utils/`: `calculations.dart`, `distance_utils.dart`, `geo_utils.dart`.
2. **Serveis base**:
   - `lib/services/`: `native_gps_channel.dart`, `permissions_service.dart`, `gpx_import_service.dart`, `gpx_exporter.dart`, `track_navigation_engine.dart`.
   - *(Opcional per a mapes offline)*: `offline_maps_service.dart` + assets `assets/osm_style.json`, `assets/glyphs.zip`, `assets/sprites/`, `assets/mbtiles/world.mbtiles`.
3. **Notifiers simplificats**:
   - `location_notifier.dart` (sense baròmetre, `altitudeProcessorProvider` ni `CogService` si no calen).
   - `recording_notifier.dart` (sense estadístiques avançades innecessàries).
   - `imported_track_notifier.dart`, `navigation_notifier.dart`, `permissions_notifier.dart`.
4. **Capa de mapa MapLibre**:
   - `lib/utils/map_animator.dart` i una versió neta de `lib/utils/map_layers.dart` amb només `user_location`, `track_line`, `track_animating_segment` i `imported_track` (més les dues capes noves dels companys del grup).

### 5. Nota sobre manteniment futur
Per arrencar l'MVP, copiar i simplificar és el més ràpid. Si més endavant es mantenen actives les dues apps i s'evoluciona el GPS natiu, es pot extreure `TrackingService` + `TrackingPlugin` + `native_gps_channel.dart` a un paquet/plugin Flutter compartit entre ambdós repositoris.
