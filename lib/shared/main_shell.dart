import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class MainShell extends StatelessWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  static const _tabs = [
    (label: 'Files',    icon: LucideIcons.folder,   path: '/'),
    (label: 'Tools',    icon: LucideIcons.wrench,   path: '/tools'),
    (label: 'Settings', icon: LucideIcons.settings, path: '/settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    int selectedIndex = _tabs.indexWhere((t) => t.path == location);
    if (selectedIndex < 0) selectedIndex = 0;

    return Scaffold(
      body: child,
      floatingActionButton: selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/new-folder'),
              icon: const Icon(LucideIcons.folderPlus),
              label: const Text('New Folder'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (i) => context.go(_tabs[i].path),
        destinations: _tabs
            .map((t) => NavigationDestination(
                  icon: Icon(t.icon),
                  label: t.label,
                ))
            .toList(),
      ),
    );
  }
}
