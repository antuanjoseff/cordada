import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:cordada/l10n/app_localizations.dart';
import 'package:cordada/notifiers/outings_notifier.dart';
import 'package:cordada/screens/explore_outings_screen.dart';
import 'package:cordada/screens/map_recording_screen.dart';
import 'package:cordada/screens/profile_screen.dart';

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final selectedIndex = ref.watch(homeTabProvider);
    final isFullScreen = selectedIndex == 0 && ref.watch(mapFullScreenProvider);

    return Scaffold(
      body: IndexedStack(
        index: selectedIndex,
        children: const [
          MapRecordingScreen(),
          ExploreOutingsScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: isFullScreen
          ? null
          : ColoredBox(
              color: theme.navigationBarTheme.backgroundColor ??
                  theme.colorScheme.surface,
              child: SafeArea(
                top: false,
                child: NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) {
                    ref.read(homeTabProvider.notifier).selectTab(index);
                    if (index == 0) {
                      ref.read(recordSubmenuTriggerProvider.notifier).show();
                    }
                  },
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.fiber_manual_record_outlined),
                      selectedIcon:
                          const Icon(Icons.fiber_manual_record_rounded),
                      label: l10n.recordTab,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.explore_outlined),
                      selectedIcon: const Icon(Icons.explore_rounded),
                      label: l10n.exploreTab,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.person_outline_rounded),
                      selectedIcon: const Icon(Icons.person_rounded),
                      label: l10n.profileTab,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
