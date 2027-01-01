import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global language state for Viril. The selected locale is persisted locally.
class VirilLocaleController extends ChangeNotifier {
  VirilLocaleController._();
  static final VirilLocaleController instance = VirilLocaleController._();

  static const preferenceKey = 'viril.profile.language.v1';
  static const supportedLocales = <Locale>[
    Locale('ru'), Locale('en'), Locale('tr'), Locale('tk'),
  ];

  Locale _locale = const Locale('ru');
  Locale get locale => _locale;

  String get languageName => switch (_locale.languageCode) {
    'en' => 'English',
    'tr' => 'Türkçe',
    'tk' => 'Türkmençe',
    _ => 'Русский',
  };

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(preferenceKey);
    // A manually selected language always wins. On a fresh install, use the
    // device language when supported and otherwise keep Russian as default.
    final initialLocale = saved == null
        ? _localeFromDevice(WidgetsBinding.instance.platformDispatcher.locale)
        : _localeFromSaved(saved);
    final changed = initialLocale != _locale;
    _locale = initialLocale;
    if (saved == null) {
      await prefs.setString(preferenceKey, languageName);
    }
    if (changed) notifyListeners();
  }

  Locale _localeFromDevice(Locale deviceLocale) {
    final code = deviceLocale.languageCode.toLowerCase();
    return switch (code) {
      'en' => const Locale('en'),
      'tr' => const Locale('tr'),
      'tk' => const Locale('tk'),
      'ru' => const Locale('ru'),
      _ => const Locale('ru'),
    };
  }

  Future<void> setLanguage(String languageName) async {
    final locale = switch (languageName) {
      'English' || 'Английский' => const Locale('en'),
      'Türkçe' || 'Турецкий' => const Locale('tr'),
      'Türkmençe' || 'Туркменский' => const Locale('tk'),
      _ => const Locale('ru'),
    };
    _locale = locale;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(preferenceKey, this.languageName);
  }

  Locale _localeFromSaved(String saved) => switch (saved) {
    'English' || 'Английский' => const Locale('en'),
    'Türkçe' || 'Турецкий' => const Locale('tr'),
    'Türkmençe' || 'Туркменский' => const Locale('tk'),
    _ => const Locale('ru'),
  };
}

class VirilLocalizations {
  const VirilLocalizations(this.locale);
  final Locale locale;

  static VirilLocalizations of(BuildContext context) =>
      Localizations.of<VirilLocalizations>(context, VirilLocalizations) ??
      const VirilLocalizations(Locale('ru'));

  static const LocalizationsDelegate<VirilLocalizations> delegate =
      _VirilLocalizationsDelegate();

  String text(String key) =>
      _strings[locale.languageCode]?[key] ?? _strings['ru']?[key] ?? key;

