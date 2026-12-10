/// Native and English labels for every shipped locale.
class LocaleLabel {
  const LocaleLabel({
    required this.code,
    required this.native,
    required this.english,
    this.rtl = false,
  });

  final String code;
  final String native;
  final String english;
  final bool rtl;
}

const List<LocaleLabel> supportedLocaleLabels = <LocaleLabel>[
  LocaleLabel(code: 'en', native: 'English', english: 'English'),
  LocaleLabel(code: 'ar', native: 'العربية', english: 'Arabic', rtl: true),
  LocaleLabel(code: 'bn', native: 'বাংলা', english: 'Bengali'),
  LocaleLabel(code: 'cs', native: 'Čeština', english: 'Czech'),
  LocaleLabel(code: 'de', native: 'Deutsch', english: 'German'),
  LocaleLabel(code: 'el', native: 'Ελληνικά', english: 'Greek'),
  LocaleLabel(code: 'es', native: 'Español', english: 'Spanish'),
  LocaleLabel(code: 'fa', native: 'فارسی', english: 'Persian', rtl: true),
  LocaleLabel(code: 'fr', native: 'Français', english: 'French'),
  LocaleLabel(code: 'hi', native: 'हिन्दी', english: 'Hindi'),
  LocaleLabel(code: 'hu', native: 'Magyar', english: 'Hungarian'),
  LocaleLabel(code: 'id', native: 'Bahasa Indonesia', english: 'Indonesian'),
  LocaleLabel(code: 'it', native: 'Italiano', english: 'Italian'),
  LocaleLabel(code: 'ja', native: '日本語', english: 'Japanese'),
  LocaleLabel(code: 'ko', native: '한국어', english: 'Korean'),
  LocaleLabel(code: 'ms', native: 'Bahasa Melayu', english: 'Malay'),
  LocaleLabel(code: 'nl', native: 'Nederlands', english: 'Dutch'),
  LocaleLabel(code: 'pl', native: 'Polski', english: 'Polish'),
  LocaleLabel(code: 'pt', native: 'Português', english: 'Portuguese'),
  LocaleLabel(code: 'ro', native: 'Română', english: 'Romanian'),
  LocaleLabel(code: 'ru', native: 'Русский', english: 'Russian'),
  LocaleLabel(code: 'th', native: 'ไทย', english: 'Thai'),
  LocaleLabel(code: 'tr', native: 'Türkçe', english: 'Turkish'),
  LocaleLabel(code: 'uk', native: 'Українська', english: 'Ukrainian'),
  LocaleLabel(code: 'vi', native: 'Tiếng Việt', english: 'Vietnamese'),
  LocaleLabel(code: 'zh', native: '简体中文', english: 'Chinese (Simplified)'),
  LocaleLabel(
    code: 'zh_Hant',
    native: '繁體中文',
    english: 'Chinese (Traditional)',
  ),
];

LocaleLabel? localeLabelFor(String code) {
  for (final LocaleLabel label in supportedLocaleLabels) {
    if (label.code == code) {
      return label;
    }
  }
  return null;
}
