import 'package:auto_route/auto_route.dart';
import 'package:flutter_all_template/app/router/app_router.dart';
import 'package:flutter_all_template/config/constants/paths/app_path.dart';
import 'package:flutter_all_template/core/services/navigation/presentation/navigation_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppRouter router;
  late NavigationService navigation;

  setUp(() {
    router = AppRouter();
    navigation = NavigationService(router: router);
  });

  test('opens an app path', () async {
    await navigation.navigateToPath(path: AppPaths.home);

    expect(router.topRoute.name, HomeRoute.name);
  });

  test('navigating to the same path reuses its stack entry', () async {
    await navigation.navigateToPath(path: AppPaths.home);
    await navigation.navigateToPath(path: AppPaths.home);

    expect(router.stack, hasLength(1));
    expect(router.topRoute.name, HomeRoute.name);
  });

  group('unmounted router', () {
    late _MockRouter mock;
    late NavigationService guarded;

    setUp(() {
      mock = _MockRouter();
      guarded = NavigationService(router: mock);
    });

    test('a failed navigation is rethrown and buffered', () async {
      when(() => mock.navigatePath(any(), onFailure: any(named: 'onFailure')))
          .thenThrow(StateError('not mounted'));

      await expectLater(
        guarded.navigateToPath(path: AppPaths.home),
        throwsStateError,
      );

      expect(guarded.hasPendingPath, isTrue);
    });

    test('openPendingPath retries the buffered path once', () async {
      var mounted = false;
      when(() => mock.navigatePath(any(), onFailure: any(named: 'onFailure')))
          .thenAnswer((_) async {
            if (!mounted) {
              throw StateError('not mounted');
            }
          });
      await expectLater(
        guarded.navigateToPath(path: AppPaths.home),
        throwsStateError,
      );

      mounted = true;
      await guarded.openPendingPath();
      await guarded.openPendingPath();

      expect(guarded.hasPendingPath, isFalse);
      verify(
        () => mock.navigatePath(
          AppPaths.home,
          onFailure: any(named: 'onFailure'),
        ),
      ).called(2);
    });
  });
}

class _MockRouter extends Mock implements RootStackRouter {}
