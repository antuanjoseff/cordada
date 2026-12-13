# Cordada

Aplicació Flutter (amb backend previst en Django) per a grups excursionistes: gravació de tracks propis, seguiment de rutes planificades pel grup i compartició periòdica de posicions per poder localitzar i anar a buscar qualsevol company en cas de pèrdua.

- **Identificador d'aplicació**: `app.antuanjoseff.cordada`
- **Guió de desenvolupament per fases**: vegeu [GUIO_NOVA_APP.md](GUIO_NOVA_APP.md)

---

## Arquitectura actual (nucli base migrat de `strackrec`)

### 1. Capa nativa Android (GPS en segon pla)
Ubicació: `android/app/src/main/kotlin/app/antuanjoseff/cordada/`
- **`TrackingService.kt`**: servei en primer pla (`foregroundServiceType="location"`) basat en `FusedLocationProviderClient` + estat GNSS de satèl·lits i `WakeLock`, per mantenir la captura GPS activa amb la pantalla apagada.
- **`TrackingPlugin.kt`**: exposa els canals `tracking/methods` (`start`, `stop`, permisos en segon pla) i `tracking/events` (flux de posicions i satèl·lits) cap a Flutter.
- **`MainActivity.kt`**: registra `TrackingPlugin` a `configureFlutterEngine` i atura `TrackingService` a `onDestroy()` quan l'activitat finalitza.
- **`AndroidManifest.xml`**: declara `TrackingService`, els permisos de localització/foreground/notificacions/internet i `io.flutter.embedding.android.EnableImpeller = false` per evitar crashes de MapLibre en alguns dispositius Samsung.
- **`android/app/build.gradle.kts`**: inclou `com.google.android.gms:play-services-location:21.0.1`.

### 2. Models (`lib/models/`)
- **`user_position.dart`**: punt GPS enriquit (`LatLng`, altitud, precisió horitzontal/vertical, velocitat, rumb, satèl·lits, `distanceAtPoint` i `timestamp`).
- **`track.dart`**: model `Track`, `RecordingState` (`idle`, `recording`, `paused`) i `TrackStats` (distància, desnivell positiu/negatiu, durada, bounding box i velocitats).
- **`waypoint.dart`**: model de fita/waypoint associat a un índex del track.
- **`navigation_state.dart`**: estat de seguiment (`FollowMode`, distància al track i avisos de fora de ruta / retorn / final).
- **`gps_permission.dart`**, **`user_profile.dart`** i **`offline_map_region.dart`**.

### 3. Serveis (`lib/services/`)
- **`native_gps_channel.dart`**: pont Flutter cap a `TrackingPlugin` (`start`, `stop`, `locationStream`, `satelliteStream`, `debugStream`).
- **`permissions_service.dart`**: gestió de permisos de localització en ús, en segon pla i notificacions (Android).
- **`gpx_import_service.dart`**: parseig de XML GPX (`parseGpx`) en `(Track, List<Waypoint>)`, tant per a fitxers locals com per a rutes descarregades del backend Django.
- **`gpx_exporter.dart`**: generació de GPX 1.1 (`creator="Cordada"`) i compartició via `share_plus`.
- **`track_navigation_engine.dart`**: càlcul de progrés sobre el track guia i gestió de waypoints/ETA.
- **`navigation_sounds.dart`**: reproducció d'avisos sonors de navegació (fora de ruta, retorn al track, direcció contrària i fi de ruta).
- **`offline_maps_service.dart`** i **`elevations_api_conf.dart`**: suport per a estils online/offline, descompressió de `glyphs.zip`, sprites i regions MBTiles.

