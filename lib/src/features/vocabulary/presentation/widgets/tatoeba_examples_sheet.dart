import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../l10n/generated/app_localizations.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/bauhaus_theme.dart';
import '../../../settings/application/interface_language_controller.dart';
import '../../../settings/application/learned_language_controller.dart';
import '../../../settings/application/voice_settings_controller.dart';
import '../../data/tatoeba_service.dart';
import '../../domain/tatoeba_sentence.dart';
import '../../domain/word.dart';

/// Panneau réutilisable d'exemples Tatoeba en contexte (utilisé à la fois en
/// vue intégrée 2-pane et dans la modale [TatoebaExamplesSheet]).
class TatoebaExamplesPanel extends ConsumerStatefulWidget {
  const TatoebaExamplesPanel({
    super.key,
    required this.word,
    this.showHeader = true,
  });

  final Word word;
  final bool showHeader;

  @override
  ConsumerState<TatoebaExamplesPanel> createState() =>
      _TatoebaExamplesPanelState();
}

class _TatoebaExamplesPanelState extends ConsumerState<TatoebaExamplesPanel> {
  late Future<List<TatoebaSentence>> _futureExamples;

  (String, String) _tatoebaPair() {
    final from = TatoebaService.tatoebaCodeFor(
      ref.read(learnedLanguageProvider).code,
    );
    final to = TatoebaService.tatoebaCodeFor(
      ref.read(interfaceLanguageProvider).languageCode,
    );
    return (from, to);
  }

  void _fetch({bool random = false}) {
    final service = ref.read(tatoebaServiceProvider);
    final (from, to) = _tatoebaPair();
    _futureExamples = service.getExamplesForWord(
      word: widget.word.term,
      from: from,
      to: to,
      limit: 8,
      random: random,
    );
  }

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(covariant TatoebaExamplesPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word.id != widget.word.id ||
        oldWidget.word.term != widget.word.term) {
      _fetch();
    }
  }

  void _reloadRandom() {
    setState(() {
      _fetch(random: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final voiceNotifier = ref.read(voiceSettingsProvider.notifier);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHeader) ...[
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: b.pastelBlue,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: b.slate, width: 1.0),
                ),
                child: Icon(Icons.menu_book, color: b.slate, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AdaptiveText.label(
                  l10n.tatoebaSheetTitle,
                  maxLines: 2,
                  softWrap: true,
                  minFontSize: 10.0,
                  maxFontSize: 13.0,
                  style: t.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: b.slate,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 20),
                tooltip: l10n.tatoebaReloadTooltip,
                onPressed: _reloadRandom,
              ),
            ],
          ),
          SizedBox(height: layout.gutter * 0.6),
        ],
        _TatoebaExamplesContent(
          word: widget.word,
          futureExamples: _futureExamples,
          onSpeak: (sentence) => voiceNotifier.speak(sentence.textSource),
        ),
      ],
    );
  }
}

class TatoebaExamplesSheet extends ConsumerStatefulWidget {
  final Word word;

  const TatoebaExamplesSheet({super.key, required this.word});

  static Future<void> show(BuildContext context, Word word) {
    final layout = ResponsiveScope.of(context);
    return showAdaptiveBauhausModal<void>(
      context: context,
      maxDialogWidth: 620.0,
      contentPadding: EdgeInsets.symmetric(
        horizontal: layout.pageMargin,
        vertical: layout.isCompactHeight ? layout.gutter : layout.pageMargin,
      ),
      builder: (_) => TatoebaExamplesSheet(word: word),
    );
  }

  @override
  ConsumerState<TatoebaExamplesSheet> createState() =>
      _TatoebaExamplesSheetState();
}

class _TatoebaExamplesSheetState extends ConsumerState<TatoebaExamplesSheet> {
  late Future<List<TatoebaSentence>> _futureExamples;

  /// Paire Tatoeba dérivée des réglages (Issue 73) : langue apprise → langue
  /// d'interface.
  (String, String) _tatoebaPair() {
    final from = TatoebaService.tatoebaCodeFor(
      ref.read(learnedLanguageProvider).code,
    );
    final to = TatoebaService.tatoebaCodeFor(
      ref.read(interfaceLanguageProvider).languageCode,
    );
    return (from, to);
  }

  @override
  void initState() {
    super.initState();
    final service = ref.read(tatoebaServiceProvider);
    final (from, to) = _tatoebaPair();
    _futureExamples = service.getExamplesForWord(
      word: widget.word.term,
      from: from,
      to: to,
      limit: 8,
    );
  }

