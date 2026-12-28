import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../scan_controller.dart';

class ListSearchBar extends StatefulWidget {
  final ScanController scan;
  const ListSearchBar({super.key, required this.scan});

  @override
  State<ListSearchBar> createState() => _ListSearchBarState();
}

class _ListSearchBarState extends State<ListSearchBar> {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _ctrl.text = widget.scan.searchQuery;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      widget.scan.setSearchQuery(v);
    });
    setState(() {});
  }

  void _clear() {
    _ctrl.clear();
    widget.scan.setSearchQuery('');
    setState(() {});
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = widget.scan.files.length;
    final visible = widget.scan.visibleFiles.length;
    final filtering = widget.scan.hasActiveFilters;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 36,
              child: TextField(
                controller: _ctrl,
                focusNode: _focus,
                onChanged: _onChanged,
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  hintText: 'Cerca per nome file…',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  suffixIcon: _ctrl.text.isEmpty
                      ? null
                      : IconButton(
                          iconSize: 16,
                          splashRadius: 14,
                          icon: const Icon(Icons.close),
                          onPressed: _clear,
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        BorderSide(color: theme.colorScheme.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        BorderSide(color: theme.colorScheme.outline),
                  ),
                ),
              ),
            ),
          ),
          if (filtering) ...[
            const SizedBox(width: 10),
            Text(
              '$visible / $total',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            TextButton.icon(
              onPressed: () {
                _ctrl.clear();
                widget.scan.clearFilters();
                setState(() {});
              },
              icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
              label: const Text('Reset filtri'),
            ),
          ],
        ],
      ),
    );
  }
}