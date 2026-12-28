import 'package:flutter/material.dart';

class ScanProgressBar extends StatelessWidget {
  const ScanProgressBar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 3,
      child: LinearProgressIndicator(
        minHeight: 3,
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
        valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
      ),
    );
  }
}