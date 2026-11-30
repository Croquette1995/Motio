import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../application/level_unlock_controller.dart';
import '../domain/cefr_level.dart';
import 'settings_l10n.dart';

/// Dialogue affichant le critère de déblocage d'un niveau supérieur verrouillé,
/// avec un déverrouillage manuel explicite (« Je suis certain de mon niveau »).
class LevelUnlockDialog extends ConsumerWidget {
  const LevelUnlockDialog({super.key, required this.level});

  final CefrLevel level;

  static Future<void> show(BuildContext context, CefrLevel level) =>
      showDialog<void>(context: context, builder: (_) => LevelUnlockDialog(level: level));

  Future<void> _confirmManualUnlock(BuildContext context, WidgetRef ref) async {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.settingsUnlockNowTitle(level.code)),
        content: Text(
          l10n.settingsUnlockNowContent(level.code),
          style: const TextStyle(height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: b.slate,
              foregroundColor: b.cardSurface,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.settingsUnlockNowConfirm(level.code)),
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

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: b.slate, width: 1.5),
      ),
      title: Row(
        children: [
          Icon(Icons.lock, size: 20, color: b.slate),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              l10n.settingsUnlockTitle(level.code),
              style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: requirement == null
          ? const SizedBox(
              width: 220,
              height: 60,
              child: Center(child: CircularProgressIndicator()),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  levelUnlockMessage(l10n, requirement, target: level),
                  style: t.bodyMedium?.copyWith(height: 1.4),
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
                Text(
                  l10n.settingsUnlockProgress(
                      requirement.masteredWords, requirement.requiredWords),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: b.slate.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.settingsUnlockLater),
        ),
        TextButton(
          onPressed: requirement == null
              ? null
              : () => _confirmManualUnlock(context, ref),
          child: Text(
            l10n.settingsUnlockManualConfirm,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
