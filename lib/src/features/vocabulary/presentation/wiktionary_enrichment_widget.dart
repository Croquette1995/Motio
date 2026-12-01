import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../data/wiktionary_provider.dart';
import '../domain/word_details.dart';

class WiktionaryEnrichmentWidget extends ConsumerStatefulWidget {
  final String term;
  final bool collapsible;
  final bool initiallyExpanded;

  const WiktionaryEnrichmentWidget({
    super.key,
    required this.term,
    this.collapsible = true,
    this.initiallyExpanded = false,
  });

  @override
  ConsumerState<WiktionaryEnrichmentWidget> createState() =>
      _WiktionaryEnrichmentWidgetState();
}

class _WiktionaryEnrichmentWidgetState
    extends ConsumerState<WiktionaryEnrichmentWidget> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = !widget.collapsible || widget.initiallyExpanded;
  }

  @override
  void didUpdateWidget(covariant WiktionaryEnrichmentWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collapsible != widget.collapsible ||
        oldWidget.initiallyExpanded != widget.initiallyExpanded ||
        oldWidget.term != widget.term) {
      _isExpanded = !widget.collapsible || widget.initiallyExpanded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final headerTitle = Row(
      children: [
        Icon(
          Icons.auto_awesome,
          size: 16,
          color: b.slate,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AdaptiveText.label(
            l10n.wiktionaryDetailsTitle,
            maxLines: 2,
            softWrap: true,
            minFontSize: 11.0,
            maxFontSize: 14.0,
            style: t.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              color: b.slate,
            ),
          ),
        ),
      ],
    );

    if (!widget.collapsible) {
      return Container(
        margin: const EdgeInsets.only(top: 10.0),
        padding: const EdgeInsets.all(14.0),
        decoration: BoxDecoration(
          color: b.chalk,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: b.slate,
            width: 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            headerTitle,
            const SizedBox(height: 10),
            Divider(height: 1, thickness: 1, color: b.lineGrey),
            const SizedBox(height: 10),
            _buildDetailsContent(context),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 10.0),
      decoration: BoxDecoration(
        color: b.chalk,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: b.slate,
          width: 1.0,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey('wiktionary_${widget.term}'),
          initiallyExpanded: _isExpanded,
          shape: const Border(),
          collapsedShape: const Border(),
          backgroundColor: Colors.transparent,
          collapsedBackgroundColor: Colors.transparent,
          title: headerTitle,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          onExpansionChanged: (expanded) {
            setState(() {
              _isExpanded = expanded;
            });
          },
          children: [
            if (_isExpanded) _buildDetailsContent(context),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsContent(BuildContext context) {
    final detailsAsync = ref.watch(wordDetailsProvider(widget.term));
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return detailsAsync.when(
      data: (details) {
        if (details.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: AdaptiveText.body(
              l10n.wiktionaryNoData,
              minFontSize: 11.0,
              maxFontSize: 14.0,
              style: t.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: b.slate.withValues(alpha: 0.6),
              ),
            ),
          );
        }

        // Group definitions by part of speech
        final Map<String, List<WordDefinition>> groupedDefs = {};
        for (final def in details.definitions) {
          groupedDefs.putIfAbsent(def.partOfSpeech, () => []).add(def);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // French Cognitive Bridge / Pont Linguistique
            if (details.linguisticBridge != null &&
                details.linguisticBridge!.isNotEmpty) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 12.0),
                padding: const EdgeInsets.all(12.0),
                decoration: BoxDecoration(
                  color: b.pastelBlue.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: b.slate, width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.hub, size: 16, color: b.slate),
                        const SizedBox(width: 6),
                        Expanded(
                          child: AdaptiveText.label(
                            l10n.wiktionaryFrenchBridge,
                            maxLines: 2,
                            softWrap: true,
                            minFontSize: 10.0,
                            maxFontSize: 13.0,
                            style: t.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: b.slate,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    AdaptiveText.body(
                      details.linguisticBridge!,
                      minFontSize: 12.0,
                      maxFontSize: 15.0,
                      style: t.bodyMedium?.copyWith(
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                        color: b.slate,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Definitions group
            if (groupedDefs.isNotEmpty) ...[
              const SizedBox(height: 4),
              AdaptiveText.title(
                l10n.wiktionaryDefinitions,
                minFontSize: 12.0,
                maxFontSize: 15.0,
                style: t.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: b.slate,
                ),
              ),
              const SizedBox(height: 4),
              ...groupedDefs.entries.map((entry) {
                final pos = entry.key;
                final defs = entry.value;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: b.pastelYellow,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: b.slate, width: 0.8),
                        ),
                        child: AdaptiveText.label(
                          pos,
                          maxLines: 2,
                          softWrap: true,
                          minFontSize: 10.0,
                          maxFontSize: 13.0,
                          style: t.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: b.slate,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...defs.map(
                        (d) => Padding(
                          padding: const EdgeInsets.only(left: 6.0, bottom: 4.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '• ',
                                style: t.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: b.slate,
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AdaptiveText.body(
                                      d.text,
                                      minFontSize: 12.0,
                                      maxFontSize: 15.0,
                                      style: t.bodyMedium?.copyWith(
                                        height: 1.25,
                                        color: b.slate,
                                      ),
                                    ),
                                    if (d.example != null &&
                                        d.example!.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: AdaptiveText.body(
                                          l10n.wiktionaryExample(d.example!),
                                          minFontSize: 11.0,
                                          maxFontSize: 14.0,
                                          style: t.bodySmall?.copyWith(
                                            fontStyle: FontStyle.italic,
                                            color: b.slate.withValues(alpha: 0.7),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],

            // Synonyms
            if (details.synonyms.isNotEmpty) ...[
              const SizedBox(height: 6),
              AdaptiveText.title(
                l10n.wiktionarySynonyms,
                minFontSize: 12.0,
                maxFontSize: 15.0,
                style: t.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: b.slate,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: details.synonyms
                    .map(
                      (syn) => Chip(
                        label: Text(
                          syn,
                          style: t.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: b.slate,
                          ),
                        ),
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        backgroundColor: b.cardSurface,
                        side: BorderSide(color: b.slate, width: 1.0),
                      ),
                    )
                    .toList(),
              ),
            ],

            // Translations
            if (details.translations.isNotEmpty) ...[
              const SizedBox(height: 8),
              AdaptiveText.title(
                l10n.wiktionaryTranslations,
                minFontSize: 12.0,
                maxFontSize: 15.0,
                style: t.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: b.slate,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: details.translations
                    .map(
                      (tr) => Chip(
                        label: Text(
                          '${tr.language}: ${tr.term}',
                          style: t.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: b.slate,
                          ),
                        ),
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        backgroundColor: b.pastelBlue.withValues(alpha: 0.25),
                        side: BorderSide(color: b.slate, width: 1.0),
                      ),
                    )
                    .toList(),
              ),
            ],

            // Etymology
            if (details.etymology != null &&
                details.etymology!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Divider(height: 12, thickness: 1, color: b.lineGrey),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.history_edu, size: 14, color: b.slate),
                  const SizedBox(width: 6),
                  Expanded(
                    child: AdaptiveText.body(
                      l10n.wiktionaryEtymology(details.etymology!),
                      minFontSize: 11.0,
                      maxFontSize: 14.0,
                      style: t.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: b.slate.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      },
      loading: () => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: b.slate),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: AdaptiveText.body(
                  l10n.wiktionaryLoading,
                  minFontSize: 11.0,
                  maxFontSize: 14.0,
                  style: t.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: b.slate,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      error: (_, __) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: AdaptiveText.body(
          l10n.wiktionaryLoadError,
          minFontSize: 11.0,
          maxFontSize: 14.0,
          style: t.bodySmall?.copyWith(
            fontStyle: FontStyle.italic,
            color: b.pastelRed,
          ),
        ),
      ),
    );
  }
}
