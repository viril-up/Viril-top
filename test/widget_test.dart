import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viril/core/localization/viril_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Navigation is translated in all supported languages', () {
    const expected = {
      'ru': ['Главная', 'Развитие', 'Ресурсы', 'Прогресс', 'Профиль'],
      'en': ['Home', 'Development', 'Resources', 'Progress', 'Profile'],
      'tr': ['Ana Sayfa', 'Gelişim', 'Kaynaklar', 'İlerleme', 'Profil'],
      'tk': ['Baş sahypa', 'Ösüş', 'Çeşmeler', 'Ösüş görkezijileri', 'Profil'],
    };
    for (final entry in expected.entries) {
      final strings = VirilLocalizations(Locale(entry.key));
      expect(['home', 'development', 'resources', 'progress', 'profile'].map(strings.text), entry.value);
    }
  });
  test('Manual language choice is persisted', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = VirilLocaleController.instance;
    await controller.setLanguage('Türkmençe');
    await controller.load();
    expect(controller.locale.languageCode, 'tk');
  });
}
