import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const List<Locale> kSupportedLocales = [
  Locale('ca'),
  Locale('es'),
];

class LocaleNotifier extends Notifier<Locale> {
  static const _prefsKey = 'cordada_locale_code';

  @override
  Locale build() {
    _loadSavedLocale();
    return const Locale('ca');
  }

  Future<void> _loadSavedLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKey);
    if (saved == 'ca' || saved == 'es') {
      state = Locale(saved!);
      return;
    }
    final systemLang = PlatformDispatcher.instance.locale.languageCode;
    if (systemLang == 'es') {
      state = const Locale('es');
    } else {
      state = const Locale('ca');
    }
  }

  Future<void> setLanguageCode(String code) async {
    final normalized = code == 'es' ? 'es' : 'ca';
    if (state.languageCode != normalized) {
      state = Locale(normalized);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, normalized);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);
