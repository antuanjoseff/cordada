import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'package:cordada/l10n/app_localizations.dart';
import 'package:cordada/models/gps_permission.dart';
import 'package:cordada/models/track.dart';
import 'package:cordada/models/user_position.dart';
import 'package:cordada/notifiers/imported_track_notifier.dart';
import 'package:cordada/notifiers/location_notifier.dart';
import 'package:cordada/notifiers/permissions_notifier.dart';
import 'package:cordada/notifiers/recording_notifier.dart';
import 'package:cordada/services/permissions_service.dart';
import 'package:cordada/theme/app_colors.dart';
import 'package:cordada/utils/map_animator.dart';
import 'package:cordada/utils/map_layers.dart';

/// Pantalla principal post-login: mapa MapLibre a pantalla completa (excepte
/// AppBar i menú inferior) amb posició GPS en temps real i gravació de tracks.
class MapRecordingScreen extends ConsumerStatefulWidget {
  const MapRecordingScreen({super.key});

  @override
  ConsumerState<MapRecordingScreen> createState() => _MapRecordingScreenState();
}

class _MapRecordingScreenState extends ConsumerState<MapRecordingScreen>
    with WidgetsBindingObserver {
  static const LatLng _defaultCenter = LatLng(41.72, 1.82); // Catalunya
  static const double _defaultZoom = 8.0;
  static const double _trackingZoom = 15.5;

  MapLibreMapController? _mapController;
  MapAnimator? _mapAnimator;
  bool _styleReady = false;
  bool _userMovedMap = false;
  bool _hasCenteredOnFirstFix = false;
  bool _isForeground = true;
  bool _permissionFlowRequested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initLocationOnFirstOpen();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _mapAnimator?.suspend();
    ref.read(locationProvider.notifier).saveCurrentPositionToPrefs();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isForeground = state == AppLifecycleState.resumed;
    if (_isForeground) {
      ref.read(permissionsProvider.notifier).checkPermissions();
      ref.read(permissionsProvider.notifier).checkServiceStatus();
    } else {
      ref.read(locationProvider.notifier).saveCurrentPositionToPrefs();
    }
  }

  Future<void> _initLocationOnFirstOpen() async {
    if (_permissionFlowRequested || !mounted) return;
    _permissionFlowRequested = true;

    await ref.read(locationProvider.notifier).loadCachePositionFromPrefs();
    if (!mounted) return;

    final granted =
        await PermissionsService.ensureBasicLocationWithDialog(context);
    if (!mounted) return;

    await ref.read(permissionsProvider.notifier).checkPermissions();
    if (granted) {
      await ref.read(locationProvider.notifier).startGps();
    }
  }

  Future<void> _onStyleLoaded() async {
    final controller = _mapController;
    if (controller == null || !mounted) return;

    await setupCoreMapLayers(controller, isCurrent: () => mounted);
    if (!mounted) return;

    _mapAnimator = MapAnimator(controller);
    _styleReady = true;

    final currentPos = ref.read(locationProvider);
    if (currentPos != null) {
      setUserLocationGeometry(
        controller,
        currentPos.position.latitude,
        currentPos.position.longitude,
      );
      if (!_hasCenteredOnFirstFix) {
        _hasCenteredOnFirstFix = true;
        await controller.moveCamera(
          CameraUpdate.newLatLngZoom(currentPos.position, _trackingZoom),
        );
      }
    }

    final importedTrack = ref.read(importedTrackProvider).track;
    if (importedTrack != null && importedTrack.coordinates.isNotEmpty) {
      setImportedTrackGeometry(controller, importedTrack.coordinates);
    }

    final currentTrack = ref.read(trackRecordingProvider);
    if (currentTrack.coordinates.isNotEmpty) {
      _mapAnimator?.updateFromTrack(
        currentTrack,
        _userMovedMap,
        isForeground: _isForeground,
      );
    }
  }

  Future<void> _centerOnUser() async {
    final pos = ref.read(locationProvider);
    final controller = _mapController;
    if (pos == null || controller == null) {
      final granted =
          await PermissionsService.ensureBasicLocationWithDialog(context);
      if (granted) {
        await ref.read(locationProvider.notifier).startGps();
      }
      return;
    }

    setState(() {
      _userMovedMap = false;
    });
    await controller.animateCamera(
      CameraUpdate.newLatLngZoom(pos.position, _trackingZoom),
    );
  }

  Future<void> _handleStartRecording() async {
    final granted =
        await PermissionsService.ensureRecordingPermissionsWithDialogs(context);
    if (!mounted) return;

    await ref.read(permissionsProvider.notifier).checkPermissions();
    if (!granted) return;

    await ref.read(locationProvider.notifier).startGps();
    _mapAnimator?.clear();
    setState(() {
      _userMovedMap = false;
    });
    ref.read(trackRecordingProvider.notifier).startRecording();
  }

  Future<void> _handleStopRecording() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.stopRecordingConfirmTitle),
        content: Text(l10n.stopRecordingConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.stopRecording),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(trackRecordingProvider.notifier).stopRecording();
    }
  }

  String _formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(2)} km';
    }
    return '${meters.toStringAsFixed(0)} m';
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final track = ref.watch(trackRecordingProvider);
    final position = ref.watch(locationProvider);

    ref.listen<UserPosition?>(locationProvider, (prev, next) {
      if (next == null || !_styleReady || _mapController == null) return;
      _mapAnimator?.animateUserPosition(
        next.position,
        isForeground: _isForeground,
      );
      if (!_hasCenteredOnFirstFix && next.accuracy < 500) {
        _hasCenteredOnFirstFix = true;
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(next.position, _trackingZoom),
        );
      }
    });

    ref.listen<Track>(trackRecordingProvider, (prev, next) {
      if (!_styleReady || _mapAnimator == null) return;
      _mapAnimator!.updateFromTrack(
        next,
        _userMovedMap,
        isForeground: _isForeground,
      );
    });

    ref.listen<PlannedRouteState>(importedTrackProvider, (prev, next) {
      if (!_styleReady || _mapController == null) return;
      final coords = next.track?.coordinates ?? const [];
      setImportedTrackGeometry(_mapController!, coords);
      if (coords.isNotEmpty) {
        final start = LatLng(coords.first[1], coords.first[0]);
        setState(() => _userMovedMap = true);
        _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(start, 13.5),
        );
      }
    });

    ref.listen<GpsPermissionState>(permissionsProvider, (prev, next) {
      if (next.shouldResumeRecording &&
          ref.read(trackRecordingProvider).recordingState ==
              RecordingState.paused) {
        ref.read(trackRecordingProvider.notifier).resumeRecording();
        ref.read(permissionsProvider.notifier).consumeRecordingSignal();
      }
    });

    final isRecording = track.recordingState == RecordingState.recording;
    final isPaused = track.recordingState == RecordingState.paused;
    final isSessionActive = isRecording || isPaused;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          if (isSessionActive)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: Chip(
                visualDensity: VisualDensity.compact,
                backgroundColor: isRecording
                    ? AppColors.recordingActive
                    : AppColors.recordingPaused,
                side: BorderSide.none,
                avatar: Icon(
                  isRecording ? Icons.fiber_manual_record : Icons.pause,
                  size: 14,
                  color: Colors.white,
                ),
                label: Text(
                  isRecording
                      ? l10n.recordingActiveLabel
                      : l10n.recordingPausedLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          // Mapa MapLibre a pantalla completa
          Positioned.fill(
            child: Listener(
              onPointerMove: (_) {
                if (!_userMovedMap) {
                  setState(() => _userMovedMap = true);
                }
              },
              child: MapLibreMap(
                styleString: 'assets/osm_style.json',
                initialCameraPosition: CameraPosition(
                  target: position?.position ?? _defaultCenter,
                  zoom: position != null ? _trackingZoom : _defaultZoom,
                ),
                myLocationEnabled: false,
                compassEnabled: true,
                rotateGesturesEnabled: true,
                tiltGesturesEnabled: false,
                onMapCreated: (controller) {
                  _mapController = controller;
                },
                onStyleLoadedCallback: _onStyleLoaded,
              ),
            ),
          ),

          // targeta superior de mètriques mentre es grava
          if (isSessionActive)
            Positioned(
              top: AppSpacing.md,
              left: AppSpacing.md,
              right: AppSpacing.md,
              child: Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm + 4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _MetricItem(
                        label: l10n.distanceLabel,
                        value: _formatDistance(track.distance),
                      ),
                      _MetricItem(
                        label: l10n.ascentLabel,
                        value: '${track.ascent.toStringAsFixed(0)} m',
                      ),
                      _MetricItem(
                        label: l10n.durationLabel,
                        value: _formatDuration(track.duration),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else if (position == null)
            Positioned(
              top: AppSpacing.md,
              left: AppSpacing.md,
              right: AppSpacing.md,
              child: Center(
                child: Card(
                  elevation: 3,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          l10n.gpsSignalWaiting,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Botó flotant per centrar el mapa a la posició GPS
          Positioned(
            right: AppSpacing.md,
            bottom: 84,
            child: FloatingActionButton.small(
              heroTag: 'center_location_fab',
              tooltip: l10n.centerOnLocationTooltip,
              onPressed: _centerOnUser,
              child: Icon(
                _userMovedMap
                    ? Icons.location_searching_rounded
                    : Icons.my_location_rounded,
              ),
            ),
          ),

          // Controls inferiors de gravació sobre el mapa
          Positioned(
            left: AppSpacing.md,
            right: AppSpacing.md,
            bottom: AppSpacing.md,
            child: isSessionActive
                ? Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            if (isRecording) {
                              ref
                                  .read(trackRecordingProvider.notifier)
                                  .pauseRecording();
                            } else {
                              ref
                                  .read(trackRecordingProvider.notifier)
                                  .resumeRecording();
                            }
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: isRecording
                                ? AppColors.recordingPaused
                                : theme.colorScheme.primary,
                          ),
                          icon: Icon(
                            isRecording
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            isRecording
                                ? l10n.pauseRecording
                                : l10n.resumeRecording,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      FilledButton.icon(
                        onPressed: _handleStopRecording,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.recordingActive,
                        ),
                        icon: const Icon(Icons.stop_rounded),
                        label: Text(l10n.stopRecording),
                      ),
                    ],
                  )
                : FilledButton.icon(
                    onPressed: _handleStartRecording,
                    icon: const Icon(Icons.fiber_manual_record_rounded),
                    label: Text(l10n.startRecording),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final String label;
  final String value;

  const _MetricItem({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