### 4. Estat amb Riverpod (`lib/notifiers/`)
- **`location_notifier.dart`** (`locationProvider`): escolta `NativeGpsChannel.locationStream` i desa/restaura l'última posició a `SharedPreferences`.
- **`recording_notifier.dart`** (`trackRecordingProvider`): grava punts del track propi (`startRecording`, `pauseRecording`, `resumeRecording`, `stopRecording`, `clearTrack`) i calcula distància i desnivell incremental (`IncrementalElevationGain`).
- **`imported_track_notifier.dart`** (`importedTrackProvider`): manté la ruta planificada/importada activa i els seus waypoints.
- **`navigation_notifier.dart`** (`navigationProvider`): avalua cada posició GPS respecte a la ruta planificada (fora de ruta > 35 m, retorn < 15 m, arribada al final ≤ 20 m) i dispara els avisos sonors.

### 5. Mapa MapLibre i utilitats (`lib/utils/`)
- **`map_layers.dart`**: inicialització segura (`setupCoreMapLayers`) de les capes de Cordada:
  - `imported_track` / `imported_track_layer`: ruta planificada del grup (`#00A8E8`).
  - `track_line` / `track_line_layer`: track propi consolidat (`#E53935`).
  - `track_animating_segment` / `track_animating_layer`: cua viva animada (`#E53935`).
  - `selected_member_track` / `selected_member_track_layer`: recorregut del company seleccionat (`#8E24AA`).
  - `members_positions` / `members_positions_layer`: marcadors dels companys del grup amb color segons antiguitat del senyal (`#43A047` recent, `#FB8C00` ≥ 5 min, `#9E9E9E` ≥ 15 min).
  - `user_location` / `user_location_layer`: punt blau de posició actual.
- **`map_animator.dart`**: animació fluida del punt blau (sense rebots, amb `Timer.periodic` cancel·lable) i consolidació del track en dues capes cada `150 m` (`TrackThresholds.mapTrackConsolidationDistanceMeters`).
- **`calculations.dart`**, **`distance_utils.dart`**, **`geo_utils.dart`**, **`max_speed.dart`**, **`color_extensions.dart`** i **`lib/notifiers/helpers/thresholds.dart`**.

---

## Assets inclosos (`assets/`)
- Estils de mapa: `assets/osm_style.json`, `assets/osm_bright_offline.json`, `assets/world_offline_style.json`
- Mapa base mundial offline: `assets/mbtiles/world.mbtiles`
- Fonts i sprites MapLibre: `assets/glyphs.zip`, `assets/sprites/`
- Sons de navegació: `assets/sound/alarm_off_track.mp3`, `alarm_back_on_track.mp3`, `alarm_track_end_1.mp3`, `alarm_track_end_2.mp3`, `alarm_reverse_direction_1.mp3`, `alarm_reverse_direction_2.mp3`

---

## Dependències principals (`pubspec.yaml`)
- **Estat i mapa**: `flutter_riverpod`, `maplibre_gl`
- **GPS i permisos**: `geolocator`, `permission_handler`, `path_provider`, `shared_preferences`
- **GPX i àudio**: `gpx`, `xml`, `share_plus`, `audioplayers`, `archive`
- **Preparades per al backend Django i cua offline**: `http`, `sqflite`, `flutter_secure_storage`

---

## Comandes útils

```bash
# Instal·lar dependències
flutter pub get

# Anàlisi estàtica
flutter analyze

# Executar tests
flutter test

# Compilar APK de depuració
flutter build apk --debug
```

---

## Pròxims passos (vegeu [GUIO_NOVA_APP.md](GUIO_NOVA_APP.md))
1. **Backend Django**: autenticació JWT, grups excursionistes, sortides/rutes GPX i recepció en lot de punts (`POST /api/outings/{id}/points/`).
2. **UI de Cordada**: pantalla de login, llista de grups/sortides i pantalla principal del mapa connectada a `setupCoreMapLayers` i `MapAnimator`.
3. **Cua offline SQLite**: guardar els punts captats en local i sincronitzar-los cada *X* segons amb Django.
4. **Localització de companys**: *polling* de les últimes posicions del grup i càrrega del recorregut d'un company seleccionat al mapa.
