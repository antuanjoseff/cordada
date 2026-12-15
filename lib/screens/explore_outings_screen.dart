import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:cordada/l10n/app_localizations.dart';
import 'package:cordada/models/outing.dart';
import 'package:cordada/notifiers/outings_notifier.dart';
import 'package:cordada/services/api_client.dart';
import 'package:cordada/theme/app_colors.dart';
import 'package:cordada/widgets/elevation_profile_modal.dart';

/// Pestanya "Explorar": mostra les sortides programades del Grup Excursionista
/// al qual pertany l'usuari loginat, organitzades per pestanyes, amb cerca,
/// filtres, perfil d'elevació i càrrega directa al mapa.
class ExploreOutingsScreen extends ConsumerStatefulWidget {
  const ExploreOutingsScreen({super.key});

  @override
  ConsumerState<ExploreOutingsScreen> createState() =>
      _ExploreOutingsScreenState();
}

class _ExploreOutingsScreenState extends ConsumerState<ExploreOutingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  int? _loadingOutingId;
  bool _isSearching = false;
  String _searchQuery = '';
  String? _selectedDifficulty;
  int? _selectedGroupId;
  int? _myGroupsSelectedId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _selectedDifficulty != null || _selectedGroupId != null;

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        _searchQuery = '';
      }
    });
    if (_isSearching) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    }
  }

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

  void _onOpenElevation(Outing outing) {
    final l10n = AppLocalizations.of(context)!;
    if (!outing.ruta.teTracat) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.routeNoTrackAvailable)),
      );
      return;
    }
    showElevationProfileModal(
      context,
      outing: outing,
      loadDetail: () =>
          ref.read(outingsServiceProvider).fetchOutingDetail(outing.id),
    );
  }

  List<HikingGroupSummary> _extractGroups(List<Outing> outings) {
    final seen = <int>{};
    final groups = <HikingGroupSummary>[];
    for (final outing in outings) {
      if (outing.grup.id != 0 && seen.add(outing.grup.id)) {
        groups.add(outing.grup);
      }
    }
    return groups;
  }

  List<Outing> _applySearchAndFilters(
    List<Outing> source, {
    int? overrideGroupId,
  }) {
    final query = _searchQuery.trim().toLowerCase();
    return source.where((outing) {
      if (_selectedDifficulty != null &&
          outing.ruta.dificultat != _selectedDifficulty) {
        return false;
      }
      final effectiveGroupId = overrideGroupId ?? _selectedGroupId;
      if (effectiveGroupId != null && outing.grup.id != effectiveGroupId) {
        return false;
      }
      if (query.isNotEmpty) {
        final inTitle = outing.titolEfectiu.toLowerCase().contains(query);
        final inGroup = outing.grup.nom.toLowerCase().contains(query);
        final inDesc = outing.descripcio.toLowerCase().contains(query);
        if (!inTitle && !inGroup && !inDesc) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _showFilterSheet(List<Outing> allOutings) async {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final groups = _extractGroups(allOutings);

    String? tempDifficulty = _selectedDifficulty;
    int? tempGroupId = _selectedGroupId;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.filterTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.filterDifficultyLabel,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        ChoiceChip(
                          label: Text(l10n.filterAllOption),
                          selected: tempDifficulty == null,
                          onSelected: (_) =>
                              setModalState(() => tempDifficulty = null),
                        ),
                        for (final entry in [
                          ('facil', l10n.difficultyEasy),
                          ('moderada', l10n.difficultyModerate),
                          ('dificil', l10n.difficultyHard),
                          ('molt_dificil', l10n.difficultyVeryHard),
                        ])
                          ChoiceChip(
                            label: Text(entry.$2),
                            selected: tempDifficulty == entry.$1,
                            onSelected: (selected) => setModalState(
                              () => tempDifficulty = selected ? entry.$1 : null,
                            ),
                          ),
                      ],
                    ),
                    if (groups.length > 1) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        l10n.filterGroupLabel,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          ChoiceChip(
                            label: Text(l10n.filterAllOption),
                            selected: tempGroupId == null,
                            onSelected: (_) =>
                                setModalState(() => tempGroupId = null),
                          ),
                          for (final group in groups)
                            ChoiceChip(
                              label: Text(group.nom),
                              selected: tempGroupId == group.id,
                              onSelected: (selected) => setModalState(
                                () => tempGroupId = selected ? group.id : null,
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setState(() {
                                _selectedDifficulty = null;
                                _selectedGroupId = null;
                              });
                              Navigator.of(sheetContext).pop();
                            },
                            child: Text(l10n.filterClearAction),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: FilledButton(
                            onPressed: () {
                              setState(() {
                                _selectedDifficulty = tempDifficulty;
                                _selectedGroupId = tempGroupId;
                              });
                              Navigator.of(sheetContext).pop();
                            },
                            child: Text(l10n.filterApplyAction),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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

  (Color, Color) _difficultyColors(String code, bool isDark) {
    switch (code) {
      case 'dificil':
        return (
          AppColors.warning,
          AppColors.warning.withAlpha(isDark ? 45 : 30),
        );
      case 'molt_dificil':
        return (
          AppColors.danger,
          AppColors.danger.withAlpha(isDark ? 45 : 30),
        );
      case 'facil':
      case 'moderada':
      default:
        const green = Color(0xFF1E8E3E);
        return (
          isDark ? const Color(0xFF81C784) : green,
          isDark ? green.withAlpha(45) : const Color(0xFFE6F4EA),
        );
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
    final isDark = theme.brightness == Brightness.dark;
    final outingsAsync = ref.watch(outingsProvider);
    final loadedOutings = outingsAsync.value ?? const <Outing>[];

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                cursorColor: Colors.white,
                decoration: InputDecoration(
                  hintText: l10n.searchOutingsHint,
                  hintStyle: TextStyle(color: Colors.white.withAlpha(185)),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              )
            : Text(l10n.exploreOutingsTitle),
        actions: [
          IconButton(
            tooltip: _isSearching ? l10n.closeAction : l10n.searchTooltip,
            onPressed: _toggleSearch,
            icon: Icon(
              _isSearching ? Icons.close_rounded : Icons.search_rounded,
            ),
          ),
          IconButton(
            tooltip: l10n.filterTooltip,
            onPressed: () => _showFilterSheet(loadedOutings),
            icon: Badge(
              isLabelVisible: _hasActiveFilters,
              backgroundColor: AppColors.accent,
              child: const Icon(Icons.tune_rounded),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.cardLight,
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.outlineVariant.withAlpha(110),
                  width: 1,
                ),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: theme.colorScheme.primary,
              unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
              labelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              indicator: UnderlineTabIndicator(
                borderRadius: BorderRadius.circular(2),
                borderSide: BorderSide(
                  color: theme.colorScheme.primary,
                  width: 3,
                ),
              ),
              indicatorSize: TabBarIndicatorSize.label,
              dividerColor: Colors.transparent,
              tabs: [
                Tab(text: l10n.exploreTabUpcoming),
                Tab(text: l10n.exploreTabMyGroups),
                Tab(text: l10n.exploreTabHistory),
              ],
            ),
          ),
          Expanded(
            child: outingsAsync.when(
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
                        onPressed: () =>
                            ref.read(outingsProvider.notifier).refresh(),
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(l10n.retry),
                      ),
                    ],
                  ),
                ),
              ),
              data: (outings) {
                final upcoming = _applySearchAndFilters(
                  outings
                      .where(
                        (o) =>
                            o.estat != 'finalitzada' &&
                            o.estat != 'cancel_lada',
                      )
                      .toList(),
                );
                final myGroupsList = _applySearchAndFilters(
                  outings,
                  overrideGroupId: _myGroupsSelectedId,
                );
                final history = _applySearchAndFilters(
                  outings
                      .where(
                        (o) =>
                            o.estat == 'finalitzada' ||
                            o.estat == 'cancel_lada',
                      )
                      .toList(),
                );
                final groups = _extractGroups(outings);
                final hasQueryOrFilter =
                    _searchQuery.trim().isNotEmpty || _hasActiveFilters;

                return TabBarView(
                  controller: _tabController,
                  children: [
                    _buildOutingsList(
                      outings: upcoming,
                      emptyIcon: Icons.explore_outlined,
                      emptyTitle: hasQueryOrFilter
                          ? l10n.outingsNoResultsTitle
                          : l10n.outingsEmptyTitle,
                      emptySubtitle: hasQueryOrFilter
                          ? l10n.outingsNoResultsSubtitle
                          : l10n.outingsEmptySubtitle,
                    ),
                    _buildOutingsList(
                      outings: myGroupsList,
                      header: groups.length > 1
                          ? _buildGroupFilterBar(groups, l10n)
                          : null,
                      emptyIcon: Icons.groups_outlined,
                      emptyTitle: hasQueryOrFilter
                          ? l10n.outingsNoResultsTitle
                          : l10n.outingsEmptyTitle,
                      emptySubtitle: hasQueryOrFilter
                          ? l10n.outingsNoResultsSubtitle
                          : l10n.outingsEmptySubtitle,
                    ),
                    _buildOutingsList(
                      outings: history,
                      emptyIcon: Icons.history_rounded,
                      emptyTitle: hasQueryOrFilter
                          ? l10n.outingsNoResultsTitle
                          : l10n.outingsEmptyTitle,
                      emptySubtitle: hasQueryOrFilter
                          ? l10n.outingsNoResultsSubtitle
                          : l10n.outingsHistoryEmptySubtitle,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupFilterBar(
    List<HikingGroupSummary> groups,
    AppLocalizations l10n,
  ) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: ChoiceChip(
              label: Text(l10n.filterAllOption),
              selected: _myGroupsSelectedId == null,
              onSelected: (_) => setState(() => _myGroupsSelectedId = null),
            ),
          ),
          for (final group in groups)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: ChoiceChip(
                label: Text(group.nom),
                selected: _myGroupsSelectedId == group.id,
                onSelected: (selected) => setState(
                  () => _myGroupsSelectedId = selected ? group.id : null,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOutingsList({
    required List<Outing> outings,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptySubtitle,
    Widget? header,
  }) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isDark = theme.brightness == Brightness.dark;

    if (outings.isEmpty) {
      return Column(
        children: [
          if (header != null) ...[
            const SizedBox(height: AppSpacing.sm),
            header,
          ],
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(outingsProvider.notifier).refresh(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  const SizedBox(height: 64),
                  Icon(
                    emptyIcon,
                    size: 60,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    emptyTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    emptySubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        if (header != null) ...[
          const SizedBox(height: AppSpacing.sm),
          header,
        ],
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref.read(outingsProvider.notifier).refresh(),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              itemCount: outings.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final outing = outings[index];
                final (statusText, statusColor) =
                    _statusBadge(l10n, outing.estat);
                final (diffFg, diffBg) =
                    _difficultyColors(outing.ruta.dificultat, isDark);

                return _OutingCard(
                  outing: outing,
                  statusText: statusText,
                  statusColor: statusColor,
                  formattedDate:
                      _formatDate(outing.dataSortida, outing.horaInici),
                  formattedDistance: outing.ruta.distanciaM != null
                      ? _formatDistanceKm(outing.ruta.distanciaM!)
                      : null,
                  difficultyLabel:
                      _difficultyLabel(l10n, outing.ruta.dificultat),
                  difficultyFg: diffFg,
                  difficultyBg: diffBg,
                  elevationLabel: l10n.elevationAction,
                  viewOnMapLabel: l10n.viewOnMapAction,
                  isLoadingMap: _loadingOutingId == outing.id,
                  onElevationPressed: () => _onOpenElevation(outing),
                  onViewMapPressed: () => _onLoadOnMap(outing),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _OutingCard extends StatelessWidget {
  final Outing outing;
  final String statusText;
  final Color statusColor;
  final String formattedDate;
  final String? formattedDistance;
  final String difficultyLabel;
  final Color difficultyFg;
  final Color difficultyBg;
  final String elevationLabel;
  final String viewOnMapLabel;
  final bool isLoadingMap;
  final VoidCallback onElevationPressed;
  final VoidCallback onViewMapPressed;

  const _OutingCard({
    required this.outing,
    required this.statusText,
    required this.statusColor,
    required this.formattedDate,
    required this.formattedDistance,
    required this.difficultyLabel,
    required this.difficultyFg,
    required this.difficultyBg,
    required this.elevationLabel,
    required this.viewOnMapLabel,
    required this.isLoadingMap,
    required this.onElevationPressed,
    required this.onViewMapPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final statChipBg =
        isDark ? Colors.white.withAlpha(18) : const Color(0xFFF3EFF6);

    return Card(
      margin: EdgeInsets.zero,
      elevation: isDark ? 1 : 2,
      shadowColor: Colors.black.withAlpha(24),
      surfaceTintColor: Colors.transparent,
      color: isDark ? AppColors.cardDark : AppColors.cardLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    outing.grup.nom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withAlpha(isDark ? 45 : 28),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    statusText,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isDark && statusColor == AppColors.primary
                          ? AppColors.primaryLight
                          : statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              outing.titolEfectiu,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  formattedDate,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (outing.descripcio.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                outing.descripcio,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  height: 1.35,
                  color: theme.colorScheme.onSurface.withAlpha(220),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (formattedDistance != null)
                  _StatChip(
                    icon: Icons.straighten_rounded,
                    label: formattedDistance!,
                    iconColor: theme.colorScheme.primary,
                    textColor: theme.colorScheme.onSurface,
                    backgroundColor: statChipBg,
                  ),
                if (outing.ruta.desnivellPositiuM != null)
                  _StatChip(
                    icon: Icons.trending_up_rounded,
                    label: '+${outing.ruta.desnivellPositiuM} m',
                    iconColor: theme.colorScheme.primary,
                    textColor: theme.colorScheme.onSurface,
                    backgroundColor: statChipBg,
                  ),
                _StatChip(
                  icon: Icons.terrain_rounded,
                  label: difficultyLabel,
                  iconColor: difficultyFg,
                  textColor: difficultyFg,
                  backgroundColor: difficultyBg,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _CardActionButton(
                    icon: Icons.trending_up_rounded,
                    label: elevationLabel,
                    onPressed: onElevationPressed,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CardActionButton(
                    icon: Icons.map_outlined,
                    label: viewOnMapLabel,
                    isLoading: isLoadingMap,
                    onPressed: isLoadingMap ? null : onViewMapPressed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color textColor;
  final Color backgroundColor;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.textColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: iconColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  const _CardActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: theme.colorScheme.onSurface,
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        minimumSize: const Size(0, 42),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLoading)
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.colorScheme.primary,
              ),
            )
          else
            Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
