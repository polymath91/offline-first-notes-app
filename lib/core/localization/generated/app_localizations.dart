import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_bn.dart';
import 'app_localizations_cs.dart';
import 'app_localizations_de.dart';
import 'app_localizations_el.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fa.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_hu.dart';
import 'app_localizations_id.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_ms.dart';
import 'app_localizations_nl.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ro.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_th.dart';
import 'app_localizations_tr.dart';
import 'app_localizations_uk.dart';
import 'app_localizations_vi.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('bn'),
    Locale('cs'),
    Locale('de'),
    Locale('el'),
    Locale('en'),
    Locale('es'),
    Locale('fa'),
    Locale('fr'),
    Locale('hi'),
    Locale('hu'),
    Locale('id'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('ms'),
    Locale('nl'),
    Locale('pl'),
    Locale('pt'),
    Locale('ro'),
    Locale('ru'),
    Locale('th'),
    Locale('tr'),
    Locale('uk'),
    Locale('vi'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'MyNotes'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'A quiet place for what matters'**
  String get appTagline;

  /// No description provided for @welcomeSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get welcomeSkip;

  /// No description provided for @welcomeNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get welcomeNext;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get welcomeBack;

  /// No description provided for @welcomeStart.
  ///
  /// In en, this message translates to:
  /// **'Start writing'**
  String get welcomeStart;

  /// No description provided for @welcome1Title.
  ///
  /// In en, this message translates to:
  /// **'A quiet place for what matters'**
  String get welcome1Title;

  /// No description provided for @welcome1Body.
  ///
  /// In en, this message translates to:
  /// **'Capture a thought before it slips away, then come back to it whenever you are ready.'**
  String get welcome1Body;

  /// No description provided for @welcome2Title.
  ///
  /// In en, this message translates to:
  /// **'Write it your way'**
  String get welcome2Title;

  /// No description provided for @welcome2Body.
  ///
  /// In en, this message translates to:
  /// **'Plain notes, checklists, drawings, photos, and voice memos all live in one calm space.'**
  String get welcome2Body;

  /// No description provided for @welcome3Title.
  ///
  /// In en, this message translates to:
  /// **'Find it in a moment'**
  String get welcome3Title;

  /// No description provided for @welcome3Body.
  ///
  /// In en, this message translates to:
  /// **'Categories, tags, and fast search keep every idea close, even after years of notes.'**
  String get welcome3Body;

  /// No description provided for @welcome4Title.
  ///
  /// In en, this message translates to:
  /// **'Yours, and only yours'**
  String get welcome4Title;

  /// No description provided for @welcome4Body.
  ///
  /// In en, this message translates to:
  /// **'Notes stay on your device by default. Back them up only if and when you choose to.'**
  String get welcome4Body;

  /// No description provided for @permissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up permissions'**
  String get permissionTitle;

  /// No description provided for @permissionIntro.
  ///
  /// In en, this message translates to:
  /// **'A few optional permissions help MyNotes do more. You can allow them now or later.'**
  String get permissionIntro;

  /// No description provided for @permissionNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders and alerts'**
  String get permissionNotificationsTitle;

  /// No description provided for @permissionNotificationsBody.
  ///
  /// In en, this message translates to:
  /// **'Notifications let notes come back to you at the right moment. No marketing messages, ever.'**
  String get permissionNotificationsBody;

  /// No description provided for @permissionMicrophoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice notes'**
  String get permissionMicrophoneTitle;

  /// No description provided for @permissionMicrophoneBody.
  ///
  /// In en, this message translates to:
  /// **'The microphone is used only while you record a voice note or dictate text.'**
  String get permissionMicrophoneBody;

  /// No description provided for @permissionPhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos and files'**
  String get permissionPhotosTitle;

  /// No description provided for @permissionPhotosBody.
  ///
  /// In en, this message translates to:
  /// **'Photo access lets you attach pictures to a note. Files are always read on demand.'**
  String get permissionPhotosBody;

  /// No description provided for @permissionAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get permissionAllow;

  /// No description provided for @permissionNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get permissionNotNow;

  /// No description provided for @permissionNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not available on this device'**
  String get permissionNotAvailable;

  /// No description provided for @permissionGranted.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get permissionGranted;

  /// No description provided for @permissionEnableInSettings.
  ///
  /// In en, this message translates to:
  /// **'Enable in system settings'**
  String get permissionEnableInSettings;

  /// No description provided for @permissionOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open system settings'**
  String get permissionOpenSettings;

  /// No description provided for @permissionRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not request this permission'**
  String get permissionRequestFailed;

  /// No description provided for @homeAllNotes.
  ///
  /// In en, this message translates to:
  /// **'All notes'**
  String get homeAllNotes;

  /// No description provided for @homeFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get homeFavorites;

  /// No description provided for @homeArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get homeArchive;

  /// No description provided for @homeTrash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get homeTrash;

  /// No description provided for @homePinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get homePinned;

  /// No description provided for @homeTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get homeTags;

  /// No description provided for @homeCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get homeCategories;

  /// No description provided for @homeSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeSettings;

  /// No description provided for @homeAbout.
  ///
  /// In en, this message translates to:
  /// **'About MyNotes'**
  String get homeAbout;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'A blank page, waiting'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create your first note and it will appear here, ready whenever you need it.'**
  String get homeEmptyBody;

  /// No description provided for @homeEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Create a note'**
  String get homeEmptyAction;

  /// No description provided for @homeFavoritesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get homeFavoritesEmptyTitle;

  /// No description provided for @homeFavoritesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Star the notes you want close at hand and they will gather here.'**
  String get homeFavoritesEmptyBody;

  /// No description provided for @homeArchiveEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing archived'**
  String get homeArchiveEmptyTitle;

  /// No description provided for @homeArchiveEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Archived notes stay out of the way without being deleted.'**
  String get homeArchiveEmptyBody;

  /// No description provided for @homeTrashEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get homeTrashEmptyTitle;

  /// No description provided for @homeTrashEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Deleted notes rest here for 30 days before being removed permanently.'**
  String get homeTrashEmptyBody;

  /// No description provided for @homeCategoryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes in this category'**
  String get homeCategoryEmptyTitle;

  /// No description provided for @homeCategoryEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Move a note here, or start a new one for this category.'**
  String get homeCategoryEmptyBody;

  /// No description provided for @homeTagEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes with this tag'**
  String get homeTagEmptyTitle;

  /// No description provided for @homeTagEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tag a note to see it collected here.'**
  String get homeTagEmptyBody;

  /// No description provided for @homeNewNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get homeNewNote;

  /// No description provided for @homeCaptureTitle.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get homeCaptureTitle;

  /// No description provided for @homeCaptureSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the kind of note you want to begin.'**
  String get homeCaptureSubtitle;

  /// No description provided for @captureText.
  ///
  /// In en, this message translates to:
  /// **'Text note'**
  String get captureText;

  /// No description provided for @captureChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get captureChecklist;

  /// No description provided for @captureDrawing.
  ///
  /// In en, this message translates to:
  /// **'Drawing'**
  String get captureDrawing;

  /// No description provided for @captureAudio.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get captureAudio;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get settingsSearchHint;

  /// No description provided for @settingsNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching settings'**
  String get settingsNoResultsTitle;

  /// No description provided for @settingsNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different word, or clear the search to browse every section.'**
  String get settingsNoResultsBody;

  /// No description provided for @settingsThemeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'System, light, or dark'**
  String get settingsThemeSubtitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsContent.
  ///
  /// In en, this message translates to:
  /// **'Organize'**
  String get settingsContent;

  /// No description provided for @settingsEditing.
  ///
  /// In en, this message translates to:
  /// **'Editing defaults'**
  String get settingsEditing;

  /// No description provided for @settingsEditingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Fonts, spacing, and new-note styles'**
  String get settingsEditingSubtitle;

  /// No description provided for @settingsCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get settingsCategories;

  /// No description provided for @settingsTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get settingsTags;

  /// No description provided for @settingsSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security and privacy'**
  String get settingsSecurity;

  /// No description provided for @settingsAppLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get settingsAppLock;

  /// No description provided for @settingsAppLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'PIN, pattern, password, and biometrics'**
  String get settingsAppLockSubtitle;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications and permissions'**
  String get settingsNotifications;

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsData;

  /// No description provided for @settingsBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get settingsBackup;

  /// No description provided for @settingsBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Local archives and optional cloud sync'**
  String get settingsBackupSubtitle;

  /// No description provided for @settingsWidgets.
  ///
  /// In en, this message translates to:
  /// **'Home screen widgets'**
  String get settingsWidgets;

  /// No description provided for @settingsWidgetsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notes, calendar, categories, and shortcuts'**
  String get settingsWidgetsSubtitle;

  /// No description provided for @settingsSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get settingsSupport;

  /// No description provided for @settingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Help center'**
  String get settingsHelp;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About and legal'**
  String get settingsAbout;

  /// No description provided for @settingsAllFeaturesTitle.
  ///
  /// In en, this message translates to:
  /// **'All features included'**
  String get settingsAllFeaturesTitle;

  /// No description provided for @settingsAllFeaturesBody.
  ///
  /// In en, this message translates to:
  /// **'No ads, no subscriptions, no locked content. Every tool in MyNotes is yours.'**
  String get settingsAllFeaturesBody;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About MyNotes'**
  String get aboutTitle;

  /// No description provided for @aboutIntro.
  ///
  /// In en, this message translates to:
  /// **'A calm, local-first home for notes, checklists, drawings, and ideas.'**
  String get aboutIntro;

  /// No description provided for @aboutPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get aboutPrivacy;

  /// No description provided for @aboutTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get aboutTerms;

  /// No description provided for @aboutLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get aboutLicenses;

  /// No description provided for @aboutOpenSource.
  ///
  /// In en, this message translates to:
  /// **'Built with open-source software. Fonts and iconography used here are licensed for distribution.'**
  String get aboutOpenSource;

  /// No description provided for @aboutDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Export diagnostics'**
  String get aboutDiagnostics;

  /// No description provided for @aboutDiagnosticsCopied.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics copied to the clipboard.'**
  String get aboutDiagnosticsCopied;

  /// No description provided for @aboutAllFeaturesTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything is unlocked'**
  String get aboutAllFeaturesTitle;

  /// No description provided for @aboutAllFeaturesBody.
  ///
  /// In en, this message translates to:
  /// **'There are no ads, no purchases, and no feature gates. MyNotes collects no analytics and sends no telemetry.'**
  String get aboutAllFeaturesBody;

  /// No description provided for @aboutCopyright.
  ///
  /// In en, this message translates to:
  /// **'© 2026 MyNotes. Made for people who think in lists, sketches, and small notes.'**
  String get aboutCopyright;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyTitle;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'MyNotes stores your notes on your device. The app does not include analytics, advertising, tracking, or crash-reporting SDKs. Network access is used only when you explicitly start an optional backup or sync. You can export your notes at any time and delete them from the app. Diagnostics remain on your device unless you copy or share them yourself.'**
  String get privacyBody;

  /// No description provided for @termsTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get termsTitle;

  /// No description provided for @termsBody.
  ///
  /// In en, this message translates to:
  /// **'MyNotes is provided as-is for personal note-taking. You are responsible for the content you create and for keeping backups of anything important. Optional sync services are governed by their own terms. No subscription, purchase, or trial is required to use any feature.'**
  String get termsBody;

  /// No description provided for @galleryTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme gallery'**
  String get galleryTitle;

  /// No description provided for @gallerySubtitle.
  ///
  /// In en, this message translates to:
  /// **'QA surface for the Phase 1 design tokens.'**
  String get gallerySubtitle;

  /// No description provided for @galleryBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand palette'**
  String get galleryBrand;

  /// No description provided for @gallerySurfaces.
  ///
  /// In en, this message translates to:
  /// **'Surface roles'**
  String get gallerySurfaces;

  /// No description provided for @galleryText.
  ///
  /// In en, this message translates to:
  /// **'Text hierarchy'**
  String get galleryText;

  /// No description provided for @galleryTypography.
  ///
  /// In en, this message translates to:
  /// **'Typography'**
  String get galleryTypography;

  /// No description provided for @gallerySwatches.
  ///
  /// In en, this message translates to:
  /// **'120-swatch picker palette'**
  String get gallerySwatches;

  /// No description provided for @galleryComponents.
  ///
  /// In en, this message translates to:
  /// **'Shared components'**
  String get galleryComponents;

  /// No description provided for @galleryDirection.
  ///
  /// In en, this message translates to:
  /// **'Layout direction'**
  String get galleryDirection;

  /// No description provided for @galleryDirectionAuto.
  ///
  /// In en, this message translates to:
  /// **'Match locale'**
  String get galleryDirectionAuto;

  /// No description provided for @galleryDirectionLtr.
  ///
  /// In en, this message translates to:
  /// **'Left to right'**
  String get galleryDirectionLtr;

  /// No description provided for @galleryDirectionRtl.
  ///
  /// In en, this message translates to:
  /// **'Right to left'**
  String get galleryDirectionRtl;

  /// No description provided for @galleryHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press the version row in Settings to open this screen.'**
  String get galleryHint;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @commonCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get commonCreate;

  /// No description provided for @commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @commonAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get commonAll;

  /// No description provided for @commonNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get commonNone;

  /// No description provided for @commonPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get commonPin;

  /// No description provided for @commonUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get commonUnpin;

  /// No description provided for @commonFavorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get commonFavorite;

  /// No description provided for @commonUnfavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove favorite'**
  String get commonUnfavorite;

  /// No description provided for @commonArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get commonArchive;

  /// No description provided for @commonUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get commonUnarchive;

  /// No description provided for @commonRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get commonRestore;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @commonRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get commonRedo;

  /// No description provided for @commonMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get commonMore;

  /// No description provided for @commonShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get commonShare;

  /// No description provided for @commonCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get commonCopy;

  /// No description provided for @commonCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied to the clipboard'**
  String get commonCopied;

  /// No description provided for @commonUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled note'**
  String get commonUntitled;

  /// No description provided for @commonNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get commonNotes;

  /// No description provided for @commonNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get commonNote;

  /// No description provided for @commonToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get commonToday;

  /// No description provided for @commonYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get commonYesterday;

  /// No description provided for @commonThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get commonThisWeek;

  /// No description provided for @commonEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get commonEarlier;

  /// No description provided for @commonSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get commonSelect;

  /// No description provided for @commonSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get commonSelectAll;

  /// No description provided for @commonRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get commonRequired;

  /// No description provided for @homeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get homeSearchHint;

  /// No description provided for @homeSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get homeSort;

  /// No description provided for @homeViewGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid view'**
  String get homeViewGrid;

  /// No description provided for @homeViewList.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get homeViewList;

  /// No description provided for @homeManageCategories.
  ///
  /// In en, this message translates to:
  /// **'Manage categories'**
  String get homeManageCategories;

  /// No description provided for @homeManageTags.
  ///
  /// In en, this message translates to:
  /// **'Manage tags'**
  String get homeManageTags;

  /// No description provided for @homeDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsaved note recovered'**
  String get homeDraftTitle;

  /// No description provided for @homeDraftBody.
  ///
  /// In en, this message translates to:
  /// **'A draft from your last session is ready to continue.'**
  String get homeDraftBody;

  /// No description provided for @homeDraftResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get homeDraftResume;

  /// No description provided for @homeDraftDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get homeDraftDiscard;

  /// No description provided for @homeClearFilter.
  ///
  /// In en, this message translates to:
  /// **'Show all notes'**
  String get homeClearFilter;

  /// No description provided for @homeSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note selected} other{{count} notes selected}}'**
  String homeSelectedCount(num count);

  /// No description provided for @homeEmptyTrashAction.
  ///
  /// In en, this message translates to:
  /// **'Empty trash'**
  String get homeEmptyTrashAction;

  /// No description provided for @homeEmptyTrashConfirm.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete every note in the trash? This cannot be undone.'**
  String get homeEmptyTrashConfirm;

  /// No description provided for @homeTrashRestored.
  ///
  /// In en, this message translates to:
  /// **'Note restored'**
  String get homeTrashRestored;

  /// No description provided for @homeNotesTrashed.
  ///
  /// In en, this message translates to:
  /// **'Moved to trash'**
  String get homeNotesTrashed;

  /// No description provided for @homeNotesArchived.
  ///
  /// In en, this message translates to:
  /// **'Moved to archive'**
  String get homeNotesArchived;

  /// No description provided for @homeNotesUnarchived.
  ///
  /// In en, this message translates to:
  /// **'Moved out of archive'**
  String get homeNotesUnarchived;

  /// No description provided for @homeNotesPinned.
  ///
  /// In en, this message translates to:
  /// **'Notes pinned'**
  String get homeNotesPinned;

  /// No description provided for @homeNotesUnpinned.
  ///
  /// In en, this message translates to:
  /// **'Notes unpinned'**
  String get homeNotesUnpinned;

  /// No description provided for @homeNotesFavorited.
  ///
  /// In en, this message translates to:
  /// **'Added to favorites'**
  String get homeNotesFavorited;

  /// No description provided for @homeNotesUnfavorited.
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites'**
  String get homeNotesUnfavorited;

  /// No description provided for @homeNotesDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted permanently'**
  String get homeNotesDeleted;

  /// No description provided for @homePullToRefresh.
  ///
  /// In en, this message translates to:
  /// **'Pull to refresh'**
  String get homePullToRefresh;

  /// No description provided for @homeLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get homeLoadMore;

  /// No description provided for @editorTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get editorTitleHint;

  /// No description provided for @editorBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Start writing…'**
  String get editorBodyHint;

  /// No description provided for @editorChecklistHint.
  ///
  /// In en, this message translates to:
  /// **'New item'**
  String get editorChecklistHint;

  /// No description provided for @editorAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get editorAddItem;

  /// No description provided for @editorSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get editorSaved;

  /// No description provided for @editorSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get editorSaving;

  /// No description provided for @editorUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get editorUnsaved;

  /// No description provided for @editorSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save this note'**
  String get editorSaveError;

  /// No description provided for @editorWordCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 word} other{{count} words}}'**
  String editorWordCount(num count);

  /// No description provided for @editorCharacterCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 character} other{{count} characters}}'**
  String editorCharacterCount(num count);

  /// No description provided for @editorChecklistProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String editorChecklistProgress(Object done, Object total);

  /// No description provided for @editorMoreTools.
  ///
  /// In en, this message translates to:
  /// **'More tools'**
  String get editorMoreTools;

  /// No description provided for @editorConvert.
  ///
  /// In en, this message translates to:
  /// **'Convert note type'**
  String get editorConvert;

  /// No description provided for @editorConvertTitle.
  ///
  /// In en, this message translates to:
  /// **'Convert this note?'**
  String get editorConvertTitle;

  /// No description provided for @editorConvertBody.
  ///
  /// In en, this message translates to:
  /// **'Formatting that does not fit the new type is kept as plain text.'**
  String get editorConvertBody;

  /// No description provided for @editorConverted.
  ///
  /// In en, this message translates to:
  /// **'Note type changed'**
  String get editorConverted;

  /// No description provided for @editorVersionHistory.
  ///
  /// In en, this message translates to:
  /// **'Version history'**
  String get editorVersionHistory;

  /// No description provided for @editorNoVersions.
  ///
  /// In en, this message translates to:
  /// **'No earlier versions yet. Snapshots appear as you keep writing.'**
  String get editorNoVersions;

  /// No description provided for @editorRestoreVersion.
  ///
  /// In en, this message translates to:
  /// **'Restore this version'**
  String get editorRestoreVersion;

  /// No description provided for @editorRestoreVersionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace the current note with this snapshot? The current text is saved as a new version first.'**
  String get editorRestoreVersionConfirm;

  /// No description provided for @editorVersionRestored.
  ///
  /// In en, this message translates to:
  /// **'Version restored'**
  String get editorVersionRestored;

  /// No description provided for @editorDeleteItem.
  ///
  /// In en, this message translates to:
  /// **'Delete item'**
  String get editorDeleteItem;

  /// No description provided for @editorIndentItem.
  ///
  /// In en, this message translates to:
  /// **'Indent item'**
  String get editorIndentItem;

  /// No description provided for @editorOutdentItem.
  ///
  /// In en, this message translates to:
  /// **'Outdent item'**
  String get editorOutdentItem;

  /// No description provided for @editorDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this note?'**
  String get editorDiscardTitle;

  /// No description provided for @editorDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'The note is empty, so there is nothing to save.'**
  String get editorDiscardBody;

  /// No description provided for @editorDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get editorDiscard;

  /// No description provided for @editorKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get editorKeepEditing;

  /// No description provided for @editorNoteInfo.
  ///
  /// In en, this message translates to:
  /// **'Note information'**
  String get editorNoteInfo;

  /// No description provided for @editorCreated.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get editorCreated;

  /// No description provided for @editorUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last edited'**
  String get editorUpdated;

  /// No description provided for @editorType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get editorType;

  /// No description provided for @editorCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get editorCategory;

  /// No description provided for @editorTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get editorTags;

  /// No description provided for @editorSnapshots.
  ///
  /// In en, this message translates to:
  /// **'Saved versions'**
  String get editorSnapshots;

  /// No description provided for @editorWords.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get editorWords;

  /// No description provided for @editorCharacters.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get editorCharacters;

  /// No description provided for @editorMoveCategory.
  ///
  /// In en, this message translates to:
  /// **'Move to category'**
  String get editorMoveCategory;

  /// No description provided for @editorAddTags.
  ///
  /// In en, this message translates to:
  /// **'Add tags'**
  String get editorAddTags;

  /// No description provided for @editorLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'This note is locked'**
  String get editorLockedTitle;

  /// No description provided for @editorLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Unlocking notes arrives with the security milestone.'**
  String get editorLockedBody;

  /// No description provided for @noteOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Note options'**
  String get noteOptionsTitle;

  /// No description provided for @noteInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Note information'**
  String get noteInfoTitle;

  /// No description provided for @noteMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to category'**
  String get noteMoveTo;

  /// No description provided for @noteTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get noteTags;

  /// No description provided for @noteDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate note'**
  String get noteDuplicate;

  /// No description provided for @noteDuplicated.
  ///
  /// In en, this message translates to:
  /// **'Note duplicated'**
  String get noteDuplicated;

  /// No description provided for @noteTrashConfirm.
  ///
  /// In en, this message translates to:
  /// **'Move this note to the trash? You can restore it for 30 days.'**
  String get noteTrashConfirm;

  /// No description provided for @noteArchiveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Archive this note? It stays available in the archive.'**
  String get noteArchiveConfirm;

  /// No description provided for @noteDeleteForeverConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this note permanently? This cannot be undone.'**
  String get noteDeleteForeverConfirm;

  /// No description provided for @noteRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore note'**
  String get noteRestore;

  /// No description provided for @noteDeleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get noteDeleteForever;

  /// No description provided for @noteLock.
  ///
  /// In en, this message translates to:
  /// **'Lock note'**
  String get noteLock;

  /// No description provided for @noteReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get noteReminder;

  /// No description provided for @noteExport.
  ///
  /// In en, this message translates to:
  /// **'Export and print'**
  String get noteExport;

  /// No description provided for @noteInfo.
  ///
  /// In en, this message translates to:
  /// **'Note info'**
  String get noteInfo;

  /// No description provided for @noteCopied.
  ///
  /// In en, this message translates to:
  /// **'Note text copied'**
  String get noteCopied;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search titles, text, tags, and categories'**
  String get searchHint;

  /// No description provided for @searchRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get searchRecent;

  /// No description provided for @searchClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear search history'**
  String get searchClearHistory;

  /// No description provided for @searchNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing matched'**
  String get searchNoResultsTitle;

  /// No description provided for @searchNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try a shorter phrase, or clear a filter to widen the search.'**
  String get searchNoResultsBody;

  /// No description provided for @searchStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Find anything'**
  String get searchStartTitle;

  /// No description provided for @searchStartBody.
  ///
  /// In en, this message translates to:
  /// **'Search across every note, checklist, tag, and category. Locked note bodies stay private.'**
  String get searchStartBody;

  /// No description provided for @searchFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get searchFilters;

  /// No description provided for @searchFilterType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get searchFilterType;

  /// No description provided for @searchFilterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get searchFilterCategory;

  /// No description provided for @searchFilterTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get searchFilterTag;

  /// No description provided for @searchFilterScope.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get searchFilterScope;

  /// No description provided for @searchFilterAttachments.
  ///
  /// In en, this message translates to:
  /// **'Has attachments'**
  String get searchFilterAttachments;

  /// No description provided for @searchFilterLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked notes'**
  String get searchFilterLocked;

  /// No description provided for @searchFilterBackground.
  ///
  /// In en, this message translates to:
  /// **'Colored notes'**
  String get searchFilterBackground;

  /// No description provided for @searchClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get searchClearFilters;

  /// No description provided for @searchResultsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String searchResultsCount(num count);

  /// No description provided for @categoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTitle;

  /// No description provided for @categoriesAdd.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get categoriesAdd;

  /// No description provided for @categoriesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get categoriesEdit;

  /// No description provided for @categoriesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No categories yet'**
  String get categoriesEmptyTitle;

  /// No description provided for @categoriesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Group related notes with a name and a color.'**
  String get categoriesEmptyBody;

  /// No description provided for @categoriesNameHint.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get categoriesNameHint;

  /// No description provided for @categoriesDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get categoriesDescriptionHint;

  /// No description provided for @categoriesColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get categoriesColor;

  /// No description provided for @categoriesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete category?'**
  String get categoriesDeleteTitle;

  /// No description provided for @categoriesDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Notes in this category are not deleted. Choose where they should go.'**
  String get categoriesDeleteBody;

  /// No description provided for @categoriesMoveNotes.
  ///
  /// In en, this message translates to:
  /// **'Move notes to'**
  String get categoriesMoveNotes;

  /// No description provided for @categoriesUncategorized.
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get categoriesUncategorized;

  /// No description provided for @categoriesSaved.
  ///
  /// In en, this message translates to:
  /// **'Category saved'**
  String get categoriesSaved;

  /// No description provided for @categoriesDeleted.
  ///
  /// In en, this message translates to:
  /// **'Category deleted'**
  String get categoriesDeleted;

  /// No description provided for @categoriesReorder.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder categories'**
  String get categoriesReorder;

  /// No description provided for @categoryPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get categoryPickerTitle;

  /// No description provided for @categoryCreate.
  ///
  /// In en, this message translates to:
  /// **'Create category'**
  String get categoryCreate;

  /// No description provided for @tagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsTitle;

  /// No description provided for @tagsAdd.
  ///
  /// In en, this message translates to:
  /// **'New tag'**
  String get tagsAdd;

  /// No description provided for @tagsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit tag'**
  String get tagsEdit;

  /// No description provided for @tagsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No tags yet'**
  String get tagsEmptyTitle;

  /// No description provided for @tagsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tags connect notes across categories.'**
  String get tagsEmptyBody;

  /// No description provided for @tagsNameHint.
  ///
  /// In en, this message translates to:
  /// **'Tag name'**
  String get tagsNameHint;

  /// No description provided for @tagsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete tag?'**
  String get tagsDeleteTitle;

  /// No description provided for @tagsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The tag is removed from every note. Notes themselves are kept.'**
  String get tagsDeleteBody;

  /// No description provided for @tagsSaved.
  ///
  /// In en, this message translates to:
  /// **'Tag saved'**
  String get tagsSaved;

  /// No description provided for @tagsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Tag deleted'**
  String get tagsDeleted;

  /// No description provided for @tagsReorder.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder tags'**
  String get tagsReorder;

  /// No description provided for @tagPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose tags'**
  String get tagPickerTitle;

  /// No description provided for @tagCreate.
  ///
  /// In en, this message translates to:
  /// **'Create tag'**
  String get tagCreate;

  /// No description provided for @sortTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort notes'**
  String get sortTitle;

  /// No description provided for @sortAscending.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get sortAscending;

  /// No description provided for @sortDescending.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get sortDescending;

  /// No description provided for @sortCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Custom order is arranged by dragging notes in the reorder screen.'**
  String get sortCustomHint;

  /// No description provided for @sortSaved.
  ///
  /// In en, this message translates to:
  /// **'Sort preference saved'**
  String get sortSaved;

  /// No description provided for @reorderTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom order'**
  String get reorderTitle;

  /// No description provided for @reorderBody.
  ///
  /// In en, this message translates to:
  /// **'Drag notes into the order you want. Pinned notes return to the top in other views.'**
  String get reorderBody;

  /// No description provided for @reorderSave.
  ///
  /// In en, this message translates to:
  /// **'Save order'**
  String get reorderSave;

  /// No description provided for @shareTitle.
  ///
  /// In en, this message translates to:
  /// **'Shared into MyNotes'**
  String get shareTitle;

  /// No description provided for @shareCreated.
  ///
  /// In en, this message translates to:
  /// **'A new note was created from the shared content.'**
  String get shareCreated;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'App language and text direction'**
  String get languageSubtitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// No description provided for @languageSystemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow your device language'**
  String get languageSystemSubtitle;

  /// No description provided for @languageRtlHint.
  ///
  /// In en, this message translates to:
  /// **'Right-to-left layout'**
  String get languageRtlHint;

  /// No description provided for @languageSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search languages'**
  String get languageSearchHint;

  /// No description provided for @languageChanged.
  ///
  /// In en, this message translates to:
  /// **'Language updated'**
  String get languageChanged;

  /// No description provided for @languageCoreNote.
  ///
  /// In en, this message translates to:
  /// **'The core navigation is translated. Untranslated text falls back to English.'**
  String get languageCoreNote;

  /// No description provided for @achievementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get achievementsTitle;

  /// No description provided for @achievementsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Milestones from your writing'**
  String get achievementsSubtitle;

  /// No description provided for @achievementsIntro.
  ///
  /// In en, this message translates to:
  /// **'Every note, word, and sketch counts. These medals are kept on your device.'**
  String get achievementsIntro;

  /// No description provided for @achievementsProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get achievementsProgress;

  /// No description provided for @achievementsUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get achievementsUnlocked;

  /// No description provided for @achievementsInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get achievementsInProgress;

  /// No description provided for @achievementsShare.
  ///
  /// In en, this message translates to:
  /// **'Share progress'**
  String get achievementsShare;

  /// No description provided for @achievementsInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend'**
  String get achievementsInvite;

  /// No description provided for @achievementsStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your local stats'**
  String get achievementsStatsTitle;

  /// No description provided for @achievementsStatNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get achievementsStatNotes;

  /// No description provided for @achievementsStatWords.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get achievementsStatWords;

  /// No description provided for @achievementsStatDays.
  ///
  /// In en, this message translates to:
  /// **'Active days'**
  String get achievementsStatDays;

  /// No description provided for @achievementsStatDrawings.
  ///
  /// In en, this message translates to:
  /// **'Drawings'**
  String get achievementsStatDrawings;

  /// No description provided for @achievementsStatShares.
  ///
  /// In en, this message translates to:
  /// **'Invites'**
  String get achievementsStatShares;

  /// No description provided for @achievementsStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get achievementsStreak;

  /// No description provided for @achievementsShareSubject.
  ///
  /// In en, this message translates to:
  /// **'My MyNotes progress'**
  String get achievementsShareSubject;

  /// No description provided for @medalNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Ten pages'**
  String get medalNotesTitle;

  /// No description provided for @medalNotesBody.
  ///
  /// In en, this message translates to:
  /// **'Create 10 notes of any kind.'**
  String get medalNotesBody;

  /// No description provided for @medalWordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Thousand words'**
  String get medalWordsTitle;

  /// No description provided for @medalWordsBody.
  ///
  /// In en, this message translates to:
  /// **'Write 1,000 words across your notes.'**
  String get medalWordsBody;

  /// No description provided for @medalDaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Hundred days'**
  String get medalDaysTitle;

  /// No description provided for @medalDaysBody.
  ///
  /// In en, this message translates to:
  /// **'Add or edit notes on 100 different days.'**
  String get medalDaysBody;

  /// No description provided for @medalDrawingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get medalDrawingsTitle;

  /// No description provided for @medalDrawingsBody.
  ///
  /// In en, this message translates to:
  /// **'Save 10 drawings to your notes.'**
  String get medalDrawingsBody;

  /// No description provided for @referralTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend'**
  String get referralTitle;

  /// No description provided for @referralSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share MyNotes, keep it local'**
  String get referralSubtitle;

  /// No description provided for @referralIntro.
  ///
  /// In en, this message translates to:
  /// **'Send MyNotes to someone who thinks in lists, sketches, and small notes. There is no reward program, no VIP tier, and no tracking — just a clean app you can share.'**
  String get referralIntro;

  /// No description provided for @referralShare.
  ///
  /// In en, this message translates to:
  /// **'Share app link'**
  String get referralShare;

  /// No description provided for @referralCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy app link'**
  String get referralCopyLink;

  /// No description provided for @referralCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite link copied'**
  String get referralCopied;

  /// No description provided for @referralCount.
  ///
  /// In en, this message translates to:
  /// **'Invites shared on this device'**
  String get referralCount;

  /// No description provided for @referralBadgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Community badge'**
  String get referralBadgeTitle;

  /// No description provided for @referralBadgeBody.
  ///
  /// In en, this message translates to:
  /// **'Every share helps. Badges are cosmetic and never unlock or lock features.'**
  String get referralBadgeBody;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help center'**
  String get helpTitle;

  /// No description provided for @helpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Answers, guides, and a way to reach us'**
  String get helpSubtitle;

  /// No description provided for @helpSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search help topics'**
  String get helpSearchHint;

  /// No description provided for @helpNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No topics matched'**
  String get helpNoResultsTitle;

  /// No description provided for @helpNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try a shorter phrase, or browse the questions below.'**
  String get helpNoResultsBody;

  /// No description provided for @helpContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Still stuck?'**
  String get helpContactTitle;

  /// No description provided for @helpContactBody.
  ///
  /// In en, this message translates to:
  /// **'Send us a report with the details you choose. Diagnostics stay on your device unless you share them.'**
  String get helpContactBody;

  /// No description provided for @helpContactAction.
  ///
  /// In en, this message translates to:
  /// **'Report an issue'**
  String get helpContactAction;

  /// No description provided for @helpFaqAction.
  ///
  /// In en, this message translates to:
  /// **'Browse FAQ'**
  String get helpFaqAction;

  /// No description provided for @helpTopics.
  ///
  /// In en, this message translates to:
  /// **'Popular topics'**
  String get helpTopics;

  /// No description provided for @helpAllTopics.
  ///
  /// In en, this message translates to:
  /// **'All topics'**
  String get helpAllTopics;

  /// No description provided for @helpEmail.
  ///
  /// In en, this message translates to:
  /// **'Email support'**
  String get helpEmail;

  /// No description provided for @helpOpenFeature.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get helpOpenFeature;

  /// No description provided for @helpReadFaq.
  ///
  /// In en, this message translates to:
  /// **'Read the answer'**
  String get helpReadFaq;

  /// No description provided for @faqTitle.
  ///
  /// In en, this message translates to:
  /// **'FAQ'**
  String get faqTitle;

  /// No description provided for @faqSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Short answers to common questions'**
  String get faqSubtitle;

  /// No description provided for @faqHelpfulQuestion.
  ///
  /// In en, this message translates to:
  /// **'Was this helpful?'**
  String get faqHelpfulQuestion;

  /// No description provided for @faqHelpfulYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get faqHelpfulYes;

  /// No description provided for @faqHelpfulNo.
  ///
  /// In en, this message translates to:
  /// **'Not really'**
  String get faqHelpfulNo;

  /// No description provided for @faqThanksTitle.
  ///
  /// In en, this message translates to:
  /// **'Thanks for the note'**
  String get faqThanksTitle;

  /// No description provided for @faqThanksBody.
  ///
  /// In en, this message translates to:
  /// **'Your feedback stays on this device. If you want a reply, send a report from the button below.'**
  String get faqThanksBody;

  /// No description provided for @faqOpenReport.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get faqOpenReport;

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report an issue'**
  String get reportTitle;

  /// No description provided for @reportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened. You choose what to include.'**
  String get reportSubtitle;

  /// No description provided for @reportCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get reportCategory;

  /// No description provided for @reportCategoryBug.
  ///
  /// In en, this message translates to:
  /// **'Bug or crash'**
  String get reportCategoryBug;

  /// No description provided for @reportCategorySync.
  ///
  /// In en, this message translates to:
  /// **'Sync or backup'**
  String get reportCategorySync;

  /// No description provided for @reportCategoryData.
  ///
  /// In en, this message translates to:
  /// **'Data or import'**
  String get reportCategoryData;

  /// No description provided for @reportCategoryReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders or widgets'**
  String get reportCategoryReminders;

  /// No description provided for @reportCategoryFeature.
  ///
  /// In en, this message translates to:
  /// **'Feature request'**
  String get reportCategoryFeature;

  /// No description provided for @reportCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get reportCategoryOther;

  /// No description provided for @reportDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get reportDescription;

  /// No description provided for @reportDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'What did you expect? What happened instead?'**
  String get reportDescriptionHint;

  /// No description provided for @reportDescriptionRequired.
  ///
  /// In en, this message translates to:
  /// **'Add a short description first.'**
  String get reportDescriptionRequired;

  /// No description provided for @reportIncludeDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Include diagnostics'**
  String get reportIncludeDiagnostics;

  /// No description provided for @reportIncludeDiagnosticsBody.
  ///
  /// In en, this message translates to:
  /// **'Local error log, app version, and device details. Nothing is uploaded automatically.'**
  String get reportIncludeDiagnosticsBody;

  /// No description provided for @reportIncludeContent.
  ///
  /// In en, this message translates to:
  /// **'Include note contents'**
  String get reportIncludeContent;

  /// No description provided for @reportIncludeContentBody.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Titles and dates are included when you attach notes.'**
  String get reportIncludeContentBody;

  /// No description provided for @reportAttachNotes.
  ///
  /// In en, this message translates to:
  /// **'Attach notes'**
  String get reportAttachNotes;

  /// No description provided for @reportAttachNotesBody.
  ///
  /// In en, this message translates to:
  /// **'Choose up to five notes. Locked bodies are never included.'**
  String get reportAttachNotesBody;

  /// No description provided for @reportAttachScreenshots.
  ///
  /// In en, this message translates to:
  /// **'Screenshots'**
  String get reportAttachScreenshots;

  /// No description provided for @reportAttachScreenshotsBody.
  ///
  /// In en, this message translates to:
  /// **'Add images from your gallery.'**
  String get reportAttachScreenshotsBody;

  /// No description provided for @reportAddScreenshot.
  ///
  /// In en, this message translates to:
  /// **'Add images'**
  String get reportAddScreenshot;

  /// No description provided for @reportPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your control'**
  String get reportPrivacyTitle;

  /// No description provided for @reportPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Reports are only sent when you choose a share or email action. You can remove screenshots and selected notes before sending.'**
  String get reportPrivacyBody;

  /// No description provided for @reportSend.
  ///
  /// In en, this message translates to:
  /// **'Share report'**
  String get reportSend;

  /// No description provided for @reportCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy report'**
  String get reportCopy;

  /// No description provided for @reportCopied.
  ///
  /// In en, this message translates to:
  /// **'Report copied to the clipboard'**
  String get reportCopied;

  /// No description provided for @reportEmail.
  ///
  /// In en, this message translates to:
  /// **'Email support'**
  String get reportEmail;

  /// No description provided for @reportSelectedNotes.
  ///
  /// In en, this message translates to:
  /// **'Selected notes'**
  String get reportSelectedNotes;

  /// No description provided for @reportNoNotesSelected.
  ///
  /// In en, this message translates to:
  /// **'No notes selected'**
  String get reportNoNotesSelected;

  /// No description provided for @reportClearNotes.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get reportClearNotes;

  /// No description provided for @reportNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose notes'**
  String get reportNotesTitle;

  /// No description provided for @reportNotesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Titles and dates only unless you allow contents.'**
  String get reportNotesSubtitle;

  /// No description provided for @reportNotesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get reportNotesSearchHint;

  /// No description provided for @reportNotesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes matched'**
  String get reportNotesEmpty;

  /// No description provided for @reportNotesLimit.
  ///
  /// In en, this message translates to:
  /// **'You can attach up to five notes.'**
  String get reportNotesLimit;

  /// No description provided for @reportNotesDone.
  ///
  /// In en, this message translates to:
  /// **'Attach selected'**
  String get reportNotesDone;

  /// No description provided for @reportNotesPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Locked notes are listed by title only. Contents are never included without your permission.'**
  String get reportNotesPrivacy;

  /// No description provided for @reportNeedCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get reportNeedCategory;

  /// No description provided for @reportReady.
  ///
  /// In en, this message translates to:
  /// **'Report ready to share'**
  String get reportReady;

  /// No description provided for @followTitle.
  ///
  /// In en, this message translates to:
  /// **'Follow us'**
  String get followTitle;

  /// No description provided for @followSubtitle.
  ///
  /// In en, this message translates to:
  /// **'New papers, prompts, and quiet updates'**
  String get followSubtitle;

  /// No description provided for @followIntro.
  ///
  /// In en, this message translates to:
  /// **'We post occasionally about note-making, templates, and updates. Links open in your browser.'**
  String get followIntro;

  /// No description provided for @followWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get followWebsite;

  /// No description provided for @followInstagram.
  ///
  /// In en, this message translates to:
  /// **'Instagram'**
  String get followInstagram;

  /// No description provided for @followYouTube.
  ///
  /// In en, this message translates to:
  /// **'YouTube'**
  String get followYouTube;

  /// No description provided for @followX.
  ///
  /// In en, this message translates to:
  /// **'X'**
  String get followX;

  /// No description provided for @followPinterest.
  ///
  /// In en, this message translates to:
  /// **'Pinterest'**
  String get followPinterest;

  /// No description provided for @followOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'This link could not be opened.'**
  String get followOpenFailed;

  /// No description provided for @followEmail.
  ///
  /// In en, this message translates to:
  /// **'Email us'**
  String get followEmail;

  /// No description provided for @translateTitle.
  ///
  /// In en, this message translates to:
  /// **'Help us translate'**
  String get translateTitle;

  /// No description provided for @translateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Make MyNotes feel local'**
  String get translateSubtitle;

  /// No description provided for @translateIntro.
  ///
  /// In en, this message translates to:
  /// **'The app ships with English text and a translated core shell. If you would like to improve a language, we would love the help.'**
  String get translateIntro;

  /// No description provided for @translateLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get translateLanguages;

  /// No description provided for @translateStatusCore.
  ///
  /// In en, this message translates to:
  /// **'Core shell'**
  String get translateStatusCore;

  /// No description provided for @translateStatusFallback.
  ///
  /// In en, this message translates to:
  /// **'English fallback'**
  String get translateStatusFallback;

  /// No description provided for @translateHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'I want to help'**
  String get translateHelpTitle;

  /// No description provided for @translateHelpBody.
  ///
  /// In en, this message translates to:
  /// **'Email us with the language you know. No purchase, subscription, or reward tier is involved.'**
  String get translateHelpBody;

  /// No description provided for @translateHelpAction.
  ///
  /// In en, this message translates to:
  /// **'Email the team'**
  String get translateHelpAction;

  /// No description provided for @translateNoReward.
  ///
  /// In en, this message translates to:
  /// **'Translation is volunteer work. There are no VIP rewards or locked features.'**
  String get translateNoReward;

  /// No description provided for @translateContributors.
  ///
  /// In en, this message translates to:
  /// **'With thanks to the MyNotes community'**
  String get translateContributors;

  /// No description provided for @whatsNewTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get whatsNewTitle;

  /// No description provided for @whatsNewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Version 1.0'**
  String get whatsNewSubtitle;

  /// No description provided for @whatsNewIntro.
  ///
  /// In en, this message translates to:
  /// **'A calm place for notes, now with the full local toolkit.'**
  String get whatsNewIntro;

  /// No description provided for @whatsNewItem1.
  ///
  /// In en, this message translates to:
  /// **'Achievements, help center, FAQ, and issue reports'**
  String get whatsNewItem1;

  /// No description provided for @whatsNewItem2.
  ///
  /// In en, this message translates to:
  /// **'27 languages, right-to-left layouts, and localized dates'**
  String get whatsNewItem2;

  /// No description provided for @whatsNewItem3.
  ///
  /// In en, this message translates to:
  /// **'Locks, local backup, import, export, PDF, and print'**
  String get whatsNewItem3;

  /// No description provided for @whatsNewItem4.
  ///
  /// In en, this message translates to:
  /// **'Reminders, widgets, drawing, audio, and templates'**
  String get whatsNewItem4;

  /// No description provided for @whatsNewItem5.
  ///
  /// In en, this message translates to:
  /// **'No ads, no subscriptions, no feature gates'**
  String get whatsNewItem5;

  /// No description provided for @whatsNewGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get whatsNewGotIt;

  /// No description provided for @whatsNewSeen.
  ///
  /// In en, this message translates to:
  /// **'Marked as read'**
  String get whatsNewSeen;

  /// No description provided for @rateTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate MyNotes'**
  String get rateTitle;

  /// No description provided for @rateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A quick review helps'**
  String get rateSubtitle;

  /// No description provided for @rateBody.
  ///
  /// In en, this message translates to:
  /// **'If MyNotes has been useful, a store review helps other people find it. No account or purchase is needed.'**
  String get rateBody;

  /// No description provided for @rateAction.
  ///
  /// In en, this message translates to:
  /// **'Open store listing'**
  String get rateAction;

  /// No description provided for @rateNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get rateNotNow;

  /// No description provided for @rateFailed.
  ///
  /// In en, this message translates to:
  /// **'The store listing could not be opened.'**
  String get rateFailed;

  /// No description provided for @rateThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you for considering a review.'**
  String get rateThanks;

  /// No description provided for @browserTitle.
  ///
  /// In en, this message translates to:
  /// **'Browser'**
  String get browserTitle;

  /// No description provided for @browserAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a web address'**
  String get browserAddressHint;

  /// No description provided for @browserOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get browserOpen;

  /// No description provided for @browserExternal.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get browserExternal;

  /// No description provided for @browserBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get browserBack;

  /// No description provided for @browserForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get browserForward;

  /// No description provided for @browserReload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get browserReload;

  /// No description provided for @browserSafetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Safe browsing'**
  String get browserSafetyTitle;

  /// No description provided for @browserSafetyBody.
  ///
  /// In en, this message translates to:
  /// **'Pages load inside a sandboxed view. Do not enter passwords or payment details for sites you do not trust. Links can also be opened in your main browser.'**
  String get browserSafetyBody;

  /// No description provided for @browserInvalidUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter a full http or https address.'**
  String get browserInvalidUrl;

  /// No description provided for @browserLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The page could not be loaded.'**
  String get browserLoadFailed;

  /// No description provided for @updateCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateCheckTitle;

  /// No description provided for @updateCheckBody.
  ///
  /// In en, this message translates to:
  /// **'You are on the latest local build. MyNotes does not check for updates in the background.'**
  String get updateCheckBody;

  /// No description provided for @updateCheckAction.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get updateCheckAction;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You\'re up to date'**
  String get updateUpToDate;

  /// No description provided for @supportEmailSubject.
  ///
  /// In en, this message translates to:
  /// **'MyNotes support'**
  String get supportEmailSubject;

  /// No description provided for @supportEmailMissing.
  ///
  /// In en, this message translates to:
  /// **'No email app is available on this device.'**
  String get supportEmailMissing;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsFaq.
  ///
  /// In en, this message translates to:
  /// **'FAQ'**
  String get settingsFaq;

  /// No description provided for @settingsReportIssue.
  ///
  /// In en, this message translates to:
  /// **'Report an issue'**
  String get settingsReportIssue;

  /// No description provided for @settingsFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow us'**
  String get settingsFollow;

  /// No description provided for @settingsTranslate.
  ///
  /// In en, this message translates to:
  /// **'Help us translate'**
  String get settingsTranslate;

  /// No description provided for @settingsRate.
  ///
  /// In en, this message translates to:
  /// **'Rate MyNotes'**
  String get settingsRate;

  /// No description provided for @settingsWhatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get settingsWhatsNew;

  /// No description provided for @settingsCheckUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get settingsCheckUpdates;

  /// No description provided for @settingsAchievements.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get settingsAchievements;

  /// No description provided for @referralShared.
  ///
  /// In en, this message translates to:
  /// **'Invite ready to share'**
  String get referralShared;

  /// No description provided for @browserDesktopNote.
  ///
  /// In en, this message translates to:
  /// **'In-app browsing is available on Android and iOS. Open this link in your system browser instead.'**
  String get browserDesktopNote;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'bn',
    'cs',
    'de',
    'el',
    'en',
    'es',
    'fa',
    'fr',
    'hi',
    'hu',
    'id',
    'it',
    'ja',
    'ko',
    'ms',
    'nl',
    'pl',
    'pt',
    'ro',
    'ru',
    'th',
    'tr',
    'uk',
    'vi',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'bn':
      return AppLocalizationsBn();
    case 'cs':
      return AppLocalizationsCs();
    case 'de':
      return AppLocalizationsDe();
    case 'el':
      return AppLocalizationsEl();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fa':
      return AppLocalizationsFa();
    case 'fr':
      return AppLocalizationsFr();
    case 'hi':
      return AppLocalizationsHi();
    case 'hu':
      return AppLocalizationsHu();
    case 'id':
      return AppLocalizationsId();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'ms':
      return AppLocalizationsMs();
    case 'nl':
      return AppLocalizationsNl();
    case 'pl':
      return AppLocalizationsPl();
    case 'pt':
      return AppLocalizationsPt();
    case 'ro':
      return AppLocalizationsRo();
    case 'ru':
      return AppLocalizationsRu();
    case 'th':
      return AppLocalizationsTh();
    case 'tr':
      return AppLocalizationsTr();
    case 'uk':
      return AppLocalizationsUk();
    case 'vi':
      return AppLocalizationsVi();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
