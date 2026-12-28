import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';

import '../../../core/utils/file_utils.dart';
import '../../../data/models/file_entry.dart';
import '../../../data/services/pdf_builder.dart';
import '../../../data/services/project_repository.dart';
import '../scan_controller.dart';
import '../view_settings.dart';

class PdfPreviewView extends StatefulWidget {
  final ScanController scan;
  const PdfPreviewView({super.key, required this.scan});

  @override
  State<PdfPreviewView> createState() => _PdfPreviewViewState();
}

class _PdfPreviewViewState extends State<PdfPreviewView> {
  Timer? _debounce;
  List<FileEntry>? _snapshotFiles;
  String? _snapshotKey;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<ViewSettingsController>();
    final repo = context.watch<ProjectRepository>();
    final scan = widget.scan;
    final files = scan.visibleFiles;

    if (files.isEmpty) {
      return Center(
        child: Text(
          'Nessun file da esportare',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    final existing = repo.findByRootPath(scan.rootPath ?? '');
    final displayName = existing?.displayName ??
        scan.displayRootPath ??
        scan.rootPath ??
        'Interceptor';
    final fileName = buildPdfFileName(displayName);

    final currentKey = 'pdf_${settings.showExtension}_${settings.showSize}_'
        '${settings.showDate}_${settings.showPath}_'
        '${settings.normalizeNames}_${files.length}_'
        '${scan.searchQuery}_$displayName';

    if (_snapshotKey == null) {
      // Primo build: nessun debounce.
      _snapshotFiles = files;
      _snapshotKey = currentKey;
    } else if (_snapshotKey != currentKey) {
      // Cambio input: debounce per non rigenerare il PDF ad ogni tasto.
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        setState(() {
          _snapshotFiles = files;
          _snapshotKey = currentKey;
        });
      });
    }

    final effectiveFiles = _snapshotFiles ?? files;
    final effectiveKey = _snapshotKey ?? currentKey;

    return PdfPreview(
      key: ValueKey(effectiveKey),
      build: (_) => PdfBuilder.build(
        files: effectiveFiles,
        rootPath: scan.rootPath ?? '',
        projectDisplayName: displayName,
        showExtension: settings.showExtension,
        showSize: settings.showSize,
        showDate: settings.showDate,
        showPath: settings.showPath,
        normalizeNames: settings.normalizeNames,
      ),
      canChangePageFormat: false,
      canChangeOrientation: false,
      canDebug: false,
      allowPrinting: true,
      allowSharing: true,
      pdfFileName: '$fileName.pdf',
    );
  }
}