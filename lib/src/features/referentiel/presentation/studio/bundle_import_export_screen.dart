import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../l10n/generated/app_localizations.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/bauhaus_theme.dart';
import '../../application/ai_prompt_generator.dart';
import '../../application/referentiel_controllers.dart';
import '../../application/referentiel_import_service.dart';

class BundleImportExportScreen extends ConsumerStatefulWidget {
  const BundleImportExportScreen({super.key});

  @override
  ConsumerState<BundleImportExportScreen> createState() =>
      _BundleImportExportScreenState();
}

class _BundleImportExportScreenState
    extends ConsumerState<BundleImportExportScreen> {
  final TextEditingController _jsonCtrl = TextEditingController();
  ImportReport? _report;
  bool _isBusy = false;

  @override
  void dispose() {
    _jsonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final langAsync = ref.watch(activeLanguageRecordProvider);
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    return langAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(
          toolbarHeight: layout.isCompactHeight ? 48.0 : null,
          title: AdaptiveText.title(
            l10n.studioImportExportTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: Center(child: CircularProgressIndicator(color: b.slate)),
      ),
      error: (e, _) => Scaffold(
        body: Center(
          child: AdaptivePageContainer(
            child: ReadableMeasureBox(
              child: AdaptiveText.body(
                l10n.referentielLoadError(e.toString()),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
      data: (lang) {
        if (lang == null) {
          return Scaffold(
            body: Center(
              child: AdaptivePageContainer(
                child: ReadableMeasureBox(
                  child: AdaptiveText.body(
                    l10n.studioNoActiveLanguage,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }

        final primaryContent = Column(
          key: const ValueKey('studio-bundle-primary-pane'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              key: const ValueKey('studio-bundle-toolbar'),
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: Text(l10n.studioCopyAiPrompt),
                  onPressed: () async {
                    final repo = ref.read(referentielRepositoryProvider);
                    final conjs = await repo.getConjugations(
                      lang.id,
                      publishedOnly: false,
                    );
                    final decls = await repo.getDeclensions(
                      lang.id,
                      publishedOnly: false,
                    );
                    final lessons = await repo.getLessons(
                      lang.id,
                      publishedOnly: false,
                    );
                    final prompt = AiPromptGenerator.generateSystemPrompt(
                      language: lang,
                      sampleConjugations: conjs,
                      sampleDeclensions: decls,
                      sampleLessons: lessons,
                    );
                    await Clipboard.setData(ClipboardData(text: prompt));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(l10n.studioAiPromptCopied(lang.code)),
                        ),
                      );
                    }
                  },
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: Text(l10n.studioExportJson),
                  onPressed: () async {
                    final repo = ref.read(referentielRepositoryProvider);
                    final bundle = await repo.exportBundle(
                      lang,
                      publishedOnly: false,
                    );
                    final pretty =
                        const JsonEncoder.withIndent('  ').convert(bundle);
                    _jsonCtrl.text = pretty;
                    await Clipboard.setData(ClipboardData(text: pretty));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.studioBundleExported)),
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _jsonCtrl,
              maxLines: layout.isCompactHeight ? 6 : 14,
              style: t.bodySmall?.copyWith(fontFamily: 'monospace'),
              decoration: InputDecoration(
                labelText: l10n.studioJsonBundleLabel,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.upload_file),
              label: Text(
                _isBusy ? l10n.studioImporting : l10n.studioImportUpsert,
              ),
              onPressed: _isBusy
                  ? null
                  : () async {
                      setState(() => _isBusy = true);
                      final service = ref.read(referentielImportServiceProvider);
                      final rep = await service.importBundleJsonString(
                        _jsonCtrl.text,
                        targetLanguage: lang,
                      );
                      ref.invalidate(referentielConjugationsProvider);
                      ref.invalidate(referentielDeclensionsProvider);
                      ref.invalidate(referentielLessonsProvider);
                      if (mounted) {
                        setState(() {
                          _report = rep;
                          _isBusy = false;
                        });
                      }
                    },
            ),
          ],
        );

        final supportingContent = _buildSupportingReport(context);

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: layout.isCompactHeight ? 48.0 : null,
            title: AdaptiveText.title(
              l10n.studioBundleTitle(lang.code.toUpperCase()),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.slate,
              ),
            ),
          ),
          body: layout.isExpandedOrLarger
              ? AdaptivePageContainer(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final pane = Padding(
                        padding: EdgeInsets.symmetric(vertical: layout.gutter),
                        child: AdaptiveSupportingPane(
                          fillHeight: true,
                          supportingFraction: 0.42,
                          minSupportingWidth: 280.0,
                          maxSupportingWidth: 480.0,
                          primaryPane: SingleChildScrollView(
                            child: primaryContent,
                          ),
                          supportingPane: SingleChildScrollView(
                            child: supportingContent,
                          ),
                        ),
                      );
                      if (constraints.hasBoundedHeight) {
                        return SizedBox(
                          height: constraints.maxHeight,
                          child: pane,
                        );
                      }
                      return pane;
                    },
                  ),
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.symmetric(vertical: layout.gutter),
                  child: AdaptivePageContainer(
                    child: _report == null
                        ? primaryContent
                        : AdaptiveSupportingPane(
                            primaryPane: primaryContent,
                            supportingPane: supportingContent,
                          ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildSupportingReport(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    if (_report == null) {
      return Container(
        key: const ValueKey('studio-bundle-supporting-pane'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: b.cardSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: b.slate, width: 1.5),
          boxShadow: [
            BoxShadow(color: b.slate, offset: const Offset(2, 2), blurRadius: 0),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AdaptiveText.label(
              l10n.studioImportReportTitle,
              maxLines: 2,
              style: t.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.slate,
              ),
            ),
            const SizedBox(height: 8),
            ReadableMeasureBox(
              alignment: Alignment.centerLeft,
              child: AdaptiveText.body(
                l10n.studioImportReportEmpty,
                style: t.bodyMedium?.copyWith(
                  color: b.slate.withValues(alpha: 0.78),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      key: const ValueKey('studio-bundle-supporting-pane'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _report!.success
            ? b.pastelMint.withValues(alpha: 0.25)
            : b.pastelRed.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: b.slate, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AdaptiveText.title(
            _report!.success
                ? l10n.studioImportSuccess
                : l10n.studioImportErrors,
            style: t.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: b.slate,
            ),
          ),
          const SizedBox(height: 6),
          if (_report!.success)
            AdaptiveText.body(
              l10n.studioImportUpsertReport(
                _report!.upsertedConjugations,
                _report!.upsertedDeclensions,
                _report!.upsertedLessons,
              ),
              style: t.bodyMedium?.copyWith(color: b.slate),
            ),
          if (_report!.errors.isNotEmpty) ...[
            const SizedBox(height: 8),
            ..._report!.errors.map(
              (e) => AdaptiveText.body(
                '• $e',
                style: t.bodySmall?.copyWith(color: b.slate),
              ),
            ),
          ],
          if (_report!.warnings.isNotEmpty) ...[
            const SizedBox(height: 8),
            AdaptiveText.label(
              l10n.studioCompletenessWarnings,
              style: t.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: b.slate,
              ),
            ),
            ..._report!.warnings.map(
              (w) => AdaptiveText.body(
                '• $w',
                style: t.bodySmall?.copyWith(color: b.slate),
              ),
            ),
          ],
          if (_report!.createdSkeletons.isNotEmpty) ...[
            const SizedBox(height: 8),
            AdaptiveText.body(
              l10n.studioCreatedSkeletons(_report!.createdSkeletons.join(', ')),
              style: t.bodySmall?.copyWith(color: b.slate),
            ),
          ],
          if (_report!.unpublishedRecords.isNotEmpty) ...[
            const SizedBox(height: 8),
            AdaptiveText.body(
              l10n.studioBackToDrafts(_report!.unpublishedRecords.join(', ')),
              style: t.bodySmall?.copyWith(color: b.slate),
            ),
          ],
        ],
      ),
    );
  }
}
