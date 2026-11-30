import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Langue d'interface (FR par défaut), indépendante de la langue apprise.
class InterfaceLanguageNotifier extends Notifier<Locale> {
  static const _kInterfaceLanguage = 'interface_language';

  @override
  Locale build() {
    _load();
    return const Locale('fr');
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final code = p.getString(_kInterfaceLanguage);
    if (code == 'en') {
      state = const Locale('en');
    }
  }

  Future<void> setLanguage(String languageCode) async {
    state = Locale(languageCode);
    final p = await SharedPreferences.getInstance();
    await p.setString(_kInterfaceLanguage, languageCode);
  }

  void toggle() =>
      setLanguage(state.languageCode == 'fr' ? 'en' : 'fr');
}

final interfaceLanguageProvider =
    NotifierProvider<InterfaceLanguageNotifier, Locale>(
        InterfaceLanguageNotifier.new);
