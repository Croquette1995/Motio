import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../theme/bauhaus_theme.dart';
import 'adaptive_text.dart';
import 'breakpoints.dart';

/// Conteneur de page canonique M3 appliquant les marges adaptatives
/// (`16 / 24 / 32`) et un centrage borné par `maxWidth` sur grands écrans.
class AdaptivePageContainer extends StatelessWidget {
  const AdaptivePageContainer({
    super.key,
    required this.child,
    this.maxWidth,
    this.padding,
    this.centerContent = true,
  });

  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;
  final bool centerContent;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final effectivePadding = padding ?? layout.pagePadding;
    final effectiveMaxWidth = maxWidth ?? layout.maxContentWidth;

    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedPadding = effectivePadding.resolve(
          Directionality.of(context),
        );
        final padded = Padding(
          padding: resolvedPadding,
          child: constraints.hasBoundedWidth
              ? SizedBox(
                  width: math.min(
                    math.max(
                      0.0,
                      constraints.maxWidth - resolvedPadding.horizontal,
                    ),
                    effectiveMaxWidth,
                  ),
                  child: child,
                )
              : ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: effectiveMaxWidth),
                  child: child,
                ),
        );

        if (!centerContent) return padded;
        return Align(alignment: Alignment.topCenter, child: padded);
      },
    );
  }
}

/// Layout canonique Material Design 3 *List-Detail*.
///
/// - En `compact` / `medium` : affiche un seul panneau ([detailPane] s'il est
///   non nul, sinon [listPane]).
/// - En `expanded` et au-delà : affiche les deux panneaux côte à côte séparés
///   par `context.layout.gutter`, avec encadrement Bauhaus et placeholder
///   localisé lorsqu'aucun élément n'est sélectionné.
class AdaptiveListDetail extends StatelessWidget {
  const AdaptiveListDetail({
    super.key,
    required this.listPane,
    required this.detailPane,
    this.detailPlaceholder,
    this.listFraction = 0.38,
    this.minListWidth = 280.0,
    this.maxListWidth = 420.0,
    this.decorateDetailPane = true,
  });

  final Widget listPane;
  final Widget? detailPane;
  final Widget? detailPlaceholder;
  final double listFraction;
  final double minListWidth;
  final double maxListWidth;
  final bool decorateDetailPane;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    if (!layout.isExpandedOrLarger) {
      return detailPane ?? listPane;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : layout.width;
        final gutter = layout.gutter;
        final maxSafeList = math.max(0.0, availableWidth - gutter - 240.0);
        final listWidth = math.min(
          (availableWidth * listFraction).clamp(minListWidth, maxListWidth),
          maxSafeList,
        );

        final resolvedDetail =
            detailPane ??
            detailPlaceholder ??
            const _DefaultListDetailPlaceholder();

        final detailWidget = decorateDetailPane
            ? _BauhausPaneFrame(child: resolvedDetail)
            : resolvedDetail;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: listWidth, child: listPane),
            SizedBox(width: gutter),
            Expanded(child: detailWidget),
          ],
        );
      },
    );
  }
}

class _DefaultListDetailPlaceholder extends StatelessWidget {
  const _DefaultListDetailPlaceholder();

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(context.layout.pageMargin),
        child: ReadableMeasureBox(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: b.pastelYellow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: b.slate, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: b.slate,
                      offset: const Offset(2, 2),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Icon(Icons.view_sidebar_outlined, color: b.slate),
              ),
              const SizedBox(height: 16),
              AdaptiveText.body(
                l10n.responsiveSelectItemHint,
                textAlign: TextAlign.center,
                style: TextStyle(color: b.slate.withValues(alpha: 0.78)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BauhausPaneFrame extends StatelessWidget {
  const _BauhausPaneFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;

    return Container(
      decoration: BoxDecoration(
        color: b.cardSurface,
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
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// Layout canonique Material Design 3 *Supporting Pane*.
///
/// - En `compact` / `medium` : empile verticalement [primaryPane] puis
///   [supportingPane] avec l'espacement `context.layout.gutter`.
/// - En `expanded` et au-delà : affiche [primaryPane] et [supportingPane] côte
///   à côte.
class AdaptiveSupportingPane extends StatelessWidget {
  const AdaptiveSupportingPane({
    super.key,
    required this.primaryPane,
    required this.supportingPane,
    this.supportingFraction = 0.34,
    this.minSupportingWidth = 260.0,
    this.maxSupportingWidth = 400.0,
    this.fillHeight = false,
  });

  final Widget primaryPane;
  final Widget supportingPane;
  final double supportingFraction;
  final double minSupportingWidth;
  final double maxSupportingWidth;

  /// Si vrai, étire verticalement les deux panneaux côte à côte (utile lorsque
  /// les panneaux gèrent leur propre défilement).
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final gutter = layout.gutter;

    if (!layout.isExpandedOrLarger) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          primaryPane,
          SizedBox(height: gutter),
          supportingPane,
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : layout.width;
        final maxSafeSupporting = math.max(0.0, availableWidth - gutter - 260.0);
        final supportingWidth = math.min(
          (availableWidth * supportingFraction).clamp(
            minSupportingWidth,
            maxSupportingWidth,
          ),
          maxSafeSupporting,
        );

        return Row(
          crossAxisAlignment: fillHeight
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.start,
          children: [
            Expanded(child: primaryPane),
            SizedBox(width: gutter),
            SizedBox(width: supportingWidth, child: supportingPane),
          ],
        );
      },
    );
  }
}

/// Grille responsive pilotée par [LayoutBuilder] à hauteur intrinsèque.
///
/// Calcule dynamiquement le nombre de colonnes depuis `minItemWidth` et la
/// largeur réelle du conteneur sans imposer de `childAspectRatio` rigide qui
/// couperait les textes lors de l'augmentation de `TextScaler`.
class AdaptiveResponsiveGrid extends StatelessWidget {
  const AdaptiveResponsiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 220.0,
    this.minColumns = 1,
    this.maxColumns = 4,
    this.spacing,
    this.runSpacing,
  });

  final List<Widget> children;
  final double minItemWidth;
  final int minColumns;
  final int maxColumns;
  final double? spacing;
  final double? runSpacing;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return const SizedBox.shrink();
    }

