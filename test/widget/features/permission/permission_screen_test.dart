import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_all_template/app/router/app_router.dart';
import 'package:flutter_all_template/config/constants/paths/app_path.dart';
import 'package:flutter_all_template/features/home/presentation/views/screens/home_screen.dart';
import 'package:flutter_all_template/features/permission/domain/enums/app_permission.dart';
import 'package:flutter_all_template/features/permission/domain/enums/app_permission_status.dart';
import 'package:flutter_all_template/features/permission/domain/repositories/permission_repository.dart';
import 'package:flutter_all_template/features/permission/domain/repositories/permission_skip_repository.dart';
import 'package:flutter_all_template/features/permission/domain/usecases/check_permission_use_case.dart';
import 'package:flutter_all_template/features/permission/domain/usecases/is_permission_skipped_use_case.dart';
import 'package:flutter_all_template/features/permission/domain/usecases/mark_permission_skipped_use_case.dart';
import 'package:flutter_all_template/features/permission/domain/usecases/open_permission_settings_use_case.dart';
import 'package:flutter_all_template/features/permission/domain/usecases/request_permission_use_case.dart';
import 'package:flutter_all_template/features/permission/presentation/bloc/permission_bloc.dart';
import 'package:flutter_all_template/features/permission/presentation/views/screens/permission_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/test_app.dart';

class _MockPermissions extends Mock implements IPermissionRepository {}

class _MockSkips extends Mock implements IPermissionSkipRepository {}

void main() {
  late _MockPermissions permissions;
  late _MockSkips skips;
  late GetIt locator;

  setUpAll(() {
    loadTestTranslations();
    registerFallbackValue(AppPermission.camera);
  });

  setUp(() {
    permissions = _MockPermissions();
    skips = _MockSkips();
    when(
      () => skips.isSkipped(permission: any(named: 'permission')),
    ).thenReturn(false);
    when(
      () => permissions.check(permission: AppPermission.camera),
    ).thenAnswer((_) async => const Right(AppPermissionStatus.denied));
    locator = GetIt.asNewInstance()
      ..registerFactory<PermissionBloc>(
        () => PermissionBloc(
          check: CheckPermissionUseCase(repository: permissions),
          request: RequestPermissionUseCase(repository: permissions),
          openSettings: OpenPermissionSettingsUseCase(repository: permissions),
          isSkipped: IsPermissionSkippedUseCase(repository: skips),
          markSkipped: MarkPermissionSkippedUseCase(repository: skips),
        ),
      );
  });

  Future<AppRouter> pumpDeepLink(WidgetTester tester) async {
    final router = AppRouter();
    await tester.pumpWidget(
      routerApp(
        router.config(
          deepLinkBuilder: (_) =>
              DeepLink.path(AppPaths.permissionPath('camera')),
        ),
        locator: locator,
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('a denied request keeps the user on the permission screen', (
    tester,
  ) async {
    when(
      () => permissions.request(permission: AppPermission.camera),
    ).thenAnswer((_) async => const Right(AppPermissionStatus.denied));
    await pumpDeepLink(tester);

    await tester.tap(find.byKey(const Key('permission_continue_button')));
    await tester.pumpAndSettle();

    expect(find.byType(PermissionScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    verify(
      () => permissions.request(permission: AppPermission.camera),
    ).called(1);
  });

  testWidgets('a granted request on a deep link falls back to home', (
    tester,
  ) async {
    when(
      () => permissions.request(permission: AppPermission.camera),
    ).thenAnswer((_) async => const Right(AppPermissionStatus.granted));
    final router = await pumpDeepLink(tester);
    expect(router.canPop(), isFalse);

    await tester.tap(find.byKey(const Key('permission_continue_button')));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(PermissionScreen), findsNothing);
  });

  testWidgets('a granted request on a pushed screen pops back', (tester) async {
    when(
      () => permissions.request(permission: AppPermission.camera),
    ).thenAnswer((_) async => const Right(AppPermissionStatus.granted));
    final router = AppRouter();
    await tester.pumpWidget(routerApp(router.config(), locator: locator));
    await tester.pumpAndSettle();

    Object? result;
    unawaited(
      router
          .push<bool>(PermissionRoute(permission: 'camera'))
          .then((value) => result = value),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('permission_continue_button')));
    await tester.pumpAndSettle();

    expect(result, isTrue);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(PermissionScreen), findsNothing);
  });

  testWidgets('returning from settings re-checks and proceeds', (tester) async {
    await pumpDeepLink(tester);
    expect(find.byType(PermissionScreen), findsOneWidget);
    when(
      () => permissions.check(permission: AppPermission.camera),
    ).thenAnswer((_) async => const Right(AppPermissionStatus.granted));

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    verify(() => permissions.check(permission: AppPermission.camera)).called(2);
  });
}
