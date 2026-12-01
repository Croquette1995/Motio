import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'breakpoints.dart';

/// Rôles typographiques sémantiques alignés sur Material Design 3.
enum AdaptiveTextRole {
  metric,
  headline,
  title,
  body,
  label,
}

class _RoleSpec {
  const _RoleSpec({
    required this.fallbackFontSize,
    required this.minFontSize,
    required this.maxFontSize,
    required this.referenceWidth,
    required this.defaultWeight,
    required this.defaultHeight,
    this.defaultLetterSpacing,
  });

  final double fallbackFontSize;
  final double minFontSize;
  final double maxFontSize;
  final double referenceWidth;
  final FontWeight defaultWeight;
  final double defaultHeight;
  final double? defaultLetterSpacing;
}

const _roleSpecs = <AdaptiveTextRole, _RoleSpec>{
  AdaptiveTextRole.metric: _RoleSpec(
    fallbackFontSize: 28.0,
    minFontSize: 16.0,
    maxFontSize: 36.0,
    referenceWidth: 160.0,
    defaultWeight: FontWeight.w800,
    defaultHeight: 1.1,
    defaultLetterSpacing: -0.5,
  ),
  AdaptiveTextRole.headline: _RoleSpec(
    fallbackFontSize: 24.0,
    minFontSize: 18.0,
    maxFontSize: 32.0,
    referenceWidth: 360.0,
    defaultWeight: FontWeight.w700,
    defaultHeight: 1.2,
    defaultLetterSpacing: -0.3,
  ),
  AdaptiveTextRole.title: _RoleSpec(
    fallbackFontSize: 18.0,
    minFontSize: 13.0,
    maxFontSize: 22.0,
    referenceWidth: 280.0,
    defaultWeight: FontWeight.w700,
    defaultHeight: 1.25,
    defaultLetterSpacing: -0.15,
  ),
  AdaptiveTextRole.body: _RoleSpec(
    fallbackFontSize: 14.0,
    minFontSize: 12.0,
    maxFontSize: 18.0,
    referenceWidth: 360.0,
    defaultWeight: FontWeight.w400,
    defaultHeight: 1.45,
  ),
  AdaptiveTextRole.label: _RoleSpec(
    fallbackFontSize: 12.0,
    minFontSize: 10.0,
    maxFontSize: 15.0,
    referenceWidth: 120.0,
    defaultWeight: FontWeight.w700,
    defaultHeight: 1.2,
    defaultLetterSpacing: 0.4,
  ),
};

/// Texte adaptatif piloté par [LayoutBuilder].
///
/// Calcule dynamiquement sa taille de police à partir des dimensions réelles
/// du conteneur parent (`maxWidth` / `maxHeight`) et du rôle [TextTheme] M3,
/// bornée dans `[minFontSize, maxFontSize]`, tout en respectant strictement
/// `MediaQuery.textScalerOf(context)`.
class AdaptiveText extends StatelessWidget {
  const AdaptiveText(
    this.data, {
    super.key,
    this.role = AdaptiveTextRole.body,
    this.style,
    this.minFontSize,
    this.maxFontSize,
    this.maxLines,
    this.textAlign,
    this.overflow,
    this.softWrap = true,
    this.semanticsLabel,
  });

  /// Variante pour compteurs, KPIs et chiffres clés dans des tuiles étroites ou larges.
  const AdaptiveText.metric(
    this.data, {
    super.key,
    this.style,
    this.minFontSize,
    this.maxFontSize,
    this.maxLines = 1,
    this.textAlign,
    this.overflow = TextOverflow.ellipsis,
    this.softWrap = false,
    this.semanticsLabel,
  }) : role = AdaptiveTextRole.metric;

  /// Variante pour titres principaux d'écran ou de section.
  const AdaptiveText.headline(
    this.data, {
    super.key,
    this.style,
    this.minFontSize,
    this.maxFontSize,
    this.maxLines,
    this.textAlign,
    this.overflow,
    this.softWrap = true,
    this.semanticsLabel,
  }) : role = AdaptiveTextRole.headline;

