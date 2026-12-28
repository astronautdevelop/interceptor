import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/file_utils.dart';
import '../../data/models/scan_project.dart';
import '../../data/services/project_repository.dart';
import '../home/scan_controller.dart';
import '../shell/navigation_controller.dart';
import 'compare_service.dart';
import 'package:flutter/services.dart';

enum CompareFileType { all, videos, images, generic }

const _imageExtensions = [
  'jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp', 'tiff', 'tif',
  'svg', 'ico', 'heic', 'raw', 'cr2', 'nef', 'arw', 'dng',
];

class DisksScreen extends StatefulWidget {
  const DisksScreen({super.key});

  @override
  State<DisksScreen> createState() => _DisksScreenState();
}

class _DisksScreenState extends State<DisksScreen> {
  final Set<String> _compareSelected = {};
  CompareResult? _compareResult;
  bool _comparing = false;
  bool _projectsExpanded = true;
  bool _compareExpanded = true;

  CompareFileType _typeFilter = CompareFileType.all;
  final Set<String> _expandedGroups = {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = context.watch<ProjectRepository>();
    final projects = repo.projects;

    final activeRootPath =
        context.select<ScanController, String?>((s) => s.rootPath);
    final activeProjectId = activeRootPath != null
        ? repo.findByRootPath(activeRootPath)?.id
        : null;

    return Column(
      children: [
        _topBar(context, projects),
        Divider(height: 1, color: theme.colorScheme.outline),
        Expanded(
          child: !repo.isLoaded
              ? const Center(child: CircularProgressIndicator())
              : projects.isEmpty
                  ? _empty(context)
                  : ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        _SectionHeader(
                          icon: Icons.storage_outlined,
                          title: 'Percorsi scansionati',
                          trailing: Text('${projects.length}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              )),
                          expanded: _projectsExpanded,
                          onToggle: () => setState(
                              () => _projectsExpanded = !_projectsExpanded),
                        ),
                        if (_projectsExpanded) ...[
                          const SizedBox(height: 10),
                          ...projects.map((p) => _ProjectCard(
                                project: p,
                                selectedForCompare:
                                    _compareSelected.contains(p.id),
                                isOpenInHome: p.id == activeProjectId,
                                onToggleCompare: () => _toggleCompare(p.id),
                                onOpen: () => _openProject(p),
                                onRename: () => _rename(p),
                                onDelete: () => _delete(p),
                              )),
                        ],
                        const SizedBox(height: 20),
                        _SectionHeader(
                          icon: Icons.compare_arrows,
                          title: 'Confronti',
                          trailing: _compareSelected.isEmpty
                              ? null
                              : Text('${_compareSelected.length} selezionati',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color:
                                        theme.colorScheme.onSurfaceVariant,
                                  )),
                          expanded: _compareExpanded,
                          onToggle: () => setState(
                              () => _compareExpanded = !_compareExpanded),
                        ),
                        if (_compareExpanded) ...[
                          const SizedBox(height: 10),
                          _compareSection(context, projects),
                        ],
                      ],
                    ),
        ),
      ],
    );
  }

  Widget _topBar(BuildContext context, List<ScanProject> projects) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 60,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Text('Dischi / Percorsi', style: theme.textTheme.titleLarge),
            const Spacer(),
            Text('${projects.length} percorsi salvati',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                )),
          ],
        ),
      ),
    );
  }

  Widget _empty(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.storage_outlined,
                  size: 44, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 20),
            Text('Nessun percorso scansionato',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Effettua una scansione dalla Home per salvare un percorso.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _compareSection(BuildContext context, List<ScanProject> projects) {
    final theme = Theme.of(context);
    final canCompare = _compareSelected.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Seleziona 1 o più percorsi tramite le caselle nella lista soprastante.\n'
            '• 1 percorso → ricerca doppioni al suo interno.\n'
            '• 2+ percorsi → ricerca doppioni tra di essi e al loro interno.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text('Tipo file:', style: theme.textTheme.bodySmall),
              const SizedBox(width: 8),
              _TypeFilterDropdown(
                value: _typeFilter,
                onChanged: (v) => setState(() {
                  _typeFilter = v;
                  _compareResult = null;
                  _expandedGroups.clear();
                }),
              ),
              const Spacer(),
              if (_compareResult != null) ...[
                TextButton.icon(
                  onPressed: _expandAll,
                  icon: const Icon(Icons.unfold_more, size: 16),
                  label: const Text('Espandi tutti'),
                ),
                TextButton.icon(
                  onPressed: _collapseAll,
                  icon: const Icon(Icons.unfold_less, size: 16),
                  label: const Text('Comprimi tutti'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: canCompare && !_comparing ? _runCompare : null,
                icon: _comparing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.play_arrow, size: 18),
                label:
                    Text(_comparing ? 'Confronto in corso…' : 'Avvia confronto'),
              ),
              const SizedBox(width: 8),
              if (_compareResult != null)
                TextButton(
                  onPressed: () => setState(() {
                    _compareResult = null;
                    _expandedGroups.clear();
                  }),
                  child: const Text('Pulisci risultati'),
                ),
            ],
          ),
          if (_compareResult != null) ...[
            const SizedBox(height: 16),
            _buildCompareResult(context),
          ],
        ],
      ),
    );
  }

  Widget _buildCompareResult(BuildContext context) {
    final theme = Theme.of(context);
    final r = _compareResult!;
    if (r.totalGroups == 0) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline,
                size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Nessun duplicato trovato.',
                  style: theme.textTheme.bodyMedium),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${r.exact.length} gruppi duplicati esatti · '
          '${r.possible.length} gruppi possibili',
          style: theme.textTheme.bodyMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        ...r.exact.map((g) => _CompareGroupTile(
              group: g,
              expanded: _expandedGroups.contains(g.key),
              onToggle: () => _toggleGroup(g.key),
              onVerify: () => _verifyGroup(g, isExact: true),
            )),
        ...r.possible.map((g) => _CompareGroupTile(
              group: g,
              expanded: _expandedGroups.contains(g.key),
              onToggle: () => _toggleGroup(g.key),
              onVerify: () => _verifyGroup(g, isExact: false),
            )),
      ],
    );
  }

  void _expandAll() {
    final r = _compareResult;
    if (r == null) return;
    setState(() {
      _expandedGroups
        ..clear()
        ..addAll(r.exact.map((g) => g.key))
        ..addAll(r.possible.map((g) => g.key));
    });
  }

  void _collapseAll() {
    setState(() => _expandedGroups.clear());
  }

  void _toggleGroup(String key) {
    setState(() {
      if (!_expandedGroups.remove(key)) {
        _expandedGroups.add(key);
      }
    });
  }

  ScanProject _filterProject(ScanProject p) {
    if (_typeFilter == CompareFileType.all) return p;
    final filtered = p.files.where((f) {
      final ext = f.extension.toLowerCase();
      switch (_typeFilter) {
        case CompareFileType.videos:
          return ScanController.commonVideoExtensions.contains(ext);
        case CompareFileType.images:
          return _imageExtensions.contains(ext);
        case CompareFileType.generic:
          return !ScanController.commonVideoExtensions.contains(ext) &&
              !_imageExtensions.contains(ext);
        case CompareFileType.all:
          return true;
      }
    }).toList();
    return ScanProject(
      id: p.id,
      rootPath: p.rootPath,
      label: p.label,
      scannedAt: p.scannedAt,
      files: filtered,
    );
  }

  Future<void> _verifyGroup(CompareGroup g, {required bool isExact}) async {
    final updated = await CompareService.verifyGroupHash(g);
    if (!mounted) return;
    setState(() {
      final current = _compareResult!;
      final newExact = current.exact
          .map((x) => x.key == g.key && isExact ? updated : x)
          .toList();
      final newPossible = current.possible
          .map((x) => x.key == g.key && !isExact ? updated : x)
          .toList();
      _compareResult =
          CompareResult(exact: newExact, possible: newPossible);
    });
  }

  void _toggleCompare(String id) {
    setState(() {
      if (_compareSelected.contains(id)) {
        _compareSelected.remove(id);
      } else {
        _compareSelected.add(id);
      }
      _compareResult = null;
      _expandedGroups.clear();
    });
  }

  Future<void> _runCompare() async {
    final repo = context.read<ProjectRepository>();
    final selected =
        repo.projects.where((p) => _compareSelected.contains(p.id)).toList();
    if (selected.isEmpty) return;

    setState(() => _comparing = true);
    final filtered = selected.map(_filterProject).toList();
    final result = CompareService.compare(filtered);
    await Future.delayed(const Duration(milliseconds: 150));
    if (!mounted) return;
    setState(() {
      _comparing = false;
      _compareResult = result;
      _expandedGroups
        ..clear()
        ..addAll(result.exact.map((g) => g.key))
        ..addAll(result.possible.map((g) => g.key));
    });
  }

  void _openProject(ScanProject project) {
    final scan = context.read<ScanController>();
    final nav = context.read<NavigationController>();
    scan.loadProject(
      rootPath: project.rootPath,
      files: project.files,
      displayPath: project.displayName,
    );
    nav.goTo(AppSection.home);
  }

  Future<void> _rename(ScanProject project) async {
    final controller = TextEditingController(text: project.label ?? '');
    final result = await showDialog<String?>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Rinomina percorso'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Etichetta personalizzata',
            hintText: 'Lascia vuoto per usare il percorso',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Salva'),
          ),
        ],
      ),
    );
    if (result == null) return;
    if (!mounted) return;
    final repo = context.read<ProjectRepository>();
    await repo.rename(project.id, result);
  }

  Future<void> _delete(ScanProject project) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminare il percorso?'),
        content: Text(
            'Verrà rimossa la lista salvata per:\n${project.displayName}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (!mounted) return;
    final repo = context.read<ProjectRepository>();
    await repo.delete(project.id);
    _compareSelected.remove(project.id);
    setState(() {
      _compareResult = null;
      _expandedGroups.clear();
    });
  }
}

