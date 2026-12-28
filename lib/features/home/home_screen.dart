import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/disk_label.dart';
import '../../data/models/file_entry.dart';
import '../../data/services/project_repository.dart';
import 'scan_controller.dart';
import 'widgets/bottom_panel.dart';
import 'widgets/file_list_view.dart';
import 'widgets/pdf_preview_view.dart';
import 'widgets/scan_progress_bar.dart';
import 'widgets/search_bar.dart';
import 'widgets/toolbar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _dragHovering = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _applyPath(String technicalPath) async {
    final display = await DiskLabel.resolve(technicalPath);
    if (!mounted) return;
    context
        .read<ScanController>()
        .selectPath(technicalPath, displayPath: display);
  }

  Future<void> _pickFolder() async {
    final result = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Seleziona un disco o un percorso',
    );
    if (result == null) return;
    await _applyPath(result);
  }

  Future<void> _startScan({bool incremental = false}) async {
    final scan = context.read<ScanController>();
    final repo = context.read<ProjectRepository>();

    List<FileEntry>? base;
    if (incremental) {
      final existing = repo.findByRootPath(scan.rootPath ?? '');
      if (existing != null) base = existing.files;
    }

    await scan.startScan(incrementalBase: base);
    if (scan.status == ScanStatus.done && scan.rootPath != null) {
      final existing = repo.findByRootPath(scan.rootPath!);
      // Se esiste già, mantieni label custom → passa null
      final labelToSave = existing != null ? null : scan.displayRootPath;
      await repo.addFromScan(
        rootPath: scan.rootPath!,
        label: labelToSave,
        files: scan.files,
        elapsed: scan.elapsed ?? Duration.zero,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scan = context.watch<ScanController>();
    final repo = context.watch<ProjectRepository>();
    final theme = Theme.of(context);
    final isDone = scan.status == ScanStatus.done;

    final existing = scan.rootPath != null
        ? repo.findByRootPath(scan.rootPath!)
        : null;
    final displayName = existing?.displayName ?? scan.displayRootPath;

    return DropTarget(
      onDragEntered: (_) => setState(() => _dragHovering = true),
      onDragExited: (_) => setState(() => _dragHovering = false),
      onDragDone: (details) async {
        setState(() => _dragHovering = false);
        if (details.files.isEmpty) return;
        final f = details.files.first;
        final isDir = await Directory(f.path).exists();
        if (!isDir) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Trascina una cartella o un disco, non un file')),
          );
          return;
        }
        await _applyPath(f.path);
      },
      child: Stack(
        children: [
          Column(
            children: [
              _HomeTopBar(
                displayName: displayName,
                technicalPath: scan.rootPath,
                status: scan.status,
                onPick: _pickFolder,
                onRescan: () => _startScan(),
                onIncremental: () => _startScan(incremental: true),
              ),
              Divider(height: 1, color: theme.colorScheme.outline),
              if (scan.status == ScanStatus.scanning) const ScanProgressBar(),
              if (isDone) ListSearchBar(scan: scan),
              if (isDone)
                ListenableBuilder(
                  listenable: _tabController,
                  builder: (_, __) => HomeToolbar(tabController: _tabController),
                ),
              Expanded(child: _buildBody(context, scan, displayName)),
              if (isDone) const BottomPanel(),
            ],
          ),
          if (_dragHovering)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: theme.colorScheme.primary, width: 2),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.file_download_outlined,
                              size: 42, color: theme.colorScheme.primary),
                          const SizedBox(height: 10),
                          Text('Rilascia per selezionare il percorso',
                              style: theme.textTheme.titleMedium),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(
      BuildContext context, ScanController scan, String? displayName) {
    if (scan.rootPath == null) return _EmptyState(onPick: _pickFolder);
    if (scan.status == ScanStatus.scanning) return _ScanningState(scan: scan);
    if (scan.status == ScanStatus.error) {
      return _ErrorState(
        message: scan.error ?? 'Errore sconosciuto',
        onRetry: () => _startScan(),
      );
    }
    if (scan.status == ScanStatus.ready) {
      return _PathReadyState(
        displayName: displayName ?? scan.rootPath!,
        technicalPath: scan.rootPath!,
        onScan: () => _startScan(),
      );
    }
    return _ResultView(scan: scan, tabController: _tabController);
  }
}

class _HomeTopBar extends StatelessWidget {
  final String? displayName;
  final String? technicalPath;
  final ScanStatus status;
  final VoidCallback onPick;
  final VoidCallback onRescan;
  final VoidCallback onIncremental;

  const _HomeTopBar({
    required this.displayName,
    required this.technicalPath,
    required this.status,
    required this.onPick,
    required this.onRescan,
    required this.onIncremental,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showCheck = status == ScanStatus.done;
    final showSub = technicalPath != null &&
        displayName != null &&
        displayName != technicalPath;

    return SizedBox(
      height: 60,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Expanded(
              child: displayName == null
                  ? Text(
                      'Nessun percorso selezionato',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    )
                  : Row(
                      children: [
                        Icon(Icons.folder_outlined,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                displayName!,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600),
                              ),
                              if (showSub)
                                Text(
                                  technicalPath!,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (showCheck) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.check_circle,
                              size: 18, color: Color(0xFF16A34A)),
                        ],
                      ],
                    ),
            ),
            if (technicalPath != null && showCheck) ...[
              OutlinedButton.icon(
                onPressed: onIncremental,
                icon: const Icon(Icons.update, size: 18),
                label: const Text('Aggiorna'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onRescan,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Nuova scansione'),
              ),
              const SizedBox(width: 8),
            ],
            if (technicalPath != null)
              OutlinedButton.icon(
                onPressed: onPick,
                icon: const Icon(Icons.swap_horiz, size: 18),
                label: const Text('Cambia Disco'),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onPick;
  const _EmptyState({required this.onPick});

  @override
  Widget build(BuildContext context) {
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
              child: Icon(Icons.folder_open_outlined,
                  size: 44, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 20),
            Text('Nessun progetto aperto',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Seleziona un disco o un percorso, oppure trascinalo qui sopra.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onPick,
              icon: const Icon(Icons.add),
              label: const Text('Scegli percorso / disco'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PathReadyState extends StatelessWidget {
  final String displayName;
  final String technicalPath;
  final VoidCallback onScan;

  const _PathReadyState({
    required this.displayName,
    required this.technicalPath,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(24),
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
                child: Icon(Icons.folder_outlined,
                    size: 44, color: theme.colorScheme.primary),
              ),
              const SizedBox(height: 20),
              Text('Percorso selezionato',
                  style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                displayName,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              if (displayName != technicalPath) ...[
                const SizedBox(height: 4),
                Text(
                  technicalPath,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onScan,
                icon: const Icon(Icons.search),
                label: const Text('Avvia scansione'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanningState extends StatelessWidget {
  final ScanController scan;
  const _ScanningState({required this.scan});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 42,
              height: 42,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 20),
            Text('Scansione in corso…', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '${scan.scannedCount} file trovati',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                size: 44, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text('Si è verificato un errore',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Riprova'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  final ScanController scan;
  final TabController tabController;
  const _ResultView({required this.scan, required this.tabController});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border:
                Border(bottom: BorderSide(color: theme.colorScheme.outline)),
          ),
          child: Row(
            children: [
              const SizedBox(width: 16),
              Expanded(
                child: TabBar(
                  controller: tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: theme.colorScheme.primary,
                  unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
                  labelStyle: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                  tabs: const [
                    Tab(
                      height: 46,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.list_alt, size: 18),
                          SizedBox(width: 6),
                          Text('Lista'),
                        ],
                      ),
                    ),
                    Tab(
                      height: 46,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.picture_as_pdf_outlined, size: 18),
                          SizedBox(width: 6),
                          Text('PDF'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  '${scan.visibleFiles.length} file · ${_elapsedText()}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: tabController,
            children: [
              FileListView(scan: scan),
              PdfPreviewView(scan: scan),
            ],
          ),
        ),
      ],
    );
  }

  String _elapsedText() {
    final e = scan.elapsed;
    if (e == null) return '';
    if (e.inMilliseconds < 1000) return '${e.inMilliseconds} ms';
    return '${(e.inMilliseconds / 1000).toStringAsFixed(2)} s';
  }
}