  /// Variante pour titres de cartes, modales et sous-sections.
  const AdaptiveText.title(
    this.data, {
    super.key,
    this.style,
    this.minFontSize,
    this.maxFontSize,
    this.maxLines,
    this.textAlign,
    this.overflow,
    this.softWrap = true,
    this.semanticsLabel,
  }) : role = AdaptiveTextRole.title;

  /// Variante pour corps de texte et descriptions.
  const AdaptiveText.body(
    this.data, {
    super.key,
    this.style,
    this.minFontSize,
    this.maxFontSize,
    this.maxLines,
    this.textAlign,
    this.overflow,
    this.softWrap = true,
    this.semanticsLabel,
  }) : role = AdaptiveTextRole.body;

  /// Variante pour badges, étiquettes et actions compactes.
  const AdaptiveText.label(
    this.data, {
    super.key,
    this.style,
    this.minFontSize,
    this.maxFontSize,
    this.maxLines = 1,
    this.textAlign,
    this.overflow = TextOverflow.ellipsis,
    this.softWrap = false,
    this.semanticsLabel,
  }) : role = AdaptiveTextRole.label;

  final String data;
  final AdaptiveTextRole role;
  final TextStyle? style;
  final double? minFontSize;
  final double? maxFontSize;
  final int? maxLines;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final bool softWrap;
  final String? semanticsLabel;

  TextStyle _resolveBaseStyle(BuildContext context, _RoleSpec spec) {
    final textTheme = Theme.of(context).textTheme;
    final TextStyle? themeRoleStyle = switch (role) {
      AdaptiveTextRole.metric => textTheme.headlineMedium,
      AdaptiveTextRole.headline => textTheme.headlineSmall,
      AdaptiveTextRole.title => textTheme.titleMedium,
      AdaptiveTextRole.body => textTheme.bodyMedium,
      AdaptiveTextRole.label => textTheme.labelMedium,
    };

    final defaults = (themeRoleStyle ?? const TextStyle()).copyWith(
      fontSize: themeRoleStyle?.fontSize ?? spec.fallbackFontSize,
      fontWeight: themeRoleStyle?.fontWeight ?? spec.defaultWeight,
      height: themeRoleStyle?.height ?? spec.defaultHeight,
      letterSpacing: themeRoleStyle?.letterSpacing ?? spec.defaultLetterSpacing,
    );

    return defaults.merge(style);
  }

  bool _fitsInContainer({
    required TextStyle resolvedStyle,
    required double fontSize,
    required double maxWidth,
    required double? maxHeight,
    required TextScaler textScaler,
    required TextDirection textDirection,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: data,
        style: resolvedStyle.copyWith(fontSize: fontSize),
      ),
      maxLines: maxLines,
      textAlign: textAlign ?? TextAlign.start,
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout(maxWidth: maxWidth);

    if (maxLines != null && painter.didExceedMaxLines) {
      return false;
    }
    if (maxHeight != null && painter.height > maxHeight) {
      return false;
    }
    return true;
  }

