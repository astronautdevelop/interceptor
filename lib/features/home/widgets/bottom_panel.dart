import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_settings.dart';

class BottomPanel extends StatelessWidget {
  const BottomPanel({super.key});

  static const _fonts = [
    'Segoe UI',
    'Consolas',
    'Arial',
    'Verdana',
    'Tahoma',
    'Georgia',
    'Courier New',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<ViewSettingsController>();

    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: Row(
        children: [
          Icon(Icons.text_fields,
              size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Text('Font', style: theme.textTheme.bodySmall),
          const SizedBox(width: 8),
          Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _fonts.contains(settings.fontFamily)
                    ? settings.fontFamily
                    : _fonts.first,
                isDense: true,
                style: TextStyle(
                  fontFamily: settings.fontFamily,
                  fontSize: 13,
                  color: theme.colorScheme.onSurface,
                ),
                items: _fonts
                    .map((f) => DropdownMenuItem(
                          value: f,
                          child: Text(f, style: TextStyle(fontFamily: f)),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) settings.setFont(v);
                },
              ),
            ),
          ),
          const SizedBox(width: 24),
          Icon(Icons.zoom_in,
              size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Text('Zoom', style: theme.textTheme.bodySmall),
          const SizedBox(width: 8),
          SizedBox(
            width: 160,
            child: Slider(
              value: settings.zoom,
              min: 0.7,
              max: 1.8,
              divisions: 11,
              label: '${(settings.zoom * 100).round()}%',
              onChanged: settings.setZoom,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 44,
            child: Text(
              '${(settings.zoom * 100).round()}%',
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(width: 16),
          _NormalizeNamesChip(
            active: settings.normalizeNames,
            onToggle: () =>
                settings.setNormalizeNames(!settings.normalizeNames),
          ),
        ],
      ),
    );
  }
}

class _NormalizeNamesChip extends StatelessWidget {
  final bool active;
  final VoidCallback onToggle;

  const _NormalizeNamesChip({required this.active, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = active
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    final bg = active
        ? theme.colorScheme.primary.withValues(alpha: 0.15)
        : theme.colorScheme.surfaceContainerHighest;
    final border = active
        ? theme.colorScheme.primary
        : theme.colorScheme.outline;

    return Tooltip(
      message: 'Rimuove anno iniziale, estensione duplicata e caratteri speciali dal nome',
      waitDuration: const Duration(milliseconds: 500),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onToggle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.text_format, size: 16, color: fg),
                const SizedBox(width: 6),
                Text(
                  'Normalizza nomi',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: active
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                    fontWeight:
                        active ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}