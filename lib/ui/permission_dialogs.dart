import 'package:flutter/material.dart';

import 'package:cordada/l10n/app_localizations.dart';
import 'package:cordada/theme/app_colors.dart';

/// Modals explicatius previs a cada petició de permís GPS i notificacions.
abstract final class PermissionDialogs {
  static Future<bool?> _showModal({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
    required String confirmLabel,
    String? cancelLabel,
    bool barrierDismissible = false,
  }) {
    final theme = Theme.of(context);
    return showDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(icon, color: iconColor, size: 28),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
        ),
        actions: [
          if (cancelLabel != null)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(cancelLabel),
            ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  static Future<bool?> showGpsDisabledDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _showModal(
      context: context,
      icon: Icons.location_off_rounded,
      iconColor: AppColors.warning,
      title: l10n.gpsDisabledTitle,
      message: l10n.gpsDisabledMessage,
      confirmLabel: l10n.openSettings,
      cancelLabel: l10n.cancel,
    );
  }

  static Future<bool?> showBasicLocationExplanation(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _showModal(
      context: context,
      icon: Icons.my_location_rounded,
      iconColor: Theme.of(context).colorScheme.primary,
      title: l10n.permissionBasicLocationTitle,
      message: l10n.permissionBasicLocationMessage,
      confirmLabel: l10n.continueAction,
      cancelLabel: l10n.cancel,
    );
  }

  static Future<bool?> showBackgroundLocationExplanation(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _showModal(
      context: context,
      icon: Icons.gps_fixed_rounded,
      iconColor: Theme.of(context).colorScheme.primary,
      title: l10n.permissionBackgroundTitle,
      message: l10n.permissionBackgroundMessage,
      confirmLabel: l10n.continueAction,
      cancelLabel: l10n.cancel,
    );
  }

  static Future<bool?> showLocationSettingsDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _showModal(
      context: context,
      icon: Icons.settings_applications_rounded,
      iconColor: AppColors.warning,
      title: l10n.permissionBackgroundSettingsTitle,
      message: l10n.permissionBackgroundSettingsMessage,
      confirmLabel: l10n.openSettings,
      cancelLabel: l10n.cancel,
    );
  }

  static Future<bool?> showNotificationPermissionExplanation(
    BuildContext context,
  ) {
    final l10n = AppLocalizations.of(context)!;
    return _showModal(
      context: context,
      icon: Icons.notifications_active_rounded,
      iconColor: Theme.of(context).colorScheme.primary,
      title: l10n.permissionNotificationsTitle,
      message: l10n.permissionNotificationsMessage,
      confirmLabel: l10n.continueAction,
      cancelLabel: l10n.cancel,
    );
  }
}
