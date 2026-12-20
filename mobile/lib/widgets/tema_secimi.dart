import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/tema_saglayici.dart';

/// Sistem / Açık / Koyu tema seçimi; profil sayfasında ve yan menüde kullanılır.
class TemaSecimi extends StatelessWidget {
  const TemaSecimi({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = context.watch<TemaSaglayici>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text('Görünüm', style: Theme.of(context).textTheme.titleSmall),
        SegmentedButton<ThemeMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('Sistem')),
            ButtonSegment(value: ThemeMode.light, label: Text('Açık')),
            ButtonSegment(value: ThemeMode.dark, label: Text('Koyu')),
          ],
          selected: {tema.mod},
          onSelectionChanged: (secim) => tema.sec(secim.first),
        ),
      ],
    );
  }
}
