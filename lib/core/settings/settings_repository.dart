import 'package:flutter/material.dart';

import '../database/daos/settings_dao.dart';
import '../database/models.dart';

/// Typed settings on top of [SettingsDao].
class SettingsRepository {
  SettingsRepository(this._dao);

  final SettingsDao _dao;

  static const String themeModeKey = 'theme_mode';
  static const String onboardingKey = 'onboarding_complete';
  static const String localeKey = 'locale';
  static const String notificationsKey = 'notifications_enabled';
  static const String autoLockKey = 'auto_lock_timeout_minutes';
  static const String searchHistoryKey = 'search_history_enabled';
  static const String noteViewModeKey = 'note_view_mode';
  static const String noteSortPrefix = 'note_sort_';
  static const String noteSortAscendingPrefix = 'note_sort_asc_';
  static const String reminderSnoozeKey = 'reminder_default_snooze_minutes';
  static const String reminderRingtoneKey = 'reminder_default_ringtone';
  static const String appLockBiometricKey = 'app_lock_biometric_enabled';
  static const String appLockEnabledKey = 'app_lock_enabled';
  static const String screenshotProtectionKey =
      'app_lock_screenshot_protection';
  static const String autoSyncKey = 'drive_auto_sync';
  static const String wifiOnlySyncKey = 'drive_wifi_only';
  static const String syncOriginalPhotosKey = 'drive_original_photos';
  static const String syncLockedNotesKey = 'drive_sync_locked_notes';
  static const String whatsNewSeenKey = 'whats_new_seen_version';

  Future<ThemeMode> themeMode() async {
    final String? value = await _dao.getString(themeModeKey);
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _dao.setString(themeModeKey, switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
  }

  Future<bool> onboardingComplete() {
    return _dao.getBool(onboardingKey);
  }

  Future<void> setOnboardingComplete(bool complete) {
    return _dao.setBool(onboardingKey, complete);
  }

  Future<String?> localeCode() => _dao.getString(localeKey);

  Future<void> setLocaleCode(String code) => _dao.setString(localeKey, code);

  Future<bool> notificationsEnabled() {
    return _dao.getBool(notificationsKey, fallback: true);
  }

  Future<void> setNotificationsEnabled(bool enabled) {
    return _dao.setBool(notificationsKey, enabled);
  }

  Future<int> reminderSnoozeMinutes() {
    return _dao.getInt(reminderSnoozeKey, fallback: 10);
  }

  Future<void> setReminderSnoozeMinutes(int minutes) {
    return _dao.setInt(reminderSnoozeKey, minutes);
  }

  Future<String?> reminderRingtone() => _dao.getString(reminderRingtoneKey);

  Future<void> setReminderRingtone(String? uri) async {
    if (uri == null || uri.isEmpty) {
      await _dao.remove(reminderRingtoneKey);
      return;
    }
    await _dao.setString(reminderRingtoneKey, uri);
  }

  Future<int> autoLockTimeoutMinutes() {
    return _dao.getInt(autoLockKey, fallback: 1);
  }

  Future<void> setAutoLockTimeoutMinutes(int minutes) {
    return _dao.setInt(autoLockKey, minutes);
  }

  Future<bool> biometricEnabled() {
    return _dao.getBool(appLockBiometricKey);
  }

  Future<void> setBiometricEnabled(bool enabled) {
    return _dao.setBool(appLockBiometricKey, enabled);
  }

  Future<bool> appLockEnabled() {
    return _dao.getBool(appLockEnabledKey);
  }

  Future<void> setAppLockEnabled(bool enabled) {
    return _dao.setBool(appLockEnabledKey, enabled);
  }

  Future<bool> screenshotProtection() {
    return _dao.getBool(screenshotProtectionKey);
  }

  Future<void> setScreenshotProtection(bool enabled) {
    return _dao.setBool(screenshotProtectionKey, enabled);
  }

  Future<bool> autoSyncEnabled() {
    return _dao.getBool(autoSyncKey);
  }

  Future<void> setAutoSyncEnabled(bool enabled) {
    return _dao.setBool(autoSyncKey, enabled);
  }

  Future<bool> wifiOnlySync() {
    return _dao.getBool(wifiOnlySyncKey, fallback: true);
  }

  Future<void> setWifiOnlySync(bool enabled) {
    return _dao.setBool(wifiOnlySyncKey, enabled);
  }

  Future<bool> syncOriginalPhotos() {
    return _dao.getBool(syncOriginalPhotosKey);
  }

  Future<void> setSyncOriginalPhotos(bool enabled) {
    return _dao.setBool(syncOriginalPhotosKey, enabled);
  }

  Future<bool> syncLockedNotes() {
    return _dao.getBool(syncLockedNotesKey);
  }

  Future<void> setSyncLockedNotes(bool enabled) {
    return _dao.setBool(syncLockedNotesKey, enabled);
  }

  Future<bool> searchHistoryEnabled() {
    return _dao.getBool(searchHistoryKey, fallback: true);
  }

  Future<void> setSearchHistoryEnabled(bool enabled) {
    return _dao.setBool(searchHistoryKey, enabled);
  }

  Future<String?> whatsNewSeenVersion() {
    return _dao.getString(whatsNewSeenKey);
  }

  Future<void> setWhatsNewSeenVersion(String version) {
    return _dao.setString(whatsNewSeenKey, version);
  }

  Future<NoteViewMode> noteViewMode() async {
    final String? value = await _dao.getString(noteViewModeKey);
    return NoteViewMode.fromStorage(value);
  }

  Future<void> setNoteViewMode(NoteViewMode mode) {
    return _dao.setString(noteViewModeKey, mode.storage);
  }

  Future<NoteSort> noteSort(String sceneKey) async {
    final String? value = await _dao.getString('$noteSortPrefix$sceneKey');
    return NoteSort.fromStorage(value);
  }

  Future<void> setNoteSort(String sceneKey, NoteSort sort) {
    return _dao.setString('$noteSortPrefix$sceneKey', sort.storage);
  }

  Future<bool> noteSortAscending(String sceneKey) {
    return _dao.getBool('$noteSortAscendingPrefix$sceneKey');
  }

  Future<void> setNoteSortAscending(String sceneKey, bool ascending) {
    return _dao.setBool('$noteSortAscendingPrefix$sceneKey', ascending);
  }
}
