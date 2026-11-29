import 'package:flutter/widgets.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('de'),
    Locale('hi'),
  ];

  static const Map<String, String> languageNames = {
    'en': 'English',
    'es': 'Español',
    'fr': 'Français',
    'de': 'Deutsch',
    'hi': 'हिन्दी',
  };

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  String get _code =>
      supportedLocales.any((l) => l.languageCode == locale.languageCode)
          ? locale.languageCode
          : 'en';

  String _t(String key) => _localized[_code]?[key] ?? _localized['en']![key]!;

  String get appName => 'SafeShield';
  String get tagline => _t('tagline');
  String get navHome => _t('nav_home');
  String get navFilters => _t('nav_filters');
  String get navActivity => _t('nav_activity');
  String get navFocus => _t('nav_focus');
  String get navSettings => _t('nav_settings');
  String get statusProtected => _t('status_protected');
  String get statusDisconnected => _t('status_disconnected');
  String get statusConnecting => _t('status_connecting');
  String get statusReconnecting => _t('status_reconnecting');
  String get statusDisconnecting => _t('status_disconnecting');
  String get statusPermissionRequired => _t('status_permission');
  String get statusError => _t('status_error');
  String get tapToProtect => _t('tap_to_protect');
  String get tapToDisconnect => _t('tap_to_disconnect');

  static const Map<String, Map<String, String>> _localized = {
    'en': {
      'tagline': 'A safer internet starts here.',
      'nav_home': 'Home',
      'nav_filters': 'Filters',
      'nav_activity': 'Activity',
      'nav_focus': 'Focus',
      'nav_settings': 'Settings',
      'status_protected': 'Protected',
      'status_disconnected': 'Protection Off',
      'status_connecting': 'Connecting...',
      'status_reconnecting': 'Reconnecting...',
      'status_disconnecting': 'Disconnecting...',
      'status_permission': 'Permission Required',
      'status_error': 'Protection Error',
      'tap_to_protect': 'Tap to enable protection',
      'tap_to_disconnect': 'Tap to pause protection',
    },
    'es': {
      'tagline': 'Un internet más seguro comienza aquí.',
      'nav_home': 'Inicio',
      'nav_filters': 'Filtros',
      'nav_activity': 'Actividad',
      'nav_focus': 'Enfoque',
      'nav_settings': 'Ajustes',
      'status_protected': 'Protegido',
      'status_disconnected': 'Protección desactivada',
      'status_connecting': 'Conectando...',
      'status_reconnecting': 'Reconectando...',
      'status_disconnecting': 'Desconectando...',
      'status_permission': 'Permiso requerido',
      'status_error': 'Error de protección',
      'tap_to_protect': 'Toca para activar la protección',
      'tap_to_disconnect': 'Toca para pausar la protección',
    },
    'fr': {
      'tagline': 'Un internet plus sûr commence ici.',
      'nav_home': 'Accueil',
      'nav_filters': 'Filtres',
      'nav_activity': 'Activité',
      'nav_focus': 'Focus',
      'nav_settings': 'Paramètres',
      'status_protected': 'Protégé',
      'status_disconnected': 'Protection désactivée',
      'status_connecting': 'Connexion...',
      'status_reconnecting': 'Reconnexion...',
      'status_disconnecting': 'Déconnexion...',
      'status_permission': 'Autorisation requise',
      'status_error': 'Erreur de protection',
      'tap_to_protect': 'Appuyez pour activer la protection',
      'tap_to_disconnect': 'Appuyez pour mettre en pause',
    },
    'de': {
      'tagline': 'Ein sichereres Internet beginnt hier.',
      'nav_home': 'Start',
      'nav_filters': 'Filter',
      'nav_activity': 'Aktivität',
      'nav_focus': 'Fokus',
      'nav_settings': 'Einstellungen',
      'status_protected': 'Geschützt',
      'status_disconnected': 'Schutz aus',
      'status_connecting': 'Verbinden...',
      'status_reconnecting': 'Erneut verbinden...',
      'status_disconnecting': 'Trennen...',
      'status_permission': 'Berechtigung erforderlich',
      'status_error': 'Schutzfehler',
      'tap_to_protect': 'Tippen zum Aktivieren',
      'tap_to_disconnect': 'Tippen zum Pausieren',
    },
    'hi': {
      'tagline': 'एक सुरक्षित इंटरनेट यहीं से शुरू होता है।',
      'nav_home': 'होम',
      'nav_filters': 'फ़िल्टर',
      'nav_activity': 'गतिविधि',
      'nav_focus': 'फ़ोकस',
      'nav_settings': 'सेटिंग्स',
      'status_protected': 'सुरक्षित',
      'status_disconnected': 'सुरक्षा बंद',
      'status_connecting': 'कनेक्ट हो रहा है...',
      'status_reconnecting': 'पुनः कनेक्ट हो रहा है...',
      'status_disconnecting': 'डिस्कनेक्ट हो रहा है...',
      'status_permission': 'अनुमति आवश्यक',
      'status_error': 'सुरक्षा त्रुटि',
      'tap_to_protect': 'सुरक्षा चालू करने के लिए टैप करें',
      'tap_to_disconnect': 'सुरक्षा रोकने के लिए टैप करें',
    },
  };
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.supportedLocales.any((l) => l.languageCode == locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async => AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
