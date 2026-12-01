import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

/// Classes de largeur Material Design 3 (Window Size Classes).
///
/// - [compact] : `< 600dp` (téléphone portrait)
/// - [medium] : `600–839dp` (tablette portrait / pliable déplié)
/// - [expanded] : `840–1199dp` (tablette paysage / petit desktop / mobile paysage)
/// - [large] : `1200–1599dp` (desktop standard)
/// - [extraLarge] : `>= 1600dp` (grand écran / ultra-wide)
enum WindowWidthClass {
  compact,
  medium,
  expanded,
  large,
  extraLarge;

  /// Détermine la classe de largeur M3 depuis une largeur logique en dp.
  factory WindowWidthClass.fromWidth(double width) {
    if (width < MotioBreakpoints.widthMedium) return WindowWidthClass.compact;
    if (width < MotioBreakpoints.widthExpanded) return WindowWidthClass.medium;
    if (width < MotioBreakpoints.widthLarge) return WindowWidthClass.expanded;
    if (width < MotioBreakpoints.widthExtraLarge) return WindowWidthClass.large;
    return WindowWidthClass.extraLarge;
  }

  bool get isCompact => this == WindowWidthClass.compact;
  bool get isMedium => this == WindowWidthClass.medium;
  bool get isExpanded => this == WindowWidthClass.expanded;
  bool get isLarge => this == WindowWidthClass.large;
  bool get isExtraLarge => this == WindowWidthClass.extraLarge;

  bool get isAtLeastMedium => index >= WindowWidthClass.medium.index;
  bool get isAtLeastExpanded => index >= WindowWidthClass.expanded.index;
  bool get isAtLeastLarge => index >= WindowWidthClass.large.index;
  bool get isAtLeastExtraLarge => index >= WindowWidthClass.extraLarge.index;
}

/// Classes de hauteur Material Design 3 (Window Height Size Classes).
///
/// - [compact] : `< 480dp` (mobile paysage / écran scindé)
/// - [medium] : `480–899dp` (mobile portrait / tablette paysage)
/// - [expanded] : `>= 900dp` (tablette portrait / grand desktop)
enum WindowHeightClass {
  compact,
  medium,
  expanded;

  /// Détermine la classe de hauteur M3 depuis une hauteur logique en dp.
  factory WindowHeightClass.fromHeight(double height) {
    if (height < MotioBreakpoints.heightMedium) return WindowHeightClass.compact;
    if (height < MotioBreakpoints.heightExpanded) {
      return WindowHeightClass.medium;
    }
    return WindowHeightClass.expanded;
  }

  bool get isCompact => this == WindowHeightClass.compact;
  bool get isMedium => this == WindowHeightClass.medium;
  bool get isExpanded => this == WindowHeightClass.expanded;

  bool get isAtLeastMedium => index >= WindowHeightClass.medium.index;
  bool get isAtLeastExpanded => index >= WindowHeightClass.expanded.index;
}

/// Seuils et métriques canoniques Material Design 3 de Motio.
abstract final class MotioBreakpoints {
  // Breakpoints largeur (dp)
  static const double widthMedium = 600.0;
  static const double widthExpanded = 840.0;
  static const double widthLarge = 1200.0;
  static const double widthExtraLarge = 1600.0;

  // Breakpoints hauteur (dp)
  static const double heightMedium = 480.0;
  static const double heightExpanded = 900.0;

  // Marges de page M3 (dp)
  static const double marginCompact = 16.0;
  static const double marginMedium = 24.0;
  static const double marginExpanded = 32.0;

  // Gouttières M3 (dp)
  static const double gutterCompact = 12.0;
  static const double gutterMedium = 16.0;
  static const double gutterExpanded = 24.0;

  // Largeurs maximales de contenu centré par palier
  static const double maxContentMedium = 840.0;
  static const double maxContentExpanded = 1080.0;
  static const double maxContentLarge = 1200.0;
  static const double maxContentExtraLarge = 1360.0;
}

