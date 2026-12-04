import 'package:auto_route/auto_route.dart';
{{#use_firebase}}
import 'package:firebase_core/firebase_core.dart';
{{/use_firebase}}

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/observers/route_observer.dart';
{{#use_firebase}}
import 'config/firebase/firebase_options.dart';
{{/use_firebase}}
{{#use_firebase}}
import 'core/services/analytics/data/firebase/firebase_analytics_setup.dart';
{{/use_firebase}}

Future<void> main() => Bootstrap.run(
{{#use_firebase}}
  initializers: () async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await FirebaseAnalyticsSetup.configure();
  },
{{/use_firebase}}
  builder: (locator) => App(
    router: locator<RootStackRouter>(),
    navigatorObservers: () => [locator<AppRouteObserver>()],
  ),
);
