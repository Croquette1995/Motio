import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../../core/widgets/adaptive_bauhaus_dialog.dart';
import '../application/level_unlock_controller.dart';
import '../domain/cefr_level.dart';
import 'settings_l10n.dart';

/// Dialogue affichant le critère de déblocage d'un niveau supérieur verrouillé,
/// avec un déverrouillage manuel explicite (« Je suis certain de mon niveau »).
class LevelUnlockDialog extends ConsumerWidget {
  const LevelUnlockDialog({super.key, required this.level});

  final CefrLevel level;

  static Future<void> show(BuildContext context, CefrLevel level) =>
      showDialog<void>(
        context: context,
        builder: (_) => LevelUnlockDialog(level: level),
      );

  Future<void> _confirmManualUnlock(BuildContext context, WidgetRef ref) async {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdaptiveBauhausDialog(
        title: AdaptiveText.title(
          l10n.settingsUnlockNowTitle(level.code),
          style: t.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: b.slate,
          ),
        ),
        content: ReadableMeasureBox(
          alignment: Alignment.centerLeft,
          child: AdaptiveText.body(
            l10n.settingsUnlockNowContent(level.code),
            style: t.bodyMedium?.copyWith(height: 1.4, color: b.slate),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: AdaptiveText.label(
              l10n.commonCancel,
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: b.slate,
              foregroundColor: b.cardSurface,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: AdaptiveText.label(
              l10n.settingsUnlockNowConfirm(level.code),
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
              style: TextStyle(color: b.cardSurface),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ref.read(levelUnlockStateProvider.notifier).unlockManually(level);

    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final requirement = ref
        .watch(levelUnlockStateProvider)
        .valueOrNull
        ?.requirementFor(level);

    return AdaptiveBauhausDialog(
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.lock, size: 20, color: b.slate),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AdaptiveText.title(
              l10n.settingsUnlockTitle(level.code),
              style: t.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.slate,
              ),
            ),
          ),
        ],
      ),
      content: requirement == null
          ? const SizedBox(
              height: 60,
              child: Center(child: CircularProgressIndicator()),
            )
          : ReadableMeasureBox(
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdaptiveText.body(
                    levelUnlockMessage(l10n, requirement, target: level),
                    style: t.bodyMedium?.copyWith(height: 1.4, color: b.slate),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: requirement.progress,
                      minHeight: 8,
                      backgroundColor: b.chalk,
                      valueColor: AlwaysStoppedAnimation<Color>(b.slate),
                    ),
                  ),
                  const SizedBox(height: 6),
                  AdaptiveText.label(
                    l10n.settingsUnlockProgress(
                      requirement.masteredWords,
                      requirement.requiredWords,
                    ),
                    maxLines: 2,
                    softWrap: true,
                    minFontSize: 10.0,
                    maxFontSize: 13.0,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: b.slate.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: AdaptiveText.label(
            l10n.settingsUnlockLater,
            maxLines: 2,
            softWrap: true,
            textAlign: TextAlign.center,
          ),
        ),
        TextButton(
          onPressed: requirement == null
              ? null
              : () => _confirmManualUnlock(context, ref),
          child: AdaptiveText.label(
            l10n.settingsUnlockManualConfirm,
            maxLines: 2,
            softWrap: true,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
