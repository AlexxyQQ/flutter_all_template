import 'package:auto_route/auto_route.dart';
// brick:if use_firebase
import 'package:firebase_core/firebase_core.dart';
// brick:end

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/observers/route_observer.dart';
// brick:if use_firebase
import 'config/firebase/firebase_options.dart';
import 'core/services/analytics/data/firebase/firebase_analytics_setup.dart';
import 'core/services/logger/data/app_logger.dart';

// brick:end

Future<void> main() => Bootstrap.run(
  // brick:if use_firebase
  initializers: () async {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (options.appId.startsWith('YOUR_') ||
        options.projectId.startsWith('YOUR_')) {
      AppLogger.warning(
        'Skipping Firebase.initializeApp: placeholder config detected. '
        'Run flutterfire configure before shipping.',
        name: 'Bootstrap',
      );
      return;
    }
    await Firebase.initializeApp(options: options);
    await FirebaseAnalyticsSetup.configure();
  },
  // brick:end
  builder: (locator) => App(
    router: locator<RootStackRouter>(),
    navigatorObservers: () => [locator<AppRouteObserver>()],
  ),
);
