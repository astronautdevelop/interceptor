import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/services/project_repository.dart';
import '../disks/disks_screen.dart';
import '../home/home_screen.dart';
import '../home/scan_controller.dart';
import '../home/view_settings.dart';
import '../settings/settings_screen.dart';
import 'navigation_controller.dart';
import 'sidebar.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NavigationController()),
        ChangeNotifierProvider(create: (_) => ScanController()),
        ChangeNotifierProvider(create: (_) => ViewSettingsController()),
        ChangeNotifierProvider(create: (_) => ProjectRepository()..load()),
      ],
      child: const _MainShellBody(),
    );
  }
}

class _MainShellBody extends StatelessWidget {
  const _MainShellBody();

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavigationController>();
    return Scaffold(
      body: Row(
        children: [
          const Sidebar(),
          Expanded(
            child: IndexedStack(
              index: nav.index,
              children: const [
                HomeScreen(),
                DisksScreen(),
                SettingsScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}