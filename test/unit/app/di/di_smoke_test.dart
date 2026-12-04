import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_all_template/app/di/service_locator.dart';
import 'package:flutter_all_template/core/network/api_client.dart';
import 'package:flutter_all_template/core/services/analytics/domain/analytics_service.dart';
import 'package:flutter_all_template/core/session/session.dart';
import 'package:flutter_all_template/core/storage/encrypted_hive_store.dart';
import 'package:flutter_all_template/core/storage/key_value_stores.dart';
import 'package:flutter_all_template/features/app_settings/presentation/bloc/locale_cubit.dart';
import 'package:flutter_all_template/features/example/domain/repositories/todo_repository.dart';
import 'package:flutter_all_template/features/example/domain/usecases/create_todo_use_case.dart';
import 'package:flutter_all_template/features/example/domain/usecases/delete_todo_use_case.dart';
import 'package:flutter_all_template/features/example/domain/usecases/get_todos_use_case.dart';
import 'package:flutter_all_template/features/example/domain/usecases/update_todo_use_case.dart';
import 'package:flutter_all_template/features/example/presentation/bloc/todo_list_bloc.dart';
// brick:if use_permissions
import 'package:flutter_all_template/features/permission/domain/repositories/permission_repository.dart';
import 'package:flutter_all_template/features/permission/presentation/bloc/permission_bloc.dart';
import 'package:flutter_all_template/features/permission/presentation/routes/permission_gate.dart';
// brick:end
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Guards against the class of bug where a repository/service is annotated
/// incorrectly (or not at all) and only fails at runtime when first resolved.
void main() {
  final locator = GetIt.asNewInstance();

  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await configureInjection(locator: locator);
  });

  tearDownAll(() => locator.reset());

  test('core infrastructure resolves', () {
    expect(locator<IApiClient>(), isNotNull);
    expect(locator<ISecureStore>(), isNotNull);
    expect(locator<IPreferencesStore>(), isNotNull);
    expect(locator<EncryptedHiveStore>(), isNotNull);
    expect(locator<IAnalyticsService>(), isNotNull);
    expect(locator<ITokenStore>(), isNotNull);
    expect(locator<ISessionManager>(), isNotNull);
  });

  test('features resolve through their interfaces', () {
    expect(locator<ITodoRepository>(), isNotNull);
    expect(locator<GetTodosUseCase>(), isNotNull);
    expect(locator<CreateTodoUseCase>(), isNotNull);
    expect(locator<UpdateTodoUseCase>(), isNotNull);
    expect(locator<DeleteTodoUseCase>(), isNotNull);
    expect(locator<TodoListBloc>(), isNotNull);
  });

  // brick:if use_permissions
  test('permission module resolves', () {
    expect(locator<IPermissionRepository>(), isNotNull);
    expect(locator<PermissionGate>(), isNotNull);
    expect(locator<PermissionBloc>(), isNotNull);
  });
  // brick:end

  test('presentation roots resolve', () {
    expect(locator<RootStackRouter>(), isNotNull);
    final locale = locator<LocaleCubit>(param1: const Locale('en', 'GB'));
    addTearDown(locale.close);
    expect(locale.state.currentLocale, const Locale('en', 'GB'));
  });
}