  double _resolveFontSize({
    required BuildContext context,
    required BoxConstraints constraints,
    required TextStyle baseStyle,
    required _RoleSpec spec,
    required TextScaler textScaler,
  }) {
    final rawMin = minFontSize ?? spec.minFontSize;
    final rawMax = maxFontSize ?? spec.maxFontSize;
    final lowerBound = math.min(rawMin, rawMax);
    final upperBound = math.max(rawMin, rawMax);

    final baseFontSize = (baseStyle.fontSize ?? spec.fallbackFontSize).clamp(
      lowerBound,
      upperBound,
    );

    double candidate;
    if (constraints.hasBoundedWidth) {
      final widthRatio = (constraints.maxWidth / spec.referenceWidth).clamp(
        0.70,
        1.35,
      );
      final widthScale = 1.0 + (widthRatio - 1.0) * 0.45;
      candidate = (baseFontSize * widthScale).clamp(lowerBound, upperBound);
    } else {
      final layoutScale = context.layout.typographyScale;
      candidate = (baseFontSize * layoutScale).clamp(lowerBound, upperBound);
    }

    final boundedHeight = constraints.hasBoundedHeight
        ? constraints.maxHeight
        : null;

    if (boundedHeight != null && boundedHeight < upperBound * 2.5) {
      final expectedLines = maxLines ?? 1;
      final lineHeight = baseStyle.height ?? spec.defaultHeight;
      final maxUnscaledFromHeight =
          boundedHeight / (expectedLines * lineHeight);
      if (maxUnscaledFromHeight < candidate) {
        candidate = maxUnscaledFromHeight.clamp(lowerBound, upperBound);
      }
    }

    final needsFitCheck =
        constraints.hasBoundedWidth &&
        (maxLines != null || boundedHeight != null) &&
        candidate > lowerBound;

    if (needsFitCheck) {
      final textDirection = Directionality.of(context);
      if (!_fitsInContainer(
        resolvedStyle: baseStyle,
        fontSize: candidate,
        maxWidth: constraints.maxWidth,
        maxHeight: boundedHeight,
        textScaler: textScaler,
        textDirection: textDirection,
      )) {
        var low = lowerBound;
        var high = candidate;
        for (var i = 0; i < 8; i++) {
          final mid = (low + high) / 2.0;
          if (_fitsInContainer(
            resolvedStyle: baseStyle,
            fontSize: mid,
            maxWidth: constraints.maxWidth,
            maxHeight: boundedHeight,
            textScaler: textScaler,
            textDirection: textDirection,
          )) {
            low = mid;
          } else {
            high = mid;
          }
        }
        candidate = (low * 2.0).floorToDouble() / 2.0;
        candidate = candidate.clamp(lowerBound, upperBound);
      }
    }

    return candidate;
  }

  @override
  Widget build(BuildContext context) {
    final spec = _roleSpecs[role]!;
    final baseStyle = _resolveBaseStyle(context, spec);
    final textScaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final fontSize = _resolveFontSize(
          context: context,
          constraints: constraints,
          baseStyle: baseStyle,
          spec: spec,
          textScaler: textScaler,
        );

        return Text(
          data,
          style: baseStyle.copyWith(fontSize: fontSize),
          maxLines: maxLines,
          textAlign: textAlign,
          overflow:
              overflow ?? (maxLines != null ? TextOverflow.ellipsis : null),
          softWrap: softWrap,
          textScaler: textScaler,
          semanticsLabel: semanticsLabel,
        );
      },
    );
  }
}

/// Contraint la largeur d'un bloc éditorial pour garantir une mesure de lecture
/// confortable Material Design 3 (40 à 60 caractères par ligne sur grands écrans).
class ReadableMeasureBox extends StatelessWidget {
  const ReadableMeasureBox({
    super.key,
    required this.child,
    this.maxWidth,
    this.targetCharacters = 55,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;

  /// Largeur maximale explicite ; si nulle, calculée depuis la taille de corps
  /// du thème et [targetCharacters] (bornée entre `440dp` et `660dp`).
  final double? maxWidth;

  /// Nombre cible de caractères par ligne (40–60 recommandé en M3).
  final int targetCharacters;

  /// Alignement du bloc contraint sur écrans plus larges.
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final effectiveWidth = maxWidth ?? _computeMeasureWidth(context);

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: effectiveWidth),
        child: child,
      ),
    );
  }

  double _computeMeasureWidth(BuildContext context) {
    final bodySize = Theme.of(context).textTheme.bodyLarge?.fontSize ?? 16.0;
    final textScale = MediaQuery.textScalerOf(context)
        .scale(bodySize)
        .clamp(bodySize, bodySize * 1.4);
    final clampedChars = targetCharacters.clamp(40, 60);
    // Largeur moyenne d'un caractère Jost ≈ 0.56 * fontSize.
    return (clampedChars * textScale * 0.56).clamp(440.0, 660.0);
  }
}
