import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'features/settings/application/interface_language_controller.dart';
import '../l10n/generated/app_localizations.dart';
import 'core/responsive/responsive.dart';
import 'core/theme/app_theme.dart';
import 'routing/app_router.dart';

class LexiFlowApp extends ConsumerWidget {
  const LexiFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final interfaceLocale = ref.watch(interfaceLanguageProvider);

    return MaterialApp.router(
      title: 'Motio',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      locale: interfaceLocale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) {
        return ResponsiveScope.fromContext(
          context: context,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
