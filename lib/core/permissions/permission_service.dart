import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../storage/error_log.dart';

/// Optional permissions requested by onboarding.
enum AppPermission { notifications, microphone, photos }

enum PermissionOutcome {
  granted,
  denied,
  permanentlyDenied,
  restricted,
  unavailable,
}

/// Thin, failure-tolerant wrapper around permission_handler.
///
/// Platform channels can be absent in tests, on desktop, or in preview builds;
/// callers receive [PermissionOutcome.unavailable] instead of an exception.
class PermissionService {
  const PermissionService();

  static Permission _permission(AppPermission permission) {
    return switch (permission) {
      AppPermission.notifications => Permission.notification,
      AppPermission.microphone => Permission.microphone,
      AppPermission.photos => Permission.photos,
    };
  }

  Future<PermissionOutcome> status(AppPermission permission) async {
    try {
      return _map(await _permission(permission).status);
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'permission_status');
      return PermissionOutcome.unavailable;
    }
  }

  Future<PermissionOutcome> request(AppPermission permission) async {
    try {
      final Permission target = _permission(permission);
      PermissionStatus current = await target.status;
      if (current.isGranted || current.isLimited) {
        return PermissionOutcome.granted;
      }
      if (current.isPermanentlyDenied) {
        return PermissionOutcome.permanentlyDenied;
      }
      if (current.isRestricted) {
        return PermissionOutcome.restricted;
      }
      current = await target.request();
      return _map(current);
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'permission_request');
      return PermissionOutcome.unavailable;
    }
  }

  Future<bool> openSettings() async {
    try {
      return await openAppSettings();
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'permission_open_settings');
      return false;
    }
  }

  PermissionOutcome _map(PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return PermissionOutcome.granted;
    }
    if (status.isPermanentlyDenied) {
      return PermissionOutcome.permanentlyDenied;
    }
    if (status.isRestricted) {
      return PermissionOutcome.restricted;
    }
    if (status.isDenied) {
      return PermissionOutcome.denied;
    }
    return PermissionOutcome.unavailable;
  }

  /// Human-readable platform note for diagnostics.
  String get platformNote => 'permissions on ${defaultTargetPlatform.name}';
}
