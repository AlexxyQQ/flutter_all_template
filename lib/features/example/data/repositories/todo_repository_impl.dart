import 'package:injectable/injectable.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/generic/data/async_lock.dart';
import '../../../../core/generic/domain/entities/page.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../domain/entities/todo.dart';
import '../../domain/params/todo_params.dart';
import '../../domain/repositories/todo_repository.dart';
import '../data_sources/local/todo_local_data_source.dart';
import '../data_sources/remote/todo_remote_data_source.dart';
import '../models/todo_model.dart';

@LazySingleton(as: ITodoRepository)
class TodoRepositoryImpl implements ITodoRepository {
  TodoRepositoryImpl({
    required ITodoRemoteDataSource remote,
    required ITodoLocalDataSource local,
  }) : _remote = remote,
       _local = local;

  static const String _logName = 'TodoRepository';

  final ITodoRemoteDataSource _remote;
  final ITodoLocalDataSource _local;
  final AsyncLock _cacheLock = AsyncLock();
  int _cacheGeneration = 0;

  @override
  ResultFuture<PageResult<Todo>> getTodos({
    required PageRequest page,
    TodoQuery query = const TodoQuery(),
  }) => guard(() async {
    try {
      final generation = _cacheGeneration;
      final result = await _remote.getTodos(page: page, query: query);
      if (page.isFirst) {
        await _bestEffort(
          () => _cacheLock.synchronized(() async {
            if (generation == _cacheGeneration) {
              await _local.saveFirstPage(
                query: query,
                limit: page.limit,
                result: result,
              );
            }
          }),
        );
      }
      return result.map((model) => model.toEntity());
    } on AppException catch (e) {
      if (!page.isFirst || !_isOffline(e)) {
        rethrow;
      }
      final cached = await _readCache(query: query, limit: page.limit);
      if (cached == null) {
        rethrow;
      }
      return cached.map((model) => model.toEntity());
    }
  });

  @override
  ResultFuture<Todo> createTodo({required CreateTodoParams params}) =>
      guard(() async {
        final model = await _remote.createTodo(params: params);
        await _invalidateCache();
        return model.toEntity();
      });

  @override
  ResultFuture<Todo> updateTodo({required UpdateTodoParams params}) =>
      guard(() async {
        final model = await _remote.updateTodo(params: params);
        await _invalidateCache();
        return model.toEntity();
      });

  @override
  ResultFuture<void> deleteTodo({required String id}) => guard(() async {
    await _remote.deleteTodo(id: id);
    await _invalidateCache();
  });

  Future<void> _invalidateCache() {
    _cacheGeneration++;
    return _bestEffort(() => _cacheLock.synchronized(_local.clear));
  }

  static bool _isOffline(AppException e) =>
      e is NetworkException || e is RequestTimeoutException;

  Future<PageResult<TodoModel>?> _readCache({
    required TodoQuery query,
    required int limit,
  }) async {
    try {
      return await _cacheLock.synchronized(
        () => _local.getFirstPage(query: query, limit: limit),
      );
    } on Object catch (e, s) {
      _logCacheFailure(e, s);
      return null;
    }
  }

  static Future<void> _bestEffort(Future<void> Function() write) async {
    try {
      await write();
    } on Object catch (e, s) {
      _logCacheFailure(e, s);
    }
  }

  static void _logCacheFailure(Object error, StackTrace stackTrace) =>
      AppLogger.warning(
        'To-do cache unavailable',
        error: error,
        stackTrace: stackTrace,
        name: _logName,
      );
}
