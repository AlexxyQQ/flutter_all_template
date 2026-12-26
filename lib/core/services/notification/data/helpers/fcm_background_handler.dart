import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../config/firebase/firebase_options.dart';
import '../../../logger/data/app_logger.dart';
import '../notification_preferences.dart';
import 'notification_display_helper.dart';

abstract final class FcmBackgroundHandler {
  @pragma('vm:entry-point')
  static Future<void> handle(RemoteMessage message) async {
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      if (options.appId.startsWith('YOUR_') ||
          options.projectId.startsWith('YOUR_')) {
        return;
      }
      await Firebase.initializeApp(options: options);

      final enabled =
          await SharedPreferencesAsync().getBool(
            NotificationPreferences.enabledKey,
          ) ??
          true;
      if (!enabled || message.notification != null) {
        return;
      }

      final display = NotificationDisplayHelper(
        awesome: AwesomeNotifications(),
        logger: AppLogger.service,
      );
      await display.initialize();
      await display.showRemoteMessage(message: message);
    } catch (e, s) {
      AppLogger.error(
        'Background message handling failed',
        error: e,
        stackTrace: s,
        name: 'FcmBackgroundHandler',
      );
    }
  }
}
