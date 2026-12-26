import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../config/constants/locales/app_locales.dart';
import '../config/env/app_env.dart';
import '../core/error/guard_error_hook.dart';
import '../core/services/analytics/domain/analytics_service.dart';
import '../core/services/analytics/presentation/analytics_lifecycle_observer.dart';
import '../core/services/logger/data/app_logger.dart';
import '../core/services/logger/data/logger_service.dart';
// brick:if use_notifications
import '../core/services/notification/data/notification_service.dart';
// brick:end
import '../core/session/session.dart';
import '../features/app_settings/domain/usecases/get_app_preferences_use_case.dart';
import 'di/service_locator.dart';
import 'error/app_error_reporter.dart';
import 'error/startup_error_app.dart';
import 'observers/app_bloc_observer.dart';

abstract final class Bootstrap {
  static const Duration _analyticsInitTimeout = Duration(seconds: 3);
  static const Duration _notificationInitTimeout = Duration(seconds: 5);

  static Future<void> run({
    required FutureOr<Widget> Function(GetIt locator) builder,
    Future<void> Function()? initializers,
    ILoggerService? logger,
  }) async {
    final locator = GetIt.asNewInstance();
    final appLogger = logger ?? LoggerService.platformDefault();
    final errors = AppErrorReporter(
      logger: appLogger,
      analytics: () => locator.isRegistered<IAnalyticsService>()
          ? locator<IAnalyticsService>()
          : null,
    );
    await runZonedGuarded(
      () async {
        WidgetsFlutterBinding.ensureInitialized();
        errors.install();
        Bloc.observer = const AppBlocObserver();
        try {
          AppEnv.validate();

          await EasyLocalization.ensureInitialized();

          await initializers?.call();

          await configureInjection(locator: locator);
          final session = locator<ISessionManager>();
          await session.restore();

          final analytics = locator<IAnalyticsService>();
          try {
            await analytics.initialize().timeout(_analyticsInitTimeout);
          } catch (error, stackTrace) {
            AppLogger.error(
              'Analytics initialization failed or timed out',
              error: error,
              stackTrace: stackTrace,
              name: 'Bootstrap',
            );
          }
          locator<AnalyticsLifecycleObserver>().install();
          session.registerLogoutHook(hook: analytics.clearIdentity);
          if (session.status == SessionStatus.unauthenticated) {
            try {
              await analytics.clearIdentity().timeout(_analyticsInitTimeout);
            } catch (error, stackTrace) {
              AppLogger.error(
                'Analytics identity reset failed or timed out',
                error: error,
                stackTrace: stackTrace,
                name: 'Bootstrap',
              );
            }
          }
          // brick:if use_notifications
          try {
            await locator<NotificationService>().initialize().timeout(
              _notificationInitTimeout,
            );
          } catch (error, stackTrace) {
            AppLogger.error(
              'NotificationService initialization failed',
              error: error,
              stackTrace: stackTrace,
              name: 'Bootstrap',
            );
          }
          // brick:end

          final startLocale = AppLocales.resolveStart(
            savedTag: locator<GetAppPreferencesUseCase>()().localeTag,
            deviceLocale: PlatformDispatcher.instance.locale,
          );

          runApp(
            EasyLocalization(
              supportedLocales: AppLocales.appLocales,
              // ignore: avoid_hardcoded_strings_in_widgets
              path: 'assets/translations',
              fallbackLocale: AppLocales.fallback,
              startLocale: startLocale,
              saveLocale: false,
              useFallbackTranslations: true,
              child: RepositoryProvider<GetIt>.value(
                value: locator,
                child: await builder(locator),
              ),
            ),
          );
        } catch (error, stackTrace) {
          errors.onZoneError(error, stackTrace);
          runApp(const StartupErrorApp());
        }
      },
      errors.onZoneError,
      zoneValues: {AppLogger: appLogger, GuardErrorHook: errors.onGuardError},
    );
  }
}