/// Métriques de mise en page résolues à partir des dimensions de la fenêtre.
///
/// Fournies à toute l'arborescence via [ResponsiveScope] et accessibles via
/// `context.layout`.
@immutable
class MotioLayoutMetrics {
  const MotioLayoutMetrics({
    required this.size,
    required this.widthClass,
    required this.heightClass,
    required this.orientation,
    required this.pageMargin,
    required this.gutter,
    required this.typographyScale,
    required this.maxContentWidth,
    required this.gridColumns,
  });

  /// Calcule les métriques M3 à partir d'une [Size] logique.
  factory MotioLayoutMetrics.fromSize(Size size) {
    final width = size.width;
    final height = size.height;
    final widthClass = WindowWidthClass.fromWidth(width);
    final heightClass = WindowHeightClass.fromHeight(height);
    final orientation = width > height
        ? Orientation.landscape
        : Orientation.portrait;

    final double pageMargin;
    final double gutter;
    final double maxContentWidth;
    final int gridColumns;

    switch (widthClass) {
      case WindowWidthClass.compact:
        pageMargin = MotioBreakpoints.marginCompact;
        gutter = MotioBreakpoints.gutterCompact;
        maxContentWidth = double.infinity;
        gridColumns = 4;
      case WindowWidthClass.medium:
        pageMargin = MotioBreakpoints.marginMedium;
        gutter = MotioBreakpoints.gutterMedium;
        maxContentWidth = MotioBreakpoints.maxContentMedium;
        gridColumns = 8;
      case WindowWidthClass.expanded:
        pageMargin = MotioBreakpoints.marginExpanded;
        gutter = MotioBreakpoints.gutterExpanded;
        maxContentWidth = MotioBreakpoints.maxContentExpanded;
        gridColumns = 12;
      case WindowWidthClass.large:
        pageMargin = MotioBreakpoints.marginExpanded;
        gutter = MotioBreakpoints.gutterExpanded;
        maxContentWidth = MotioBreakpoints.maxContentLarge;
        gridColumns = 12;
      case WindowWidthClass.extraLarge:
        pageMargin = MotioBreakpoints.marginExpanded;
        gutter = MotioBreakpoints.gutterExpanded;
        maxContentWidth = MotioBreakpoints.maxContentExtraLarge;
        gridColumns = 12;
    }

    final typographyScale = _computeTypographyScale(
      width: width,
      widthClass: widthClass,
      heightClass: heightClass,
    );

    return MotioLayoutMetrics(
      size: size,
      widthClass: widthClass,
      heightClass: heightClass,
      orientation: orientation,
      pageMargin: pageMargin,
      gutter: gutter,
      typographyScale: typographyScale,
      maxContentWidth: maxContentWidth,
      gridColumns: gridColumns,
    );
  }

  /// Calcule les métriques M3 depuis le [MediaQuery] ambiant.
  factory MotioLayoutMetrics.fromContext(BuildContext context) {
    return MotioLayoutMetrics.fromSize(MediaQuery.sizeOf(context));
  }

  static double _computeTypographyScale({
    required double width,
    required WindowWidthClass widthClass,
    required WindowHeightClass heightClass,
  }) {
    // En hauteur compacte (mobile paysage / split-screen), on évite
    // d'agrandir la typographie pour préserver la hauteur utile.
    if (heightClass.isCompact) {
      if (width < 360.0) {
        final t = ((width - 280.0) / (360.0 - 280.0)).clamp(0.0, 1.0);
        return lerpDouble(0.92, 1.0, t)!;
      }
      return 1.0;
    }

    switch (widthClass) {
      case WindowWidthClass.compact:
        if (width < 360.0) {
          final t = ((width - 280.0) / (360.0 - 280.0)).clamp(0.0, 1.0);
          return lerpDouble(0.92, 1.0, t)!;
        }
        return 1.0;
      case WindowWidthClass.medium:
        final t =
            ((width - MotioBreakpoints.widthMedium) /
                    (MotioBreakpoints.widthExpanded -
                        MotioBreakpoints.widthMedium))
                .clamp(0.0, 1.0);
        return lerpDouble(1.02, 1.08, t)!;
      case WindowWidthClass.expanded:
        final t =
            ((width - MotioBreakpoints.widthExpanded) /
                    (MotioBreakpoints.widthLarge -
                        MotioBreakpoints.widthExpanded))
                .clamp(0.0, 1.0);
        return lerpDouble(1.08, 1.14, t)!;
      case WindowWidthClass.large:
        final t =
            ((width - MotioBreakpoints.widthLarge) /
                    (MotioBreakpoints.widthExtraLarge -
                        MotioBreakpoints.widthLarge))
                .clamp(0.0, 1.0);
        return lerpDouble(1.14, 1.20, t)!;
      case WindowWidthClass.extraLarge:
        return 1.20;
    }
  }

