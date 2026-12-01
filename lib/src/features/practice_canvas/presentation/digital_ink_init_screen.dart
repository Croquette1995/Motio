import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../../core/widgets/adaptive_bauhaus_dialog.dart';
import 'digital_ink_providers.dart';

class DigitalInkInitScreen extends ConsumerStatefulWidget {
  const DigitalInkInitScreen({super.key});

  @override
  ConsumerState<DigitalInkInitScreen> createState() =>
      _DigitalInkInitScreenState();
}

class _DigitalInkInitScreenState extends ConsumerState<DigitalInkInitScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(digitalInkModelNotifierProvider);
      if (state.status == ModelInitStatus.ready) {
        if (mounted) context.go('/');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final initState = ref.watch(digitalInkModelNotifierProvider);
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final isCompactHeight = layout.isCompactHeight;
    final cardPadding = isCompactHeight ? 20.0 : 28.0;
    final verticalPadding =
        isCompactHeight ? layout.gutter : math.max(layout.pageMargin, 24.0);
    final sectionGap = isCompactHeight ? 14.0 : 20.0;

    ref.listen<ModelInitState>(digitalInkModelNotifierProvider, (
      previous,
      next,
    ) {
      if (next.status == ModelInitStatus.ready) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.go('/');
        });
      }
    });

    return Scaffold(
      backgroundColor: b.chalk,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
            child: AdaptivePageContainer(
              maxWidth: 480.0,
              child: Container(
                padding: EdgeInsets.all(cardPadding),
                decoration: BoxDecoration(
                  color: b.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: b.slate, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: b.slate,
                      offset: const Offset(4, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: isCompactHeight ? 52 : 64,
                        height: isCompactHeight ? 52 : 64,
                        decoration: BoxDecoration(
                          color: b.pastelYellow,
                          shape: BoxShape.circle,
                          border: Border.all(color: b.slate, width: 2),
                        ),
                        child: Icon(
                          Icons.draw_outlined,
                          size: isCompactHeight ? 26 : 32,
                          color: b.slate,
                        ),
                      ),
                    ),
                    SizedBox(height: sectionGap),
                    AdaptiveText.headline(
                      l10n.appTitle,
                      style: t.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: b.slate,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    AdaptiveText.title(
                      l10n.inkSubtitle,
                      style: t.titleMedium?.copyWith(
                        color: b.pastelBlue,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: isCompactHeight ? 12.0 : 16.0),
                    const BauhausRule(),
                    SizedBox(height: sectionGap),
                    if (initState.status == ModelInitStatus.checking) ...[
                      AdaptiveText.body(
                        l10n.inkChecking,
                        style: t.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: b.slate,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: CircularProgressIndicator(color: b.slate),
                      ),
                    ] else if (initState.status ==
                        ModelInitStatus.downloading) ...[
                      AdaptiveText.body(
                        l10n.inkDownloading(
                          initState.currentLanguage.toUpperCase(),
                        ),
                        style: t.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: b.slate,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      AdaptiveText.body(
                        l10n.inkDownloadHint,
                        minFontSize: 11.0,
                        maxFontSize: 14.0,
                        style: t.bodySmall?.copyWith(
                          color: b.slate.withValues(alpha: 0.7),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: sectionGap),
                      LinearProgressIndicator(
                        value: initState.progress,
                        backgroundColor: b.lineGrey,
                        color: b.pastelBlue,
                        minHeight: 10,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      const SizedBox(height: 8),
                      AdaptiveText.label(
                        '${(initState.progress * 100).toInt()}%',
                        textAlign: TextAlign.center,
                        style: t.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: b.slate,
                        ),
                      ),
                    ] else if (initState.status == ModelInitStatus.error) ...[
                      Center(
                        child: Icon(
                          Icons.error_outline,
                          size: isCompactHeight ? 32 : 40,
                          color: b.pastelRed,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AdaptiveText.body(
                        initState.errorMessage ?? l10n.inkDownloadError,
                        style: t.bodyMedium?.copyWith(
                          color: b.pastelRed,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: sectionGap),
                      AdaptiveActionButtons(
                        stretchOnWide: true,
                        minWideWidth: 280.0,
                        children: [
                          OutlinedButton(
                            onPressed: () => context.go('/'),
                            child: AdaptiveText.label(
                              l10n.inkIgnore,
                              maxLines: 2,
                              softWrap: true,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: b.slate),
                            ),
                          ),
                          FilledButton(
                            onPressed: () {
                              ref
                                  .read(
                                    digitalInkModelNotifierProvider.notifier,
                                  )
                                  .initializeModels();
                            },
                            child: AdaptiveText.label(
                              l10n.inkRetry,
                              maxLines: 2,
                              softWrap: true,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: b.cardSurface),
                            ),
                          ),
                        ],
                      ),
                    ] else if (initState.status == ModelInitStatus.ready) ...[
                      Center(
                        child: Icon(
                          Icons.check_circle_outline,
                          size: isCompactHeight ? 32 : 40,
                          color: b.pastelMint,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AdaptiveText.title(
                        l10n.inkReady,
                        style: t.titleSmall?.copyWith(
                          color: b.slate,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: sectionGap),
                      FilledButton(
                        onPressed: () => context.go('/'),
                        child: AdaptiveText.label(
                          l10n.inkContinue,
                          maxLines: 2,
                          softWrap: true,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: b.cardSurface),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