    final layout = context.layout;
    final effectiveSpacing = spacing ?? layout.gutter;
    final effectiveRunSpacing = runSpacing ?? layout.gutter;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : layout.width;
        final rawCols =
            ((availableWidth + effectiveSpacing) /
                    (minItemWidth + effectiveSpacing))
                .floor();
        final int columns = rawCols
            .clamp(
              math.max(1, minColumns),
              math.max(math.max(1, minColumns), maxColumns),
            )
            .toInt();

        if (columns == 1) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: effectiveRunSpacing),
                children[i],
              ],
            ],
          );
        }

        final rows = <Widget>[];
        for (var start = 0; start < children.length; start += columns) {
          if (rows.isNotEmpty) {
            rows.add(SizedBox(height: effectiveRunSpacing));
          }
          final rowChildren = <Widget>[];
          for (var col = 0; col < columns; col++) {
            if (col > 0) {
              rowChildren.add(SizedBox(width: effectiveSpacing));
            }
            final itemIndex = start + col;
            if (itemIndex < children.length) {
              rowChildren.add(Expanded(child: children[itemIndex]));
            } else {
              rowChildren.add(const Expanded(child: SizedBox.shrink()));
            }
          }
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: rowChildren,
            ),
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}

/// Affiche une modale adaptative conforme à Material Design 3 et au thème
/// Bauhaus Pastel :
/// - En `compact` : `showModalBottomSheet` stylisé Bauhaus Pastel.
/// - En `medium` et au-delà : `showDialog` dimensionné avec bordure `1.5px`
///   et ombre franche sans flou.
Future<T?> showAdaptiveBauhausModal<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  bool isDismissible = true,
  bool useRootNavigator = false,
  double maxDialogWidth = 520.0,
  double maxHeightFraction = 0.85,
  EdgeInsetsGeometry? contentPadding,
}) {
  final layout = ResponsiveScope.of(context);
  final b = context.bauhaus;
  final textTheme = Theme.of(context).textTheme;
  final closeTooltip = MaterialLocalizations.of(context).closeButtonTooltip;
  final effectivePadding =
      contentPadding ?? EdgeInsets.all(layout.pageMargin);

  Widget buildHeader(BuildContext modalContext) {
    if (title == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: layout.gutter),
      child: Row(
        children: [
          Expanded(
            child: AdaptiveText.title(
              title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.slate,
              ),
              maxLines: 2,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: closeTooltip,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            onPressed: () => Navigator.of(modalContext).maybePop(),
            icon: Icon(Icons.close, color: b.slate, size: 20),
          ),
        ],
      ),
    );
  }

  if (layout.isCompactWidth) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: isDismissible,
      useRootNavigator: useRootNavigator,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final maxHeight =
            MediaQuery.sizeOf(sheetContext).height * maxHeightFraction;
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Container(
              decoration: BoxDecoration(
                color: b.cardSurface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                border: Border.all(color: b.slate, width: 1.5),
              ),
              child: SingleChildScrollView(
                padding: effectivePadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: b.lineGrey,
                          borderRadius: BorderRadius.circular(2),
                          border: Border.all(color: b.slate, width: 1),
                        ),
                      ),
                    ),
                    buildHeader(sheetContext),
                    builder(sheetContext),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  return showDialog<T>(
    context: context,
    barrierDismissible: isDismissible,
    useRootNavigator: useRootNavigator,
    builder: (dialogContext) {
      final screenSize = MediaQuery.sizeOf(dialogContext);
      final maxHeight = screenSize.height * maxHeightFraction;
      final resolvedMaxWidth = math.min(
        maxDialogWidth,
        math.max(280.0, screenSize.width - (layout.pageMargin * 2)),
      );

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
            maxHeight: maxHeight,
          ),
          child: Container(
            decoration: ShapeDecoration(
              color: b.cardSurface,
              shape: bauhausBorder(radius: 14, color: b.slate, width: 1.5),
              shadows: [
                BoxShadow(
                  color: b.slate,
                  offset: const Offset(4, 4),
                  blurRadius: 0,
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              padding: effectivePadding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  buildHeader(dialogContext),
                  builder(dialogContext),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
