# Estat actual de Cordada

## 1. Què permet fer amb el codi actual?

* **A la pràctica (el que veuràs si l'obres ara):** **res de Cordada encara.** El punt d'entrada [`lib/main.dart`](lib/main.dart) continua sent la plantilla per defecte de Flutter (*Flutter Demo Home Page* amb el comptador de clics). Encara no hi ha cap pantalla ni widget d'interfície connectat.
* **Per sota (nucli ja preparat, pendent de connectar a la UI):**
  * **GPS en segon pla a Android:** servei natiu en primer pla ([`TrackingService.kt`](android/app/src/main/kotlin/app/antuanjoseff/cordada/TrackingService.kt), [`TrackingPlugin.kt`](android/app/src/main/kotlin/app/antuanjoseff/cordada/TrackingPlugin.kt), [`MainActivity.kt`](android/app/src/main/kotlin/app/antuanjoseff/cordada/MainActivity.kt)) i permisos configurats a [`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml).
  * **Estat i lògica (Riverpod):** captura de posició ([`location_notifier.dart`](lib/notifiers/location_notifier.dart)), gravació de track propi amb càlcul de distància i desnivell ([`recording_notifier.dart`](lib/notifiers/recording_notifier.dart)), càrrega de ruta guia ([`imported_track_notifier.dart`](lib/notifiers/imported_track_notifier.dart)) i avisos de fora de ruta/retorn/final ([`navigation_notifier.dart`](lib/notifiers/navigation_notifier.dart)).
  * **Serveis i mapa:** importació/exportació GPX ([`gpx_import_service.dart`](lib/services/gpx_import_service.dart), [`gpx_exporter.dart`](lib/services/gpx_exporter.dart)), sons d'avís ([`navigation_sounds.dart`](lib/services/navigation_sounds.dart)), capes de MapLibre i animació ([`map_layers.dart`](lib/utils/map_layers.dart), [`map_animator.dart`](lib/utils/map_animator.dart)), i els *assets* offline (`assets/mbtiles/world.mbtiles`, estils i àudios).
* **Què falta:** tota la interfície d'usuari (mapa, controls de gravació, login, grups/sortides), el backend Django, la cua offline amb SQLite i la sincronització/localització de companys (vegeu [`README.md`](README.md)).

---

## 2. Ja compila?

* **Codi Dart:** **sí, sense cap error.** L'anàlisi estàtica retorna **0 errors** (només 1 *warning* d'una funció sense ús a [`map_animator.dart`](lib/utils/map_animator.dart) línia 65 i 6 *infos* de comentaris a [`offline_maps_service.dart`](lib/services/offline_maps_service.dart) línies 57–58).
* **APK d'Android (Kotlin/Gradle):** encara no hi ha cap APK generat a `build/`, i la compilació Gradle/nativa d'Android queda pendent de verificar amb `flutter build apk --debug`.

---

## 3. Es pot instal·lar al mòbil?

* **En Android, tècnicament sí** (amb `flutter run` via USB o compilant `flutter build apk --debug` i instal·lant l'APK), **però ara mateix només es veuria la pantalla del comptador de Flutter**; no es pot veure el mapa ni gravar cap ruta fins que no es connecti una primera pantalla a [`lib/main.dart`](lib/main.dart).
* **En iOS:** des de Linux no es pot compilar, i a més la capa nativa de GPS en segon pla només està implementada per a Android.
