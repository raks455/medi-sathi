import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../widgets/info_widgets.dart';

/// App updates from Google Play.
///
/// Uses Play's in-app updates, which only work when the app was installed
/// from Google Play. In every other case (debug builds, an APK installed by
/// hand) the user is sent to the app's Play Store page instead.
///
/// The package name is read from the installed app, so it never has to be
/// written here and stays right if the app ID changes.
class AppUpdates {
  AppUpdates._();

  static bool _checkedThisLaunch = false;

  /// Checks quietly once per app launch. When Play has a newer version it
  /// downloads in the background while the app is used, then asks the user
  /// to restart. Errors are ignored: the user can still check from the menu.
  static Future<void> checkOnLaunch(BuildContext context) async {
    if (_checkedThisLaunch || !_isAndroid || kDebugMode) return;
    _checkedThisLaunch = true;
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (!context.mounted) return;

      // An update that was downloaded earlier but never installed.
      if (info.installStatus == InstallStatus.downloaded) {
        _offerRestart(context);
        return;
      }
      if (info.updateAvailability != UpdateAvailability.updateAvailable) {
        return;
      }
      // Priority 4-5 (set when uploading in Play Console) means the old
      // version should not be used any more: update before continuing.
      if (info.updatePriority >= 4 && info.immediateUpdateAllowed) {
        await InAppUpdate.performImmediateUpdate();
      } else if (info.flexibleUpdateAllowed) {
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result == AppUpdateResult.success && context.mounted) {
          _offerRestart(context);
        }
      }
    } catch (_) {
      // Not installed from Google Play, offline, or Play is unavailable.
    }
  }

  /// "Check for updates" in the menu: always tells the user the outcome.
  static Future<void> checkManually(BuildContext context) async {
    if (!_isAndroid) {
      showInfoSnack(context, 'Updates come from your app store.'.tr);
      return;
    }
    showInfoSnack(context, 'Checking for updates…'.tr);

    final AppUpdateInfo info;
    try {
      info = await InAppUpdate.checkForUpdate();
    } catch (_) {
      // Play can't check this install (e.g. it wasn't installed from Play):
      // let the Play Store page show whether there is a newer version.
      if (context.mounted) await _openStoreOrTell(context);
      return;
    }
    if (!context.mounted) return;

    if (info.installStatus == InstallStatus.downloaded) {
      _offerRestart(context);
      return;
    }
    if (info.updateAvailability == UpdateAvailability.updateNotAvailable) {
      final version = (await PackageInfo.fromPlatform()).version;
      if (context.mounted) {
        showInfoSnack(context,
            'MediSathi is up to date (version {version}).'
                .trArgs({'version': version}));
      }
      return;
    }
    if (info.updateAvailability ==
        UpdateAvailability.developerTriggeredUpdateInProgress) {
      showInfoSnack(context, 'An update is already being installed.'.tr);
      return;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    try {
      if (info.immediateUpdateAllowed) {
        await InAppUpdate.performImmediateUpdate();
        return;
      }
    } catch (_) {
      // Fall through to the Play Store page.
    }
    if (context.mounted) await _openStoreOrTell(context);
  }

  /// Opens MediSathi's page in the Play Store app, or on the web when the
  /// Play Store app is missing. Returns false when neither could be opened.
  static Future<bool> openStorePage() async {
    final id = (await PackageInfo.fromPlatform()).packageName;
    for (final uri in [
      Uri.parse('market://details?id=$id'),
      Uri.parse('https://play.google.com/store/apps/details?id=$id'),
    ]) {
      try {
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          return true;
        }
      } catch (_) {
        // Try the next one.
      }
    }
    return false;
  }

  static Future<void> _openStoreOrTell(BuildContext context) async {
    final opened = await openStorePage();
    if (!opened && context.mounted) {
      showInfoSnack(context, 'Could not open the Play Store.'.tr, error: true);
    }
  }

  static void _offerRestart(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('A new version of MediSathi is ready.'.tr),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(days: 1), // stays until the user acts
        showCloseIcon: true,
        action: SnackBarAction(
          label: 'Restart'.tr,
          onPressed: () => InAppUpdate.completeFlexibleUpdate().catchError((_) {}),
        ),
      ));
  }

  static bool get _isAndroid => !kIsWeb && Platform.isAndroid;
}
