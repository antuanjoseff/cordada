import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'package:cordada/l10n/app_localizations.dart';
import 'package:cordada/models/gps_permission.dart';
import 'package:cordada/models/track.dart';
import 'package:cordada/models/user_position.dart';
import 'package:cordada/notifiers/helpers/thresholds.dart';
import 'package:cordada/notifiers/imported_track_notifier.dart';
import 'package:cordada/notifiers/location_notifier.dart';
import 'package:cordada/notifiers/outings_notifier.dart';
import 'package:cordada/notifiers/permissions_notifier.dart';
import 'package:cordada/notifiers/recording_notifier.dart';
import 'package:cordada/notifiers/track_sync_notifier.dart';
import 'package:cordada/services/permissions_service.dart';
import 'package:cordada/theme/app_colors.dart';
import 'package:cordada/utils/map_animator.dart';
import 'package:cordada/utils/map_layers.dart';
import 'package:cordada/widgets/outing_selector_modal.dart';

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
  bool _smartCenterEnabled = true;
  bool _isProgrammaticMove = false;
  LatLng? _lastCameraCenter;
  bool _hasCenteredOnFirstFix = false;
  bool _isForeground = true;
  bool _permissionFlowRequested = false;
  bool _showRecordingSubmenu = false;
  Timer? _submenuHideTimer;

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
    _submenuHideTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _mapAnimator?.suspend();
    ref.read(locationProvider.notifier).saveCurrentPositionToPrefs();
    super.dispose();
  }

  void _revealRecordingSubmenu() {
    _submenuHideTimer?.cancel();
    if (!_showRecordingSubmenu) {
      setState(() => _showRecordingSubmenu = true);
    }
    _submenuHideTimer = Timer(TrackThresholds.submenuAutoHideDelay, () {
      if (mounted && _showRecordingSubmenu) {
        setState(() => _showRecordingSubmenu = false);
      }
    });
  }

  void _hideRecordingSubmenu() {
    _submenuHideTimer?.cancel();
    if (_showRecordingSubmenu) {
      setState(() => _showRecordingSubmenu = false);
    }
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

  Future<void> _animateCameraProgrammatically(
    CameraUpdate update, {
    LatLng? targetCenter,
  }) async {
    final controller = _mapController;
    if (controller == null || !_styleReady || !_isForeground) return;
    _isProgrammaticMove = true;
    if (targetCenter != null) {
      _lastCameraCenter = targetCenter;
    }
    try {
      await controller.animateCamera(update);
    } catch (_) {
      // Ignora errors si el mapa s'està destruint o en segon pla.
    } finally {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          _isProgrammaticMove = false;
        }
      });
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
        _isProgrammaticMove = true;
        _lastCameraCenter = currentPos.position;
        await controller.moveCamera(
          CameraUpdate.newLatLngZoom(currentPos.position, _trackingZoom),
        );
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) _isProgrammaticMove = false;
        });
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
        !_smartCenterEnabled,
        isForeground: _isForeground,
      );
    }
  }

  Future<void> _enableSmartCenter() async {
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
      _smartCenterEnabled = true;
    });
    final currentZoom = controller.cameraPosition?.zoom ?? _trackingZoom;
    final targetZoom = currentZoom < 14.0 ? _trackingZoom : currentZoom;
    await _animateCameraProgrammatically(
      CameraUpdate.newLatLngZoom(pos.position, targetZoom),
      targetCenter: pos.position,
    );
  }

  Future<void> _handleStartRecording() async {
    _hideRecordingSubmenu();
    // 1. Si no hi ha cap sortida seleccionada, mostrem selector ràpid de les
    //    sortides actives del grup perquè el track s'enviï al backend.
    if (ref.read(selectedOutingProvider) == null) {
      final selection = await showQuickOutingSelectorModal(context);
      if (!mounted || selection == null) return;

      if (selection is OutingSelected) {
        ref.read(selectedOutingProvider.notifier).setOuting(selection.outing);
        if (selection.outing.ruta.teTracat) {
          // Carreguem la ruta planificada al mapa en segon pla sense bloquejar
          ref.read(outingsProvider.notifier).loadOutingOnMap(selection.outing.id);
        }
      }
    }

    if (!mounted) return;
    final granted =
        await PermissionsService.ensureRecordingPermissionsWithDialogs(context);
    if (!mounted) return;

    await ref.read(permissionsProvider.notifier).checkPermissions();
    if (!granted) return;

    await ref.read(locationProvider.notifier).startGps();
    _mapAnimator?.clear();
    setState(() {
      _smartCenterEnabled = true;
    });
    final currentPos = ref.read(locationProvider);
    if (currentPos != null) {
      await _animateCameraProgrammatically(
        CameraUpdate.newLatLngZoom(currentPos.position, _trackingZoom),
        targetCenter: currentPos.position,
      );
    }
    ref.read(trackRecordingProvider.notifier).startRecording();
  }

  Future<void> _handleStopRecording() async {
    _hideRecordingSubmenu();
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
    final activeOuting = ref.watch(selectedOutingProvider);
    final syncState = ref.watch(trackSyncProvider);
    final isFullScreen = ref.watch(mapFullScreenProvider);

    ref.listen<UserPosition?>(locationProvider, (prev, next) {
      if (next == null || !_styleReady || _mapController == null) return;
      _mapAnimator?.animateUserPosition(
        next.position,
        isForeground: _isForeground,
      );

      final isRealSignal = next.accuracy < 500;
      if (!_hasCenteredOnFirstFix && isRealSignal) {
        _hasCenteredOnFirstFix = true;
        _animateCameraProgrammatically(
          CameraUpdate.newLatLngZoom(next.position, _trackingZoom),
          targetCenter: next.position,
        );
        return;
      }

      final recState = ref.read(trackRecordingProvider).recordingState;
      // Quan s'està gravant, MapAnimator ja gestiona el SmartCenter al final
      // de cada segment animat; aquí només centrem en repòs (idle).
      if (_smartCenterEnabled &&
          !_isProgrammaticMove &&
          _isForeground &&
          isRealSignal &&
          recState == RecordingState.idle) {
        final distSinceLastMove = _lastCameraCenter == null
            ? 999.0
            : Geolocator.distanceBetween(
                _lastCameraCenter!.latitude,
                _lastCameraCenter!.longitude,
                next.position.latitude,
                next.position.longitude,
              );
        if (distSinceLastMove > 3.0) {
          _animateCameraProgrammatically(
            CameraUpdate.newLatLng(next.position),
            targetCenter: next.position,
          );
        }
      }
    });

    ref.listen<Track>(trackRecordingProvider, (prev, next) {
      if (!_styleReady || _mapAnimator == null) return;
      _mapAnimator!.updateFromTrack(
        next,
        !_smartCenterEnabled,
        isForeground: _isForeground,
      );
    });

    ref.listen<PlannedRouteState>(importedTrackProvider, (prev, next) {
      if (!_styleReady || _mapController == null) return;
      final coords = next.track?.coordinates ?? const [];
      setImportedTrackGeometry(_mapController!, coords);
      if (coords.isNotEmpty) {
        final start = LatLng(coords.first[1], coords.first[0]);
        setState(() => _smartCenterEnabled = false);
        _animateCameraProgrammatically(
          CameraUpdate.newLatLngZoom(start, 13.5),
          targetCenter: start,
        );
      }
    });

    ref.listen<int>(recordSubmenuTriggerProvider, (prev, next) {
      if (prev != null && next > prev) {
        _revealRecordingSubmenu();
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
      appBar: isFullScreen
          ? null
          : AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.appTitle),
                  if (activeOuting != null)
                    Text(
                      activeOuting.titolEfectiu,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: Colors.white70,
                      ),
                    ),
                ],
              ),
              actions: [
                if (syncState.pendingCount > 0 || syncState.isSyncing)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: IconButton(
                      tooltip: syncState.isSyncing
                          ? l10n.syncingLabel
                          : l10n.pendingSyncLabel(syncState.pendingCount),
                      onPressed: syncState.isSyncing
                          ? null
                          : () =>
                              ref.read(trackSyncProvider.notifier).syncNow(),
                      icon: Badge(
                        isLabelVisible: syncState.pendingCount > 0,
                        label: Text('${syncState.pendingCount}'),
                        child: Icon(
                          syncState.isSyncing
                              ? Icons.cloud_sync_rounded
                              : Icons.cloud_upload_outlined,
                        ),
                      ),
                    ),
                  ),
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
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) {
                if (_isProgrammaticMove || isFullScreen) return;
                if (_smartCenterEnabled) {
                  setState(() => _smartCenterEnabled = false);
                }
              },
              child: MapLibreMap(
                styleString: 'assets/osm_style.json',
                trackCameraPosition: true,
                initialCameraPosition: CameraPosition(
                  target: position?.position ?? _defaultCenter,
                  zoom: position != null ? _trackingZoom : _defaultZoom,
                ),
                myLocationEnabled: false,
                compassEnabled: !isFullScreen,
                rotateGesturesEnabled: true,
                tiltGesturesEnabled: false,
                onMapLongClick: (_, _) {
                  _hideRecordingSubmenu();
                  ref.read(mapFullScreenProvider.notifier).setFullScreen(true);
                },
                onMapClick: (_, _) {
                  if (ref.read(mapFullScreenProvider)) {
                    ref
                        .read(mapFullScreenProvider.notifier)
                        .setFullScreen(false);
                  }
                },
                onMapCreated: (controller) {
                  _mapController = controller;
                },
                onStyleLoadedCallback: _onStyleLoaded,
              ),
            ),
          ),

          // targeta superior de mètriques mentre es grava
          if (!isFullScreen && isSessionActive)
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
          else if (!isFullScreen && position == null)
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

          // Botó SmartCenter: només visible quan l'usuari ha mogut el mapa (pan/zoom)
          if (!isFullScreen && !_smartCenterEnabled)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              right: AppSpacing.md,
              bottom: _showRecordingSubmenu ? 84 : AppSpacing.md,
              child: FloatingActionButton.small(
                heroTag: 'smart_center_fab',
                tooltip: l10n.centerOnLocationTooltip,
                onPressed: _enableSmartCenter,
                child: const Icon(Icons.gps_fixed_rounded),
              ),
            ),

          // Submenú de gravació: apareix en prémer "Gravar" i fa fade out automàtic
          if (!isFullScreen)
            Positioned(
            left: AppSpacing.md,
            right: AppSpacing.md,
            bottom: AppSpacing.md,
            child: AnimatedOpacity(
              opacity: _showRecordingSubmenu ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut,
              child: IgnorePointer(
                ignoring: !_showRecordingSubmenu,
                child: isSessionActive
                    ? Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                _revealRecordingSubmenu();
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
