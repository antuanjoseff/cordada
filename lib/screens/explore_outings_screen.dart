import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:cordada/l10n/app_localizations.dart';
import 'package:cordada/models/outing.dart';
import 'package:cordada/notifiers/outings_notifier.dart';
import 'package:cordada/services/api_client.dart';
import 'package:cordada/theme/app_colors.dart';
import 'package:cordada/widgets/elevation_profile_modal.dart';

/// Pestanya "Explorar": mostra les sortides programades del Grup Excursionista
/// al qual pertany l'usuari loginat i permet carregar la ruta al mapa.
class ExploreOutingsScreen extends ConsumerStatefulWidget {
  const ExploreOutingsScreen({super.key});

  @override
  ConsumerState<ExploreOutingsScreen> createState() =>
      _ExploreOutingsScreenState();
}

class _ExploreOutingsScreenState extends ConsumerState<ExploreOutingsScreen> {
  int? _loadingOutingId;

  Future<void> _onLoadOnMap(Outing outing) async {
    final l10n = AppLocalizations.of(context)!;
    if (!outing.ruta.teTracat) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.routeNoTrackAvailable)),
      );
      return;
    }

    setState(() => _loadingOutingId = outing.id);
    try {
      final loaded =
          await ref.read(outingsProvider.notifier).loadOutingOnMap(outing.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            loaded ? l10n.routeLoadedOnMap : l10n.routeNoTrackAvailable,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.isNetworkError ? l10n.networkError : l10n.outingsLoadError,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loadingOutingId = null);
      }
    }
  }

  String _difficultyLabel(AppLocalizations l10n, String code) {
    switch (code) {
      case 'facil':
        return l10n.difficultyEasy;
      case 'dificil':
        return l10n.difficultyHard;
      case 'molt_dificil':
        return l10n.difficultyVeryHard;
      default:
        return l10n.difficultyModerate;
    }
  }

  (String, Color) _statusBadge(AppLocalizations l10n, String status) {
    switch (status) {
      case 'en_curs':
        return (l10n.statusActive, AppColors.success);
      case 'finalitzada':
        return (l10n.statusFinished, Colors.grey);
      case 'cancel_lada':
        return (l10n.statusCancelled, AppColors.danger);
      default:
        return (l10n.statusPlanned, AppColors.primary);
    }
  }

  String _formatDate(String isoDate, String? horaInici) {
    final parts = isoDate.split('-');
    final formattedDate =
        parts.length == 3 ? '${parts[2]}/${parts[1]}/${parts[0]}' : isoDate;
    if (horaInici != null && horaInici.length >= 5) {
      return '$formattedDate · ${horaInici.substring(0, 5)} h';
    }
    return formattedDate;
  }

  String _formatDistanceKm(int meters) {
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final outingsAsync = ref.watch(outingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.exploreOutingsTitle),
        actions: [
          IconButton(
            tooltip: l10n.retry,
            onPressed: () => ref.read(outingsProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: outingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 56,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  err is ApiException && err.isNetworkError
                      ? l10n.networkError
                      : l10n.outingsLoadError,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: () => ref.read(outingsProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
        data: (outings) {
          if (outings.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => ref.read(outingsProvider.notifier).refresh(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  const SizedBox(height: 80),
                  Icon(
                    Icons.explore_outlined,
                    size: 64,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.outingsEmptyTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.outingsEmptySubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.read(outingsProvider.notifier).refresh(),
            child: ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: outings.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final outing = outings[index];
                final (statusText, statusColor) =
                    _statusBadge(l10n, outing.estat);
                final isLoadingThis = _loadingOutingId == outing.id;

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                outing.grup.nom,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withAlpha(30),
                                borderRadius:
                                    BorderRadius.circular(AppRadii.pill),
                              ),
                              child: Text(
                                statusText,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                outing.titolEfectiu,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            TextButton(
                              onPressed: () {
                                if (!outing.ruta.teTracat) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(l10n.routeNoTrackAvailable),
                                    ),
                                  );
                                  return;
                                }
                                showElevationProfileModal(
                                  context,
                                  outing: outing,
                                  loadDetail: () => ref
                                      .read(outingsServiceProvider)
                                      .fetchOutingDetail(outing.id),
                                );
                              },
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(l10n.elevationButton),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 14,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatDate(outing.dataSortida, outing.horaInici),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        if (outing.descripcio.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            outing.descripcio,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm + 2),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          children: [
                            if (outing.ruta.distanciaM != null)
                              _StatChip(
                                icon: Icons.straighten_rounded,
                                label: _formatDistanceKm(
                                  outing.ruta.distanciaM!,
                                ),
                              ),
                            if (outing.ruta.desnivellPositiuM != null)
                              _StatChip(
                                icon: Icons.trending_up_rounded,
                                label: '+${outing.ruta.desnivellPositiuM} m',
                              ),
                            _StatChip(
                              icon: Icons.terrain_rounded,
                              label: _difficultyLabel(
                                l10n,
                                outing.ruta.dificultat,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: isLoadingThis
                                ? null
                                : () => _onLoadOnMap(outing),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: isLoadingThis
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.map_outlined, size: 17),
                            label: Text(l10n.loadRouteOnMap),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withAlpha(140),
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
