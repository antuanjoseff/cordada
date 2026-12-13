import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:cordada/l10n/app_localizations.dart';
import 'package:cordada/models/outing.dart';
import 'package:cordada/notifiers/outings_notifier.dart';
import 'package:cordada/theme/app_colors.dart';

/// Resultat del selector ràpid de sortida abans d'iniciar una gravació.
sealed class OutingSelectionResult {
  const OutingSelectionResult();
}

class OutingSelected extends OutingSelectionResult {
  final Outing outing;
  const OutingSelected(this.outing);
}

class RecordLocalOnly extends OutingSelectionResult {
  const RecordLocalOnly();
}

/// Mostra un modal inferior amb les sortides actives/planificades del grup
/// perquè l'usuari triï quina sortida vol gravar i sincronitzar.
Future<OutingSelectionResult?> showQuickOutingSelectorModal(
  BuildContext context,
) {
  return showModalBottomSheet<OutingSelectionResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => const _OutingSelectorSheet(),
  );
}

class _OutingSelectorSheet extends ConsumerWidget {
  const _OutingSelectorSheet();

  String _formatDate(String isoDate, String? horaInici) {
    final parts = isoDate.split('-');
    final d = parts.length == 3 ? '${parts[2]}/${parts[1]}/${parts[0]}' : isoDate;
    if (horaInici != null && horaInici.length >= 5) {
      return '$d · ${horaInici.substring(0, 5)} h';
    }
    return d;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final outingsAsync = ref.watch(outingsProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.groups_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.selectOutingTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.retry,
                  onPressed: () => ref.read(outingsProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            Text(
              l10n.selectOutingSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: outingsAsync.when(
                loading: () => const SizedBox(
                  height: 120,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(
                    l10n.outingsLoadError,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
                data: (outings) {
                  final active = outings
                      .where(
                        (o) =>
                            o.estat == 'planificada' || o.estat == 'en_curs',
                      )
                      .toList();

                  if (active.isEmpty) {
                    return Padding(
                      padding:
                          const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                      child: Text(
                        l10n.noActiveOutings,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: active.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, index) {
                      final outing = active[index];
                      final isLive = outing.estat == 'en_curs';
                      return Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isLive
                                ? AppColors.success.withAlpha(35)
                                : theme.colorScheme.primaryContainer,
                            child: Icon(
                              isLive
                                  ? Icons.directions_walk_rounded
                                  : Icons.event_rounded,
                              color: isLive
                                  ? AppColors.success
                                  : theme.colorScheme.primary,
                            ),
                          ),
                          title: Text(
                            outing.titolEfectiu,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${outing.grup.nom} · ${_formatDate(outing.dataSortida, outing.horaInici)}',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).pop(
                            OutingSelected(outing),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: () =>
                  Navigator.of(context).pop(const RecordLocalOnly()),
              icon: const Icon(Icons.offline_pin_outlined),
              label: Text(l10n.recordLocalOnly),
            ),
          ],
        ),
      ),
    );
  }
}
