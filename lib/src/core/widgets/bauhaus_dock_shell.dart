import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../responsive/responsive.dart';
import '../theme/bauhaus_theme.dart';

class _ShellTabSpec {
  const _ShellTabSpec({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.accent,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Color accent;
}

/// Shell principal adaptatif conforme à Material Design 3 et Bauhaus Pastel :
/// - `compact` (`< 600dp`) à hauteur normale (`>= 480dp`) : Bottom Bauhaus Dock.
/// - `medium` (`600–839dp`), `expanded` (`840–1199dp`) ou `heightClass == compact`
///   (`< 480dp`) : Bauhaus Navigation Rail compact à gauche.
/// - `large` (`>= 1200dp`) hors hauteur compacte : Bauhaus Expanded Navigation Rail
///   (sidebar) avec identité Motio, libellés complets et actions utilitaires.
class MainShellScreen extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShellScreen({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    final tabs = [
      _ShellTabSpec(
        label: l10n.dockTabHome,
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        accent: b.pastelRed,
      ),
      _ShellTabSpec(
        label: l10n.dockTabVocabulary,
        icon: Icons.list_alt_outlined,
        activeIcon: Icons.list_alt_rounded,
        accent: b.pastelBlue,
      ),
      _ShellTabSpec(
        label: l10n.dockTabReferentiel,
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book_rounded,
        accent: b.pastelYellow,
      ),
      _ShellTabSpec(
        label: l10n.dockTabDomains,
        icon: Icons.auto_stories_outlined,
        activeIcon: Icons.auto_stories_rounded,
        accent: b.pastelMint,
      ),
    ];

    void onSelectTab(int index) {
      navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      );
    }

    final useBottomDock = layout.isCompactWidth && !layout.isCompactHeight;
    if (useBottomDock) {
      return Scaffold(
        body: navigationShell,
        bottomNavigationBar: _BauhausBottomDock(
          key: const ValueKey('shell-bottom-dock'),
          tabs: tabs,
          currentIndex: navigationShell.currentIndex,
          onSelectTab: onSelectTab,
        ),
      );
    }

    final useExpandedRail = layout.isLargeOrLarger && !layout.isCompactHeight;

    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (useExpandedRail)
            _BauhausExpandedRail(
              key: const ValueKey('shell-expanded-rail'),
              tabs: tabs,
              currentIndex: navigationShell.currentIndex,
              onSelectTab: onSelectTab,
              width: layout.widthClass.isExtraLarge ? 248.0 : 232.0,
            )
          else
            _BauhausCompactRail(
              key: const ValueKey('shell-compact-rail'),
              tabs: tabs,
              currentIndex: navigationShell.currentIndex,
              onSelectTab: onSelectTab,
              isCompactHeight: layout.isCompactHeight,
            ),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}

class _BauhausBottomDock extends StatelessWidget {
  const _BauhausBottomDock({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onSelectTab,
  });

  final List<_ShellTabSpec> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;

    return Container(
      decoration: BoxDecoration(
        color: b.cardSurface,
        border: Border(
          top: BorderSide(color: b.slate, width: 1.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: List.generate(tabs.length, (index) {
              final tab = tabs[index];
              final isSelected = currentIndex == index;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label: tab.label,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () => onSelectTab(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(
                          vertical: 7,
                          horizontal: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected ? tab.accent : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? b.slate : Colors.transparent,
                            width: 1.5,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: b.slate,
                                    offset: const Offset(2, 2),
                                    blurRadius: 0,
                                  ),
                                ]
                              : const [],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected ? tab.activeIcon : tab.icon,
                              size: 20,
                              color: b.slate,
                            ),
                            const SizedBox(height: 3),
                            AdaptiveText.label(
                              tab.label.toUpperCase(),
                              maxLines: 1,
                              minFontSize: 8.0,
                              maxFontSize: 10.5,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                letterSpacing: 0.4,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isSelected
                                    ? b.slate
                                    : b.slate.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _BauhausCompactRail extends StatelessWidget {
  const _BauhausCompactRail({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onSelectTab,
    required this.isCompactHeight,
  });

  final List<_ShellTabSpec> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final bool isCompactHeight;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);
    final railWidth = isCompactHeight ? 72.0 : 92.0;

    return Container(
      width: railWidth,
      decoration: BoxDecoration(
        color: b.cardSurface,
        border: Border(
          right: BorderSide(color: b.slate, width: 1.5),
        ),
      ),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 8,
            vertical: isCompactHeight ? 8 : 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!isCompactHeight) ...[
                Center(
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: b.pastelRed,
                      shape: BoxShape.circle,
                      border: Border.all(color: b.slate, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: b.slate,
                          offset: const Offset(2, 2),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < tabs.length; i++) ...[
                        if (i > 0) SizedBox(height: isCompactHeight ? 6 : 8),
                        _CompactRailItem(
                          tab: tabs[i],
                          isSelected: currentIndex == i,
                          showLabel: !isCompactHeight,
                          onTap: () => onSelectTab(i),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Divider(
                height: isCompactHeight ? 14 : 20,
                thickness: 1.5,
                color: b.lineGrey,
              ),
              _CompactUtilityButton(
                key: const ValueKey('shell-utility-enrich'),
                icon: Icons.bolt,
                label: l10n.dockUtilityEnrich,
                tooltip: l10n.commonEnrichTooltip,
                accent: b.pastelYellow,
                showLabel: !isCompactHeight,
                onTap: () => context.push('/enrichment'),
              ),
              SizedBox(height: isCompactHeight ? 6 : 8),
              _CompactUtilityButton(
                key: const ValueKey('shell-utility-settings'),
                icon: Icons.settings,
                label: l10n.dockUtilitySettings,
                tooltip: l10n.commonSettingsTooltip,
                accent: b.chalk,
                showLabel: !isCompactHeight,
                onTap: () => context.push('/settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactRailItem extends StatelessWidget {
  const _CompactRailItem({
    required this.tab,
    required this.isSelected,
    required this.showLabel,
    required this.onTap,
  });

  final _ShellTabSpec tab;
  final bool isSelected;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;

    return Tooltip(
      message: tab.label,
      child: Semantics(
        button: true,
        selected: isSelected,
        label: tab.label,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: EdgeInsets.symmetric(
              vertical: showLabel ? 8 : 10,
              horizontal: 4,
            ),
            decoration: BoxDecoration(
              color: isSelected ? tab.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? b.slate : Colors.transparent,
                width: 1.5,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: b.slate,
                        offset: const Offset(2, 2),
                        blurRadius: 0,
                      ),
                    ]
                  : const [],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isSelected ? tab.activeIcon : tab.icon,
                  size: 20,
                  color: b.slate,
                ),
                if (showLabel) ...[
                  const SizedBox(height: 4),
                  AdaptiveText.label(
                    tab.label.toUpperCase(),
                    maxLines: 1,
                    minFontSize: 8.0,
                    maxFontSize: 10.0,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      letterSpacing: 0.3,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: isSelected
                          ? b.slate
                          : b.slate.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactUtilityButton extends StatelessWidget {
  const _CompactUtilityButton({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.accent,
    required this.showLabel,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final Color accent;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              vertical: showLabel ? 7 : 8,
              horizontal: 4,
            ),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: b.lineGrey, width: 1.2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: b.slate),
                if (showLabel) ...[
                  const SizedBox(height: 2),
                  AdaptiveText.label(
                    label,
                    maxLines: 1,
                    minFontSize: 8.0,
                    maxFontSize: 10.0,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: b.slate.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BauhausExpandedRail extends StatelessWidget {
  const _BauhausExpandedRail({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onSelectTab,
    required this.width,
  });

  final List<_ShellTabSpec> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final double width;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: b.cardSurface,
        border: Border(
          right: BorderSide(color: b.slate, width: 1.5),
        ),
      ),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: b.pastelRed,
                      shape: BoxShape.circle,
                      border: Border.all(color: b.slate, width: 1.2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AdaptiveText.title(
                      l10n.appTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: b.slate,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const BauhausRule(),
              const SizedBox(height: 18),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < tabs.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        _ExpandedRailItem(
                          tab: tabs[i],
                          isSelected: currentIndex == i,
                          onTap: () => onSelectTab(i),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Divider(height: 24, thickness: 1.5, color: b.lineGrey),
              _ExpandedUtilityTile(
                key: const ValueKey('shell-utility-enrich'),
                icon: Icons.bolt,
                label: l10n.dockUtilityEnrich,
                tooltip: l10n.commonEnrichTooltip,
                accent: b.pastelYellow,
                onTap: () => context.push('/enrichment'),
              ),
              const SizedBox(height: 8),
              _ExpandedUtilityTile(
                key: const ValueKey('shell-utility-settings'),
                icon: Icons.settings,
                label: l10n.dockUtilitySettings,
                tooltip: l10n.commonSettingsTooltip,
                accent: b.chalk,
                onTap: () => context.push('/settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandedRailItem extends StatelessWidget {
  const _ExpandedRailItem({
    required this.tab,
    required this.isSelected,
    required this.onTap,
  });

  final _ShellTabSpec tab;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;

    return Semantics(
      button: true,
      selected: isSelected,
      label: tab.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: isSelected ? tab.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? b.slate : Colors.transparent,
              width: 1.5,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: b.slate,
                      offset: const Offset(2, 2),
                      blurRadius: 0,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? tab.activeIcon : tab.icon,
                size: 20,
                color: b.slate,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AdaptiveText.label(
                  tab.label,
                  maxLines: 1,
                  minFontSize: 11.0,
                  maxFontSize: 14.0,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    letterSpacing: 0.2,
                    color: isSelected
                        ? b.slate
                        : b.slate.withValues(alpha: 0.78),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandedUtilityTile extends StatelessWidget {
  const _ExpandedUtilityTile({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: b.lineGrey, width: 1.2),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: b.slate),
                const SizedBox(width: 10),
                Expanded(
                  child: AdaptiveText.label(
                    label,
                    maxLines: 1,
                    minFontSize: 11.0,
                    maxFontSize: 13.5,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                      color: b.slate,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