class _TypeFilterDropdown extends StatelessWidget {
  final CompareFileType value;
  final ValueChanged<CompareFileType> onChanged;
  const _TypeFilterDropdown({required this.value, required this.onChanged});

  static String labelOf(CompareFileType t) {
    switch (t) {
      case CompareFileType.all:
        return 'Tutti';
      case CompareFileType.videos:
        return 'Video';
      case CompareFileType.images:
        return 'Immagini';
      case CompareFileType.generic:
        return 'Generici';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<CompareFileType>(
          value: value,
          isDense: true,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface,
            fontSize: 12,
          ),
          items: CompareFileType.values
              .map((t) => DropdownMenuItem(
                    value: t,
                    child: Text(labelOf(t)),
                  ))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final bool expanded;
  final VoidCallback onToggle;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.expanded,
    required this.onToggle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              Icon(icon, size: 20, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(title,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              if (trailing != null) trailing!,
              const Spacer(),
              AnimatedRotation(
                turns: expanded ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.keyboard_arrow_down,
                    size: 22, color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HoverIconButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  const _HoverIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  @override
  State<_HoverIconButton> createState() => _HoverIconButtonState();
}

class _HoverIconButtonState extends State<_HoverIconButton> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: Tooltip(
        message: widget.tooltip,
        waitDuration: const Duration(milliseconds: 400),
        child: GestureDetector(
          onTap: widget.onPressed,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: AnimatedScale(
              scale: _hovering ? 1.2 : 1.0,
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOut,
              child: Icon(widget.icon,
                  size: 18,
                  color: widget.color ?? theme.colorScheme.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final ScanProject project;
  final bool selectedForCompare;
  final bool isOpenInHome;
  final VoidCallback onToggleCompare;
  final VoidCallback onOpen;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const _ProjectCard({
    required this.project,
    required this.selectedForCompare,
    required this.isOpenInHome,
    required this.onToggleCompare,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = project.scannedAt;
    final ds =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    final borderColor = isOpenInHome
        ? AppColors.bordeaux
        : (selectedForCompare
            ? theme.colorScheme.primary
            : theme.colorScheme.outline);
    final borderWidth = isOpenInHome ? 2.0 : 1.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: selectedForCompare
              ? theme.colorScheme.primary.withValues(alpha: 0.06)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor, width: borderWidth),
        ),
        padding: const EdgeInsets.fromLTRB(6, 10, 10, 10),
        child: Row(
          children: [
            Checkbox(
                value: selectedForCompare, onChanged: (_) => onToggleCompare()),
            Icon(Icons.storage_outlined,
                size: 22, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(project.displayName,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis),
                  if (project.label != null && project.label!.isNotEmpty)
                    Text(project.rootPath,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(
                    '${project.files.length} file · '
                    '${formatBytes(project.totalSize)} · $ds',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            _HoverIconButton(
                tooltip: 'Apri',
                icon: Icons.open_in_new,
                onPressed: onOpen),
            _HoverIconButton(
              tooltip: 'Copia percorso',
              icon: Icons.copy_all_outlined,
              onPressed: () async {
                await Clipboard.setData(
                    ClipboardData(text: project.rootPath));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Percorso copiato negli appunti')),
                );
              },
            ),
            _HoverIconButton(
                tooltip: 'Rinomina',
                icon: Icons.edit_outlined,
                onPressed: onRename),
            _HoverIconButton(
                tooltip: 'Elimina',
                icon: Icons.delete_outline,
                color: theme.colorScheme.error,
                onPressed: onDelete),
          ],
        ),
      ),
    );
  }
}

class _CompareGroupTile extends StatelessWidget {
  final CompareGroup group;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onVerify;

  const _CompareGroupTile({
    required this.group,
    required this.expanded,
    required this.onToggle,
    required this.onVerify,
  });

  static String _formatReasons(Set<CompareDiff> reasons) {
    if (reasons.isEmpty) return '';
    final parts = <String>[];
    if (reasons.contains(CompareDiff.size)) parts.add('dimensioni diverse');
    if (reasons.contains(CompareDiff.caseDiff)) {
      parts.add('maiuscole/minuscole diverse');
    }
    if (reasons.contains(CompareDiff.extension)) {
      parts.add('estensioni diverse');
    }
    return parts.isEmpty ? '' : 'Stesso nome, ${parts.join(' · ')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isExact = group.type == CompareMatchType.exact;
    final badgeColor =
        isExact ? const Color(0xFFE11D48) : const Color(0xFFF59E0B);
    final badgeLabel = isExact ? 'DUPLICATO' : 'POSSIBILE';
    final reasonsLabel = _formatReasons(group.reasons);
    final hasVerified =
        group.items.any((i) => i.hashStatus == HashVerifyStatus.verified);
    final hasMismatch =
        group.items.any((i) => i.hashStatus == HashVerifyStatus.mismatch);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            onTap: onToggle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(
                  color: expanded
                      ? theme.colorScheme.outline
                      : Colors.transparent,
                )),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AnimatedRotation(
                        turns: expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(Icons.keyboard_arrow_down,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(badgeLabel,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold)),
                      ),
                      if (hasVerified) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text('HASH ✓',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ],
                      if (hasMismatch) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6B7280),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text('HASH ✗',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ],
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(group.items.first.name,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis),
                      ),
                      Text('${group.items.length} copie',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          )),
                    ],
                  ),
                  if (reasonsLabel.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: 22),
                      child: Text(reasonsLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: badgeColor,
                            fontWeight: FontWeight.w500,
                            fontSize: 11,
                          )),
                    ),
                  ],
                  if (!hasVerified && !hasMismatch) ...[
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: 22),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: onVerify,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 0),
                            minimumSize: const Size(0, 28),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.fingerprint, size: 14),
                          label: const Text('Verifica con hash',
                              style: TextStyle(fontSize: 11)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (expanded)
            ...group.items.map((it) => Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    children: [
                      Icon(Icons.insert_drive_file_outlined,
                          size: 14,
                          color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.dirname(it.path),
                                style: theme.textTheme.bodySmall,
                                overflow: TextOverflow.ellipsis),
                            Text(
                              '${it.projectLabel} · ${formatBytes(it.size)}'
                              '${it.hash != null ? ' · ${it.hash!.substring(0, 8)}…' : ''}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Apri percorso file',
                        iconSize: 16,
                        onPressed: () async {
                          final ok = await revealInExplorer(it.path);
                          if (!ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Percorso non disponibile (disco scollegato?)')),
                            );
                          }
                        },
                        icon: const Icon(Icons.folder_open_outlined),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}