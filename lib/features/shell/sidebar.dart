import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'navigation_controller.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nav = context.watch<NavigationController>();
    final expanded = nav.sidebarExpanded;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      width: expanded ? 220 : 64,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(right: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 8),
            child: expanded ? _expandedHeader(context) : _collapsedHeader(context),
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: theme.colorScheme.outline),
          const SizedBox(height: 8),
          _SidebarItem(
            icon: Icons.home_outlined,
            activeIcon: Icons.home,
            label: 'Home',
            selected: nav.index == AppSection.home,
            expanded: expanded,
            onTap: () => nav.goTo(AppSection.home),
          ),
          _SidebarItem(
            icon: Icons.storage_outlined,
            activeIcon: Icons.storage,
            label: 'Dischi / Percorsi',
            selected: nav.index == AppSection.disks,
            expanded: expanded,
            onTap: () => nav.goTo(AppSection.disks),
          ),
          _SidebarItem(
            icon: Icons.settings_outlined,
            activeIcon: Icons.settings,
            label: 'Impostazioni',
            selected: nav.index == AppSection.settings,
            expanded: expanded,
            onTap: () => nav.goTo(AppSection.settings),
          ),
          const Spacer(),
          if (expanded)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Interceptor v0.1',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _expandedHeader(BuildContext context) {
    final theme = Theme.of(context);
    final nav = context.read<NavigationController>();
    return Row(
      children: [
        Icon(Icons.radar, color: theme.colorScheme.primary, size: 24),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Interceptor',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        IconButton(
          iconSize: 18,
          splashRadius: 16,
          tooltip: 'Comprimi menu',
          icon: const Icon(Icons.chevron_left),
          onPressed: nav.toggleSidebar,
        ),
      ],
    );
  }

  Widget _collapsedHeader(BuildContext context) {
    final theme = Theme.of(context);
    final nav = context.read<NavigationController>();
    return Column(
      children: [
        Icon(Icons.radar, color: theme.colorScheme.primary, size: 24),
        const SizedBox(height: 2),
        IconButton(
          iconSize: 18,
          splashRadius: 16,
          tooltip: 'Espandi menu',
          icon: const Icon(Icons.chevron_right),
          onPressed: nav.toggleSidebar,
        ),
      ],
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.expanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final fg = selected ? accent : theme.colorScheme.onSurface;
    final bg = selected ? accent.withValues(alpha: 0.12) : Colors.transparent;

    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: expanded ? 8 : 6, vertical: 2),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: SizedBox(
            height: 42,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: expanded ? 10 : 0),
              child: expanded
                  ? Row(
                      children: [
                        Icon(selected ? activeIcon : icon, color: fg, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            label,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: fg,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: Icon(selected ? activeIcon : icon, color: fg, size: 22),
                    ),
            ),
          ),
        ),
      ),
    );

    if (expanded) return content;
    return Tooltip(
      message: label,
      waitDuration: const Duration(milliseconds: 400),
      child: content,
    );
  }
}