  void _reloadRandom() {
    final service = ref.read(tatoebaServiceProvider);
    final (from, to) = _tatoebaPair();
    setState(() {
      _futureExamples = service.getExamplesForWord(
        word: widget.word.term,
        from: from,
        to: to,
        limit: 8,
        random: true,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final voiceNotifier = ref.read(voiceSettingsProvider.notifier);
    final closeTooltip = MaterialLocalizations.of(context).closeButtonTooltip;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // En-tête adaptatif
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: b.pastelBlue,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: b.slate, width: 1.2),
              ),
              child: Icon(Icons.menu_book, color: b.slate, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdaptiveText.label(
                    l10n.tatoebaSheetTitle,
                    maxLines: 2,
                    minFontSize: 10.0,
                    maxFontSize: 13.0,
                    softWrap: true,
                    style: t.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: b.slate.withValues(alpha: 0.65),
                    ),
                  ),
                  const SizedBox(height: 2),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final maxTextWidth = constraints.hasBoundedWidth
                          ? constraints.maxWidth
                          : layout.width;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: maxTextWidth),
                            child: AdaptiveText.title(
                              widget.word.term,
                              style: t.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: b.slate,
                              ),
                            ),
                          ),
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: maxTextWidth),
                            child: AdaptiveText.body(
                              '(${widget.word.translation})',
                              minFontSize: 11.0,
                              maxFontSize: 15.0,
                              style: t.bodySmall?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: b.slate.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: l10n.tatoebaReloadTooltip,
              onPressed: _reloadRandom,
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: closeTooltip,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
        SizedBox(height: layout.gutter),
        const Divider(height: 1, thickness: 1),
        SizedBox(height: layout.gutter),

        // Contenu (intrinsèque pour compatibilité SingleChildScrollView)
        _TatoebaExamplesContent(
          word: widget.word,
          futureExamples: _futureExamples,
          onSpeak: (sentence) => voiceNotifier.speak(sentence.textSource),
        ),
      ],
    );
  }
}

class _TatoebaExamplesContent extends StatelessWidget {
  const _TatoebaExamplesContent({
    required this.word,
    required this.futureExamples,
    required this.onSpeak,
  });

  final Word word;
  final Future<List<TatoebaSentence>> futureExamples;
  final ValueChanged<TatoebaSentence> onSpeak;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    return FutureBuilder<List<TatoebaSentence>>(
      future: futureExamples,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: layout.gutter),
            child: ReadableMeasureBox(
              child: AdaptiveText.body(
                l10n.tatoebaLoadError,
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(color: b.pastelRed),
              ),
            ),
          );
        }

        final sentences = snapshot.data ?? [];
        if (sentences.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: layout.gutter),
            child: ReadableMeasureBox(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.search_off,
                    size: 40,
                    color: b.slate.withValues(alpha: 0.4),
                  ),
                  const SizedBox(height: 12),
                  AdaptiveText.body(
                    l10n.tatoebaNoExamples(word.term),
                    textAlign: TextAlign.center,
                    style: t.bodyMedium?.copyWith(
                      color: b.slate.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ReadableMeasureBox(
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < sentences.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _TatoebaSentenceCard(
                  sentence: sentences[i],
                  onSpeak: () => onSpeak(sentences[i]),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _TatoebaSentenceCard extends StatelessWidget {
  const _TatoebaSentenceCard({
    required this.sentence,
    required this.onSpeak,
  });

  final TatoebaSentence sentence;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: b.cardSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: b.slate, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: b.slate,
            offset: const Offset(2, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AdaptiveText.body(
                  sentence.textSource,
                  style: t.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: b.slate,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.volume_up, size: 20),
                tooltip: l10n.tatoebaListenSentence,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: onSpeak,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: b.chalk,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: b.lineGrey, width: 1),
            ),
            child: AdaptiveText.body(
              sentence.textTarget,
              minFontSize: 11.0,
              maxFontSize: 15.0,
              style: t.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: b.slate.withValues(alpha: 0.8),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: AdaptiveText.label(
              l10n.tatoebaSentenceLicense(sentence.id, sentence.license),
              maxLines: 2,
              softWrap: true,
              minFontSize: 9.0,
              maxFontSize: 11.0,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
                color: b.slate.withValues(alpha: 0.55),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
