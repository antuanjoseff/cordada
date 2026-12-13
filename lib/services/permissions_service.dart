import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:cordada/ui/permission_dialogs.dart';

enum GpsPermissionStatus { ok, gpsOff, permissionDenied }

/// Gestió de permisos GPS (en ús, en segon pla i notificacions foreground)
/// seguint el flux de `strackrec` amb modal informatiu previ a cada petició.
class PermissionsService {
  static Future<GpsPermissionStatus> checkGpsAndPermissions() async {
    final gpsEnabled = await Geolocator.isLocationServiceEnabled();
    if (!gpsEnabled) return GpsPermissionStatus.gpsOff;

    final permission = await Geolocator.checkPermission();
    if (permission != LocationPermission.always) {
      return GpsPermissionStatus.permissionDenied;
    }

    return GpsPermissionStatus.ok;
  }

  /// Flux del primer ús del mapa: comprova GPS encès i demana localització en ús
  /// mostrant abans un modal informatiu.
  static Future<bool> ensureBasicLocationWithDialog(
    BuildContext context,
  ) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (!context.mounted) return false;
      final goSettings = await PermissionDialogs.showGpsDisabledDialog(context);
      if (goSettings == true) {
        await Geolocator.openLocationSettings();
      }
      return false;
    }

    final status = await Permission.locationWhenInUse.status;
    if (status.isGranted) return true;

    if (status.isPermanentlyDenied) {
      if (!context.mounted) return false;
      final goSettings =
          await PermissionDialogs.showLocationSettingsDialog(context);
      if (goSettings == true) {
        await openAppSettings();
      }
      return false;
    }

    if (!context.mounted) return false;
    final proceed =
        await PermissionDialogs.showBasicLocationExplanation(context);
    if (proceed != true) return false;

    final result = await Permission.locationWhenInUse.request();
    return result.isGranted;
  }

  /// Flux en iniciar gravació:
  /// 1) GPS encès + localització en ús
  /// 2) Modal + permís SEMPRE (`locationAlways`) per gravar en segon pla
  /// 3) Modal + permís de notificacions (Android 13+, servei foreground)
  static Future<bool> ensureRecordingPermissionsWithDialogs(
    BuildContext context,
  ) async {
    final basicOk = await ensureBasicLocationWithDialog(context);
    if (!basicOk) return false;

    if (Platform.isAndroid) {
      if (!context.mounted) return false;
      final bgOk = await _ensureBackgroundLocationWithDialog(context);
      if (!bgOk) return false;

      if (!context.mounted) return false;
      final notifOk = await _ensureNotificationsWithDialog(context);
      if (!notifOk) return false;
    }

    return true;
  }

  static Future<bool> _ensureBackgroundLocationWithDialog(
    BuildContext context,
  ) async {
    final status = await Permission.locationAlways.status;
    if (status.isGranted) return true;

    if (status.isPermanentlyDenied) {
      if (!context.mounted) return false;
      final goSettings =
          await PermissionDialogs.showLocationSettingsDialog(context);
      if (goSettings == true) {
        await openAppSettings();
      }
      return false;
    }

    if (!context.mounted) return false;
    final proceed =
        await PermissionDialogs.showBackgroundLocationExplanation(context);
    if (proceed != true) return false;

    final res = await Permission.locationAlways.request();
    return res.isGranted;
  }

  static Future<bool> _ensureNotificationsWithDialog(
    BuildContext context,
  ) async {
    if (!Platform.isAndroid) return true;

    final status = await Permission.notification.status;
    if (status.isGranted) return true;

    if (!context.mounted) return false;
    final proceed =
        await PermissionDialogs.showNotificationPermissionExplanation(context);
    if (proceed != true) return false;

    final res = await Permission.notification.request();
    return res.isGranted;
  }
}