  static const Map<String, Map<String, String>> _strings = {
    'ru': {
      'home': 'Главная',
      'development': 'Развитие',
      'resources': 'Ресурсы',
      'progress': 'Прогресс',
      'profile': 'Профиль',
      'app_tagline': 'Система дисциплины и целей',
      'settings': 'Настройки', 'atmosphere': 'АТМОСФЕРА',
      'personalization': 'ПЕРСОНАЛИЗАЦИЯ', 'app_language': 'ЯЗЫК ПРИЛОЖЕНИЯ',
      'language': 'Язык', 'data_management': 'УПРАВЛЕНИЕ ДАННЫМИ',
      'reset_progress': 'Сброс прогресса', 'delete_account': 'Удаление аккаунта',
      'background_music': 'Фоновая музыка', 'ambient_atmosphere': 'Тихая ambient-атмосфера',
      'volume_saved': 'Громкость сохраняется автоматически. Музыка приостанавливается, когда приложение свёрнуто.',
      'language_saved': 'Язык приложения изменён.',
      'loading': 'Загрузка…', 'cancel': 'Отмена', 'confirm': 'Подтвердить',
      'reset_progress_question': 'Сбросить прогресс?',
      'progress_reset': 'Локальный прогресс сброшен.',
      'delete_profile_question': 'Удалить локальный профиль?',
      'local_profile_deleted': 'Локальные данные профиля удалены.',
      'reset_progress_description': 'Удалить XP, задачи, активность и записи',
      'delete_profile_description': 'Удалить локальный профиль и прогресс',
      'reset_progress_details': 'Будут удалены накопленный XP, задачи, отметки активности, записи дневника и благодарности. Никнейм и настройки профиля останутся.',
      'delete_profile_details': 'Google-аккаунт в приложении пока не подключён. Это действие удалит локальный никнейм, описание, настройки профиля и весь прогресс с этого устройства. Восстановить данные будет нельзя.',
    },
    'en': {
      'home': 'Home',
      'development': 'Development',
      'resources': 'Resources',
      'progress': 'Progress',
      'profile': 'Profile',
      'app_tagline': 'A system for discipline and goals',
      'settings': 'Settings', 'atmosphere': 'ATMOSPHERE',
      'personalization': 'PERSONALIZATION', 'app_language': 'APP LANGUAGE',
      'language': 'Language', 'data_management': 'DATA MANAGEMENT',
      'reset_progress': 'Reset progress', 'delete_account': 'Delete account',
      'background_music': 'Background music', 'ambient_atmosphere': 'Quiet ambient atmosphere',
      'volume_saved': 'Volume is saved automatically. Music pauses when the app is minimized.',
      'language_saved': 'App language changed.',
      'loading': 'Loading…', 'cancel': 'Cancel', 'confirm': 'Confirm',
      'reset_progress_question': 'Reset progress?',
      'progress_reset': 'Local progress has been reset.',
      'delete_profile_question': 'Delete local profile?',
      'local_profile_deleted': 'Local profile data has been deleted.',
      'reset_progress_description': 'Delete XP, tasks, activity and entries',
      'delete_profile_description': 'Delete local profile and progress',
      'reset_progress_details': 'Your accumulated XP, tasks, activity marks, diary entries and gratitude entries will be deleted. Your nickname and profile settings will remain.',
      'delete_profile_details': 'A Google account is not connected in the app yet. This will delete the local nickname, description, profile settings and all progress from this device. This cannot be undone.',
    },
    'tr': {
      'home': 'Ana Sayfa',
      'development': 'Gelişim',
      'resources': 'Kaynaklar',
      'progress': 'İlerleme',
      'profile': 'Profil',
      'app_tagline': 'Disiplin ve hedef sistemi',
      'settings': 'Ayarlar', 'atmosphere': 'ATMOSFER',
      'personalization': 'KİŞİSELLEŞTİRME', 'app_language': 'UYGULAMA DİLİ',
      'language': 'Dil', 'data_management': 'VERİ YÖNETİMİ',
      'reset_progress': 'İlerlemeyi sıfırla', 'delete_account': 'Hesabı sil',
      'background_music': 'Arka plan müziği', 'ambient_atmosphere': 'Hafif ambient atmosfer',
      'volume_saved': 'Ses düzeyi otomatik kaydedilir. Uygulama küçültüldüğünde müzik duraklatılır.',
      'language_saved': 'Uygulama dili değiştirildi.',
      'loading': 'Yükleniyor…', 'cancel': 'İptal', 'confirm': 'Onayla',
      'reset_progress_question': 'İlerleme sıfırlansın mı?',
      'progress_reset': 'Yerel ilerleme sıfırlandı.',
      'delete_profile_question': 'Yerel profil silinsin mi?',
      'local_profile_deleted': 'Yerel profil verileri silindi.',
      'reset_progress_description': 'XP, görevler, etkinlik ve kayıtları sil',
      'delete_profile_description': 'Yerel profili ve ilerlemeyi sil',
      'reset_progress_details': 'Biriken XP, görevler, etkinlik işaretleri, günlük ve şükran kayıtları silinecek. Takma adınız ve profil ayarlarınız korunacak.',
      'delete_profile_details': 'Uygulamaya henüz Google hesabı bağlanmadı. Bu işlem yerel takma adı, açıklamayı, profil ayarlarını ve bu cihazdaki tüm ilerlemeyi siler. Veriler geri yüklenemez.',
    },
    'tk': {
      'home': 'Baş sahypa',
      'development': 'Ösüş',
      'resources': 'Çeşmeler',
      'progress': 'Ösüş görkezijileri',
      'profile': 'Profil',
      'app_tagline': 'Düzgün-nyzam we maksatlar ulgamy',
      'settings': 'Sazlamalar', 'atmosphere': 'ATMOSFERA',
      'personalization': 'ŞAHsyLAŞDYRMA', 'app_language': 'GOŞUNDYNYŇ DILI',
      'language': 'Dil', 'data_management': 'MAGLUMATLARY DOLANDYRMAK',
      'reset_progress': 'Ösüşi täzeden başlatmak', 'delete_account': 'Hasaby pozmak',
      'background_music': 'Fon sazy', 'ambient_atmosphere': 'Ýuwaş ambient atmosferasy',
      'volume_saved': 'Ses derejesi awtomatik saklanýar. Programma kiçeldilende saz wagtlaýyn saklanýar.',
      'language_saved': 'Goşundynyň dili üýtgedildi.',
      'loading': 'Ýüklenýär…', 'cancel': 'Ýatyr', 'confirm': 'Tassykla',
      'reset_progress_question': 'Ösüş täzeden başlatrylsynmy?',
      'progress_reset': 'Ýerli ösüş täzeden başladyldy.',
      'delete_profile_question': 'Ýerli profil pozulsynmy?',
      'local_profile_deleted': 'Ýerli profil maglumatlary pozuldy.',
      'reset_progress_description': 'XP, maksatlary, işjeňligi we ýazgylary pozmak',
      'delete_profile_description': 'Ýerli profili we ösüşi pozmak',
      'reset_progress_details': 'Ýygnalan XP, maksatlar, işjeňlik bellikleri, gündelik we minnetdarlyk ýazgylary pozular. Ulanyjy adyňyz we profil sazlamalaryňyz galar.',
      'delete_profile_details': 'Programma Google hasaby entek birikdirilmedi. Bu amal ýerli ulanyjy adyny, düşündirişi, profil sazlamalaryny we şu enjamdaky ähli ösüşi pozar. Maglumatlary dikeldip bolmaz.',
    },
  };
}

class _VirilLocalizationsDelegate
    extends LocalizationsDelegate<VirilLocalizations> {
  const _VirilLocalizationsDelegate();
  @override
  bool isSupported(Locale locale) =>
      VirilLocaleController.supportedLocales.any(
        (item) => item.languageCode == locale.languageCode,
      );
  @override
  Future<VirilLocalizations> load(Locale locale) async =>
      VirilLocalizations(locale);
  @override
  bool shouldReload(_VirilLocalizationsDelegate old) => false;
}

extension VirilLocalizationBuildContext on BuildContext {
  String tr(String key) => VirilLocalizations.of(this).text(key);
}
