import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../../core/widgets/adaptive_bauhaus_dialog.dart';
import '../application/level_up_suggestion_controller.dart';
import 'settings_l10n.dart';

/// Bannière de suggestion de montée en niveau affichée sur le dashboard
/// quand les critères de maîtrise du niveau actif sont atteints. Se replie
/// après acceptation ou refus (rouvrable depuis les Paramètres).
class LevelUpBanner extends ConsumerWidget {
  const LevelUpBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(levelUpSuggestionDisplayProvider);
    if (!state.isBannerVisible) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final suggestion = state.suggestion!;
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final layout = context.layout;

    return Container(
      margin: EdgeInsets.only(bottom: layout.gutter + 4),
      padding: EdgeInsets.all(layout.isCompactHeight ? 14 : 16),
      decoration: BoxDecoration(
        color: b.pastelMint.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: b.slate, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: b.slate,
            offset: const Offset(3, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(Icons.emoji_events, size: 18, color: b.slate),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AdaptiveText.label(
                  l10n.levelUpBannerTitle,
                  maxLines: 2,
                  softWrap: true,
                  minFontSize: 10.0,
                  maxFontSize: 13.0,
                  style: t.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                    color: b.slate.withValues(alpha: 0.65),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ReadableMeasureBox(
            alignment: Alignment.centerLeft,
            child: AdaptiveText.body(
              levelUpSuggestionMessage(l10n, suggestion),
              style: t.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: b.slate,
              ),
            ),
          ),
          const SizedBox(height: 12),
          AdaptiveActionButtons(
            stretchOnWide: true,
            minWideWidth: 340.0,
            spacing: layout.gutter,
            children: [
              FilledButton(
                onPressed: () => ref
                    .read(levelUpSuggestionStateProvider.notifier)
                    .accept(),
                child: AdaptiveText.label(
                  l10n.levelUpBannerAccept(suggestion.targetLevel.code),
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: b.cardSurface,
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: () => ref
                    .read(levelUpSuggestionStateProvider.notifier)
                    .decline(),
                child: AdaptiveText.label(
                  l10n.levelUpBannerLater,
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: b.slate,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
