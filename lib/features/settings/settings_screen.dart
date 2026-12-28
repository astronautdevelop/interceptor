import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/theme_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Impostazioni', style: theme.textTheme.titleLarge),
            ),
          ),
        ),
        Divider(height: 1, color: theme.colorScheme.outline),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: const [
              _SectionTitle('Aspetto'),
              SizedBox(height: 8),
              _ThemeCard(),
              SizedBox(height: 24),
              _SectionTitle('Guida di utilizzo'),
              SizedBox(height: 8),
              _GuideCard(),
              SizedBox(height: 24),
              _SectionTitle('Informazioni'),
              SizedBox(height: 8),
              _AboutCard(),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: theme.colorScheme.onSurfaceVariant,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeController = context.watch<ThemeController>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tema', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              "Scegli il tema dell'applicazione",
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('Chiaro'),
                  icon: Icon(Icons.light_mode_outlined),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text('Scuro'),
                  icon: Icon(Icons.dark_mode_outlined),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text('Sistema'),
                  icon: Icon(Icons.computer_outlined),
                ),
              ],
              selected: {themeController.themeMode},
              onSelectionChanged: (s) =>
                  themeController.setThemeMode(s.first),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(Icons.menu_book_outlined,
            color: theme.colorScheme.primary),
        title: Text('Guida completa',
            style: theme.textTheme.titleMedium),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          _guideItem(
            context,
            icon: Icons.folder_open_outlined,
            title: 'Scansione',
            body:
                'Dalla Home seleziona "Scegli percorso / disco" (o trascina una cartella '
                'direttamente sulla finestra). Il nome del disco viene rilevato automaticamente '
                'dal volume (senza lettera di sistema) e usato come titolo. '
                'Premi "Avvia scansione": la barra azzurra mostra il progresso e, '
                'a fine scansione, compare un check verde accanto al nome. '
                'La scansione gira in un processo separato e gestisce decine di migliaia di file.',
          ),
          _guideItem(
            context,
            icon: Icons.drive_file_rename_outline,
            title: 'Nome disco e rinomina',
            body:
                'Il nome del disco viene usato in Home, Dischi / Percorsi e come titolo/nome file '
                'del PDF. Puoi rinominarlo in Dischi / Percorsi con l\'icona matita: '
                'il nuovo nome viene mantenuto anche dopo una nuova scansione o un aggiornamento '
                'e si riflette subito in Home e nell\'esportazione PDF.',
          ),
          _guideItem(
            context,
            icon: Icons.update,
            title: 'Aggiorna / Scansione incrementale',
            body:
                'Dopo la prima scansione, il pulsante "Aggiorna" rilegge il disco e riusa i dati '
                'dei file non modificati (stesso timestamp e dimensione), risultando molto più veloce. '
                '"Nuova scansione" ricostruisce tutto da zero. In entrambi i casi '
                'il nome personalizzato del disco viene preservato.',
          ),
          _guideItem(
            context,
            icon: Icons.list_alt,
            title: 'Lista file',
            body:
                'Ogni riga mostra nome, estensione, dimensione e data. '
                'Click singolo seleziona. Doppio click apre Esplora Risorse nel percorso del file. '
                'Tasto destro apre un menu con "Apri percorso file" e "Copia percorso". '
                'Le colonne possono essere ridimensionate trascinando i separatori.',
          ),
          _guideItem(
            context,
            icon: Icons.sort,
            title: 'Ordinamento, filtri e colonne',
            body:
                'Menu Ordina: per Nome / Estensione / Dimensione / Data (click per invertire). '
                'Menu Estensioni: filtra per tipo (scorciatoia "Video"). '
                'Menu Colonne: mostra/nascondi Estensione, Dimensione, Data; '
                'nella tab PDF anche Percorso. '
                'Barra di ricerca: filtra per nome file in tempo reale.',
          ),
          _guideItem(
            context,
            icon: Icons.text_format,
            title: 'Normalizza nomi',
            body:
                'Il pulsante "Normalizza nomi" (in basso in Home) pulisce i nomi dei file: '
                'rimuove anni iniziali, estensioni duplicate, caratteri speciali e sostituisce '
                'i separatori con spazi. Es: "1987_Superman.I°" → "Superman I". '
                'Attivo sulla lista, sull\'anteprima PDF e sull\'esportazione.',
          ),
          _guideItem(
            context,
            icon: Icons.collections_bookmark_outlined,
            title: 'Raggruppa saghe',
            body:
                'Riconosce sequenze numerate (romane, arabe, con o senza anni/separatori). '
                'Es: "1978_Superman.I°" e "1980_Superman.II°" vengono raggruppati insieme. '
                'Attiva/disattiva dal chip in alto.',
          ),
          _guideItem(
            context,
            icon: Icons.picture_as_pdf_outlined,
            title: 'PDF: anteprima, titolo ed esportazione',
            body:
                'La tab PDF mostra la lista impaginata con le colonne visibili. Il titolo del PDF '
                'è il nome del disco (o il percorso completo se non ha un nome); il nome file '
                'suggerito in esportazione segue lo stesso criterio. Ogni modifica a filtri, '
                'ordinamento o colonne aggiorna l\'anteprima in tempo reale.',
          ),
          _guideItem(
            context,
            icon: Icons.storage_outlined,
            title: 'Dischi / Percorsi',
            body:
                'Ogni scansione è salvata localmente e resta disponibile anche se il disco non è '
                'collegato. Da qui puoi aprire un progetto, copiarne il percorso, rinominarlo o '
                'eliminarlo. Riscansionare lo stesso percorso aggiorna il progetto senza crearne '
                'un duplicato, mantenendo il nome assegnato.',
          ),
          _guideItem(
            context,
            icon: Icons.compare_arrows,
            title: 'Confronti',
            body:
                'Seleziona 1+ progetti e scegli il tipo di file (Tutti / Video / Immagini / Generici). '
                'Con 1 progetto si cercano doppioni interni al disco; con 2+ anche tra dischi diversi. '
                'Badge "DUPLICATO" = file identici (nome + estensione + dimensione); '
                '"POSSIBILE" = quasi-duplicati con spiegazione. I gruppi sono collassabili '
                '(singolarmente o con "Espandi/Comprimi tutti").',
          ),
          _guideItem(
            context,
            icon: Icons.fingerprint,
            title: 'Verifica con hash',
            body:
                'Su ogni gruppo premi "Verifica con hash": l\'app calcola lo SHA-256 dei primi 64 KB '
                'di ogni file e confronta. "HASH ✓" conferma che sono realmente identici; '
                '"HASH ✗" indica che i contenuti differiscono nonostante il nome.',
          ),
        ],
      ),
    );
  }

  Widget _guideItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String body,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(body,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.5,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.radar, color: theme.colorScheme.primary, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Interceptor',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      )),
                  Text(
                    'Versione 0.1.0 · Applicazione Windows per la scansione, '
                    'analisi e confronto di file su dischi e percorsi.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}