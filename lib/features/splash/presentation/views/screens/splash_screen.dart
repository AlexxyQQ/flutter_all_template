import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
// brick:if use_notifications
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

// brick:end
import '../../../../../app/router/app_router.gr.dart';
import '../../../../../config/constants/gen/assets.gen.dart';
import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/presentation_exports.dart';
// brick:if use_notifications
import '../../../../../core/services/notification/domain/notification_launch.dart';

// brick:end

@RoutePage()
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_navigate()));
  }

  Future<void> _navigate() async {
    if (!mounted) {
      return;
    }
    final router = context.router;
    final splash = RouteData.of(context);
    if (router.currentChild != splash) {
      router.removeRoute(splash);
      return;
    }
    // brick:if use_notifications
    final locator = context.read<GetIt?>();
    // brick:end
    await router.replaceAll([const HomeRoute()]);
    // brick:if use_notifications
    if (locator != null && locator.isRegistered<INotificationLaunch>()) {
      unawaited(locator<INotificationLaunch>().openPendingLaunchDestination());
    }
    // brick:end
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppContent(
        alignment: Alignment.center,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                identifier: 'splash_logo',
                image: true,
                label: LocaleKeys.features_splash_logoLabel.tr(),
                excludeSemantics: true,
                child: Image.asset(
                  Assets.images.logo.path,
                  key: const Key('splash_logo'),
                  width: 120,
                  height: 120,
                ),
              ),
              const SizedBox(height: 24),
              const ExcludeSemantics(
                child: CircularProgressIndicator(key: Key('splash_loader')),
              ),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  LocaleKeys.features_splash_loading.tr(),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
