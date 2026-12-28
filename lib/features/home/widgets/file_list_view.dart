import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../../core/utils/file_utils.dart';
import '../../../data/models/file_entry.dart';
import '../scan_controller.dart';
import '../view_settings.dart';

class FileListView extends StatefulWidget {
  final ScanController scan;
  const FileListView({super.key, required this.scan});

  @override
  State<FileListView> createState() => _FileListViewState();
}

class _FileListViewState extends State<FileListView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  double _extW = 100;
  double _dimW = 120;
  double _dataW = 120;
  static const double _minW = 60;

  void _adjustExtFromNome(double d) {
    setState(() => _extW = (_extW - d).clamp(_minW, 500.0));
  }

  void _adjustDimFromNome(double d) {
    setState(() => _dimW = (_dimW - d).clamp(_minW, 500.0));
  }

  void _adjustDataFromNome(double d) {
    setState(() => _dataW = (_dataW - d).clamp(_minW, 500.0));
  }

  void _adjustDimFromExt(double d) {
    setState(() {
      final sum = _extW + _dimW;
      final n = (_extW + d).clamp(_minW, sum - _minW);
      _extW = n;
      _dimW = sum - n;
    });
  }

  void _adjustDataFromDim(double d) {
    setState(() {
      final sum = _dimW + _dataW;
      final n = (_dimW + d).clamp(_minW, sum - _minW);
      _dimW = n;
      _dataW = sum - n;
    });
  }

  void _adjustDataFromExt(double d) {
    setState(() {
      final sum = _extW + _dataW;
      final n = (_extW + d).clamp(_minW, sum - _minW);
      _extW = n;
      _dataW = sum - n;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final settings = context.watch<ViewSettingsController>();
    final files = widget.scan.visibleFiles;

    return Column(
      children: [
        _buildHeader(context, settings),
        Expanded(
          child: files.isEmpty
              ? Center(
                  child: Text(
                    'Nessun file',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                )
              : ListView.builder(
                  itemExtent: settings.rowHeight,
                  itemCount: files.length,
                  itemBuilder: (ctx, i) {
                    final f = files[i];
                    return _buildRow(
                      ctx,
                      f,
                      widget.scan.selectedPath == f.path,
                      settings,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildHeader(
      BuildContext context, ViewSettingsController settings) {
    final theme = Theme.of(context);
    final st = theme.textTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w600,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final showExt = settings.showExtension;
    final showSize = settings.showSize;
    final showDate = settings.showDate;

    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        border: Border(bottom: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 26),
          Expanded(child: Text('Nome', style: st)),
          if (showExt) ...[
            const SizedBox(width: 6),
            SizedBox(width: _extW, child: Text('Estensione', style: st)),
          ],
          if (showSize) ...[
            const SizedBox(width: 6),
            SizedBox(
              width: _dimW,
              child:
                  Text('Dimensione', style: st, textAlign: TextAlign.right),
            ),
          ],
          if (showDate) ...[
            const SizedBox(width: 6),
            SizedBox(
              width: _dataW,
              child: Text('Data', style: st, textAlign: TextAlign.right),
            ),
          ],
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    FileEntry entry,
    bool selected,
    ViewSettingsController settings,
  ) {
    final theme = Theme.of(context);
    final fs = settings.baseFontSize;
    final ff = settings.fontFamily;
    final displayName = widget.scan.displayNameFor(
      entry,
      normalize: settings.normalizeNames,
    );
    final muted = TextStyle(
      fontSize: fs,
      fontFamily: ff,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final showExt = settings.showExtension;
    final showSize = settings.showSize;
    final showDate = settings.showDate;

    return GestureDetector(
      onSecondaryTapDown: (d) => _showContextMenu(context, d, entry),
      onDoubleTap: () async {
        final ok = await revealInExplorer(entry.path);
        if (!ok && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Impossibile aprire il percorso')),
          );
        }
      },
      child: Material(
        color: selected
            ? theme.colorScheme.primary.withValues(alpha: 0.10)
            : Colors.transparent,
        child: InkWell(
          onTap: () => widget.scan.setSelected(entry.path),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(Icons.insert_drive_file_outlined,
                    size: 16, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(
                  child: Tooltip(
                    message: entry.path,
                    waitDuration: const Duration(milliseconds: 600),
                    child: Text(
                      displayName,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: fs,
                        fontFamily: ff,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
                if (showExt) ...[
                  _handle(context, _adjustExtFromNome),
                  SizedBox(
                    width: _extW,
                    child: Text(
                      entry.extension.isEmpty ? '—' : entry.extension,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ),
                ],
                if (showSize) ...[
                  _handle(
                    context,
                    showExt ? _adjustDimFromExt : _adjustDimFromNome,
                  ),
                  SizedBox(
                    width: _dimW,
                    child: Text(
                      formatBytes(entry.size),
                      textAlign: TextAlign.right,
                      style: muted,
                    ),
                  ),
                ],
                if (showDate) ...[
                  _handle(
                    context,
                    showSize
                        ? _adjustDataFromDim
                        : showExt
                            ? _adjustDataFromExt
                            : _adjustDataFromNome,
                  ),
                  SizedBox(
                    width: _dataW,
                    child: Text(
                      formatDate(entry.modified),
                      textAlign: TextAlign.right,
                      style: muted,
                    ),
                  ),
                ],
                const SizedBox(width: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _handle(BuildContext context, void Function(double) apply) {
    final theme = Theme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (d) => apply(d.delta.dx),
        child: SizedBox(
          width: 6,
          child: Center(
            child: Container(
              width: 1,
              color: theme.colorScheme.outline.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showContextMenu(
    BuildContext context,
    TapDownDetails details,
    FileEntry entry,
  ) async {
    final result = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        details.globalPosition.dx,
        details.globalPosition.dy,
        details.globalPosition.dx,
        details.globalPosition.dy,
      ),
      items: const [
        PopupMenuItem(
          value: 'open',
          child: Row(
            children: [
              Icon(Icons.folder_open_outlined, size: 18),
              SizedBox(width: 10),
              Text('Apri percorso file'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'copy',
          child: Row(
            children: [
              Icon(Icons.copy_all_outlined, size: 18),
              SizedBox(width: 10),
              Text('Copia percorso'),
            ],
          ),
        ),
      ],
    );

    if (!context.mounted) return;
    if (result == 'open') {
      final ok = await revealInExplorer(entry.path);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Percorso non disponibile (disco scollegato?)')),
        );
      }
    } else if (result == 'copy') {
      await Clipboard.setData(ClipboardData(text: entry.path));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Percorso copiato negli appunti')),
        );
      }
    }
  }
}