import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/services/export_service.dart';
import '../scan_controller.dart';
import '../view_settings.dart';
import '../../../core/utils/file_utils.dart';
import '../../../../data/services/project_repository.dart';

class HomeToolbar extends StatelessWidget {
  final TabController tabController;
  const HomeToolbar({super.key, required this.tabController});

  @override
  Widget build(BuildContext context) {
    final scan = context.watch<ScanController>();
    final theme = Theme.of(context);
    final enabled = scan.files.isNotEmpty;
    final isPdfTab = tabController.index == 1;

    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: Row(
        children: [
          const _SortButton(),
          const SizedBox(width: 8),
          const _FilterButton(),
          const SizedBox(width: 8),
          _ColumnsButton(showPathOption: isPdfTab),
          const SizedBox(width: 8),
          _GroupSagasChip(enabled: enabled),
          const Spacer(),
          TextButton.icon(
            onPressed: enabled ? () => _exportPdf(context, scan) : null,
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: const Text('Esporta PDF'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportPdf(BuildContext context, ScanController scan) async {
    final messenger = ScaffoldMessenger.of(context);
    final view = context.read<ViewSettingsController>();
    final repo = context.read<ProjectRepository>();
    try {
      final existing = repo.findByRootPath(scan.rootPath ?? '');
      final displayName = existing?.displayName ??
          scan.displayRootPath ??
          scan.rootPath ??
          'Interceptor';
      final suggestedName = buildPdfFileName(displayName);
      final path = await ExportService.exportPdf(
        files: scan.visibleFiles,
        rootPath: scan.rootPath ?? '',
        projectDisplayName: displayName,
        suggestedFileName: suggestedName,
        showExtension: view.showExtension,
        showSize: view.showSize,
        showDate: view.showDate,
        showPath: view.showPath,
        normalizeNames: view.normalizeNames,
      );
      if (path == null) return;
      messenger.showSnackBar(SnackBar(content: Text('PDF salvato in $path')));
    } catch (e) {
      messenger.showSnackBar(
          SnackBar(content: Text('Errore esportazione PDF: $e')));
    }
  }
}

class _GroupSagasChip extends StatelessWidget {
  final bool enabled;
  const _GroupSagasChip({required this.enabled});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scan = context.watch<ScanController>();
    final selected = scan.groupSagas;

    final fg = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    final bg = selected
        ? theme.colorScheme.primary.withValues(alpha: 0.15)
        : theme.colorScheme.surfaceContainerHighest;
    final border = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.outline;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: enabled ? scan.toggleGroupSagas : null,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.collections_bookmark_outlined,
                  size: 16, color: fg),
              const SizedBox(width: 6),
              Text(
                'Raggruppa saghe',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                  fontWeight:
                      selected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scan = context.watch<ScanController>();
    return PopupMenuButton<SortField>(
      tooltip: 'Ordina per',
      itemBuilder: (_) => SortField.values.map((f) {
        final active = scan.sortField == f;
        return PopupMenuItem(
          value: f,
          child: Row(
            children: [
              SizedBox(
                width: 18,
                child: active
                    ? Icon(
                        scan.sortAscending
                            ? Icons.arrow_upward
                            : Icons.arrow_downward,
                        size: 14,
                        color: theme.colorScheme.primary,
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              Text(f.label),
            ],
          ),
        );
      }).toList(),
      onSelected: (f) => scan.setSort(f),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: theme.colorScheme.outline),
        ),
        child: Row(
          children: [
            Icon(Icons.sort,
                size: 16, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(
              '${scan.sortField.label} ${scan.sortAscending ? "↑" : "↓"}',
              style: theme.textTheme.bodySmall,
            ),
            Icon(Icons.arrow_drop_down,
                size: 16, color: theme.colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scan = context.watch<ScanController>();
    final hasFilter = scan.extensionFilter != null;
    return Tooltip(
      message: 'Filtra estensioni',
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => _showDialog(context, scan),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: hasFilter
                ? theme.colorScheme.primary.withValues(alpha: 0.12)
                : theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: hasFilter
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.filter_alt_outlined,
                size: 16,
                color: hasFilter
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                hasFilter
                    ? 'Filtro (${scan.extensionFilter!.length})'
                    : 'Estensioni',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: hasFilter
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDialog(
      BuildContext context, ScanController scan) async {
    final all = scan.allExtensions;
    if (all.isEmpty) return;
    final current = scan.extensionFilter ?? all.toSet();
    final result = await showDialog<Set<String>?>(
      context: context,
      builder: (_) => _FilterDialog(all: all, initial: current),
    );
    if (result != null) scan.setExtensionFilter(result);
  }
}

class _FilterDialog extends StatefulWidget {
  final List<String> all;
  final Set<String> initial;
  const _FilterDialog({required this.all, required this.initial});

  @override
  State<_FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<_FilterDialog> {
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set.from(widget.initial);
  }

  void _selectVideos() {
    final videos = widget.all
        .where((e) => ScanController.commonVideoExtensions.contains(e))
        .toSet();
    setState(() => _selected = videos);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Filtra estensioni'),
      content: SizedBox(
        width: 360,
        height: 420,
        child: Column(
          children: [
            Wrap(
              spacing: 4,
              children: [
                TextButton(
                  onPressed: () =>
                      setState(() => _selected = widget.all.toSet()),
                  child: const Text('Tutto'),
                ),
                TextButton(
                  onPressed: () => setState(() => _selected.clear()),
                  child: const Text('Nessuno'),
                ),
                TextButton(
                  onPressed: _selectVideos,
                  child: const Text('Video'),
                ),
              ],
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                children: widget.all.map((e) {
                  return CheckboxListTile(
                    dense: true,
                    title: Text(e.isEmpty ? '(senza estensione)' : e),
                    value: _selected.contains(e),
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _selected.add(e);
                        } else {
                          _selected.remove(e);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _selected),
          child: const Text('Applica'),
        ),
      ],
    );
  }
}

class _ColumnsButton extends StatelessWidget {
  final bool showPathOption;
  const _ColumnsButton({required this.showPathOption});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<ViewSettingsController>();
    final visibleCount = [
      settings.showExtension,
      settings.showSize,
      settings.showDate,
      if (showPathOption) settings.showPath,
    ].where((b) => b).length;
    final total = showPathOption ? 4 : 3;
    final filtered = visibleCount < total;
    final fg =
        filtered ? theme.colorScheme.primary : theme.colorScheme.onSurface;

    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          onPressed: () {
            settings.setShowExtension(true);
            settings.setShowSize(true);
            settings.setShowDate(true);
            if (showPathOption) settings.setShowPath(true);
          },
          leadingIcon: const Icon(Icons.restart_alt, size: 18),
          child: const Text('Mostra tutte'),
        ),
        const Divider(height: 1),
        MenuItemButton(
          closeOnActivate: false,
          leadingIcon: Icon(
            settings.showExtension
                ? Icons.check_box
                : Icons.check_box_outline_blank,
            size: 18,
          ),
          onPressed: () =>
              settings.setShowExtension(!settings.showExtension),
          child: const Text('Estensione'),
        ),
        MenuItemButton(
          closeOnActivate: false,
          leadingIcon: Icon(
            settings.showSize
                ? Icons.check_box
                : Icons.check_box_outline_blank,
            size: 18,
          ),
          onPressed: () => settings.setShowSize(!settings.showSize),
          child: const Text('Dimensione'),
        ),
        MenuItemButton(
          closeOnActivate: false,
          leadingIcon: Icon(
            settings.showDate
                ? Icons.check_box
                : Icons.check_box_outline_blank,
            size: 18,
          ),
          onPressed: () => settings.setShowDate(!settings.showDate),
          child: const Text('Data'),
        ),
        if (showPathOption)
          MenuItemButton(
            closeOnActivate: false,
            leadingIcon: Icon(
              settings.showPath
                  ? Icons.check_box
                  : Icons.check_box_outline_blank,
              size: 18,
            ),
            onPressed: () => settings.setShowPath(!settings.showPath),
            child: const Text('Percorso (PDF)'),
          ),
      ],
      builder: (context, controller, _) => Tooltip(
        message: 'Colonne visibili',
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () =>
              controller.isOpen ? controller.close() : controller.open(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: filtered
                  ? theme.colorScheme.primary.withValues(alpha: 0.12)
                  : theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: filtered
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.view_column_outlined,
                  size: 16,
                  color: filtered
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  filtered ? 'Colonne ($visibleCount/$total)' : 'Colonne',
                  style: theme.textTheme.bodySmall?.copyWith(color: fg),
                ),
                Icon(Icons.arrow_drop_down,
                    size: 16, color: theme.colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}