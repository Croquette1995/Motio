import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../responsive/responsive.dart';
import '../theme/bauhaus_theme.dart';

/// Boîte de dialogue Bauhaus Pastel adaptative avec défilement complet sécurisé
/// sur les hauteurs compactes (`< 480dp`) et forts facteurs d'échelle texte.
class AdaptiveBauhausDialog extends StatelessWidget {
  const AdaptiveBauhausDialog({
    super.key,
    this.title,
    required this.content,
    this.actions = const [],
    this.maxWidth = 460.0,
    this.maxHeightFraction = 0.88,
  });

  final Widget? title;
  final Widget content;
  final List<Widget> actions;
  final double maxWidth;
  final double maxHeightFraction;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final b = context.bauhaus;
    final resolvedMaxWidth = math.min(
      maxWidth,
      math.max(280.0, layout.width - (layout.pageMargin * 2)),
    );
    final resolvedMaxHeight = layout.height * maxHeightFraction;
    final verticalPadding = layout.isCompactHeight
        ? layout.gutter
        : math.min(layout.pageMargin, 20.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(
        horizontal: layout.pageMargin,
        vertical: layout.gutter,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: resolvedMaxWidth,
          maxHeight: resolvedMaxHeight,
        ),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            shadows: [
              BoxShadow(
                color: b.slate,
                offset: const Offset(4, 4),
                blurRadius: 0,
              ),
            ],
          ),
          child: Material(
            color: b.cardSurface,
            shape: bauhausBorder(radius: 14, color: b.slate, width: 1.5),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: layout.pageMargin,
                vertical: verticalPadding,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null) ...[
                    title!,
                    SizedBox(height: layout.gutter),
                  ],
                  content,
                  if (actions.isNotEmpty) ...[
                    SizedBox(height: layout.gutter * 1.25),
                    AdaptiveActionButtons(children: actions),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barre de boutons adaptative :
/// - Sur largeur étroite (ou fort [TextScaler]), empile les boutons
///   verticalement pleine largeur.
/// - Sur largeur confortable, les dispose en ligne (avec [Row] étiré si
///   [stretchOnWide] est vrai, sinon en [Wrap] aligné à droite).
class AdaptiveActionButtons extends StatelessWidget {
  const AdaptiveActionButtons({
    super.key,
    required this.children,
    this.stretchOnWide = false,
    this.minWideWidth = 340.0,
    this.spacing,
  });

  final List<Widget> children;
  final bool stretchOnWide;
  final double minWideWidth;
  final double? spacing;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return const SizedBox.shrink();
    }

    final gap = spacing ?? context.layout.gutter;
    final textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.5);
    final extraButtons = math.max(0, children.length - 2);
    final effectiveMinWideWidth =
        (minWideWidth + extraButtons * 96.0) * textScale;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow =
            constraints.hasBoundedWidth &&
            constraints.maxWidth < effectiveMinWideWidth;

        if (isNarrow || children.length == 1) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: math.min(gap, 10.0)),
                children[i],
              ],
            ],
          );
        }

        if (stretchOnWide) {
          return Row(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(width: gap),
                Expanded(child: children[i]),
              ],
            ],
          );
        }

        return Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: gap,
          runSpacing: math.min(gap, 10.0),
          children: children,
        );
      },
    );
  }
}