  final Size size;
  final WindowWidthClass widthClass;
  final WindowHeightClass heightClass;
  final Orientation orientation;

  /// Marge horizontale canonique M3 (`16`, `24`, `32`).
  final double pageMargin;

  /// Gouttière canonique M3 entre colonnes/panes (`12`, `16`, `24`).
  final double gutter;

  /// Facteur d'échelle typographique fluide basé sur la taille d'écran.
  final double typographyScale;

  /// Largeur maximale recommandée pour un conteneur de page centré.
  final double maxContentWidth;

  /// Nombre de colonnes de la grille canonique M3 (`4`, `8`, `12`).
  final int gridColumns;

  double get width => size.width;
  double get height => size.height;

  bool get isCompactWidth => widthClass.isCompact;
  bool get isMediumWidth => widthClass.isMedium;
  bool get isExpandedOrLarger => widthClass.isAtLeastExpanded;
  bool get isLargeOrLarger => widthClass.isAtLeastLarge;
  bool get isCompactHeight => heightClass.isCompact;
  bool get isLandscape => orientation == Orientation.landscape;
  bool get isPortrait => orientation == Orientation.portrait;

  EdgeInsets get pagePadding => EdgeInsets.symmetric(horizontal: pageMargin);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MotioLayoutMetrics &&
          runtimeType == other.runtimeType &&
          size == other.size &&
          widthClass == other.widthClass &&
          heightClass == other.heightClass &&
          orientation == other.orientation &&
          pageMargin == other.pageMargin &&
          gutter == other.gutter &&
          typographyScale == other.typographyScale &&
          maxContentWidth == other.maxContentWidth &&
          gridColumns == other.gridColumns;

  @override
  int get hashCode => Object.hash(
        size,
        widthClass,
        heightClass,
        orientation,
        pageMargin,
        gutter,
        typographyScale,
        maxContentWidth,
        gridColumns,
      );
}

/// [InheritedWidget] diffusant les [MotioLayoutMetrics] dans toute
/// l'arborescence applicative.
class ResponsiveScope extends InheritedWidget {
  const ResponsiveScope({
    super.key,
    required this.metrics,
    required super.child,
  });

  /// Construit un [ResponsiveScope] synchronisé avec le [MediaQuery] courant.
  static Widget fromContext({
    Key? key,
    required BuildContext context,
    required Widget child,
  }) {
    return ResponsiveScope(
      key: key,
      metrics: MotioLayoutMetrics.fromContext(context),
      child: child,
    );
  }

  final MotioLayoutMetrics metrics;

  /// Retourne les métriques du [ResponsiveScope] ancêtre, ou `null` s'il est absent.
  static MotioLayoutMetrics? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ResponsiveScope>()
        ?.metrics;
  }

  /// Retourne les métriques du [ResponsiveScope] ancêtre, avec repli sûr sur
  /// [MotioLayoutMetrics.fromContext] si le widget est monté isolément.
  static MotioLayoutMetrics of(BuildContext context) {
    return maybeOf(context) ?? MotioLayoutMetrics.fromContext(context);
  }

  @override
  bool updateShouldNotify(ResponsiveScope oldWidget) {
    return metrics != oldWidget.metrics;
  }
}

/// Extension ergonomique permettant d'accéder à `context.layout`.
extension ResponsiveContextX on BuildContext {
  MotioLayoutMetrics get layout => ResponsiveScope.of(this);
}
