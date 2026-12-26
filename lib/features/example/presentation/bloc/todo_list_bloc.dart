import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/generic/presentation/bloc/paged_list_bloc.dart';
import '../../../../core/services/analytics/domain/analytics_service.dart';
import '../../domain/entities/todo.dart';
import '../../domain/params/todo_params.dart';
import '../../domain/usecases/create_todo_use_case.dart';
import '../../domain/usecases/delete_todo_use_case.dart';
import '../../domain/usecases/get_todos_use_case.dart';
import '../../domain/usecases/update_todo_use_case.dart';

part 'todo_list_event.dart';

typedef TodoListState = PagedState<Todo, TodoQuery>;

@injectable
class TodoListBloc extends PagedListBloc<Todo, TodoQuery> {
  TodoListBloc({
    required GetTodosUseCase getTodos,
    required CreateTodoUseCase createTodo,
    required UpdateTodoUseCase updateTodo,
    required DeleteTodoUseCase deleteTodo,
    required IAnalyticsService analytics,
    @ignoreParam super.queryDebounce,
  }) : _createTodo = createTodo,
       _updateTodo = updateTodo,
       _deleteTodo = deleteTodo,
       _analytics = analytics,
       super(
         initialQuery: const TodoQuery(),
         fetchPage: (page, query) => getTodos(page: page, query: query),
       ) {
    on<TodoMutation>(_onMutation, transformer: sequential());
  }

  final CreateTodoUseCase _createTodo;
  final UpdateTodoUseCase _updateTodo;
  final DeleteTodoUseCase _deleteTodo;
  final IAnalyticsService _analytics;

  @override
  Object? onLoadStarted({required PagedListEvent event}) => switch (event) {
    PagedListQueryChanged<TodoQuery>(:final query) => _analytics.trackAction(
      name: 'todo_search',
      parameters: {
        'query_length': query.search.trim().length,
        'only_open': query.onlyOpen,
      },
    ),
    PagedListRefreshed() => _analytics.trackAction(name: 'todo_refresh'),
    PagedListStarted() => _analytics.trackAction(name: 'todo_load'),
    PagedListNextPageRequested() => _analytics.trackAction(
      name: 'todo_load_more',
    ),
    _ => null,
  };

  @override
  void onLoadFailed({required Failure failure, Object? token}) =>
      _analytics.trackError(
        source: 'todo_list_load',
        error: failure,
        correlationId: token as String?,
      );

  @override
  Object? itemId({required Todo item}) => item.id;

  Future<void> _onMutation(TodoMutation event, Emitter<TodoListState> emit) =>
      serialized(
        () => switch (event) {
          TodoCreated() => _create(event, emit),
          TodoToggled() => _toggle(event, emit),
          TodoDeleted() => _delete(event, emit),
        },
      );

  Future<void> _create(TodoCreated event, Emitter<TodoListState> emit) async {
    final correlationId = _analytics.trackAction(
      name: 'todo_create',
      parameters: {'title_length': event.title.trim().length},
    );
    emit(state.copyWith(failure: () => null));
    final query = state.query;
    final result = await _createTodo(
      params: CreateTodoParams(title: event.title),
    );
    emit(
      result.fold(
        (failure) => _failed(
          source: 'todo_create',
          failure: failure,
          correlationId: correlationId,
        ),
        (todo) {
          final visible =
              query == state.query &&
              query.matches(todo) &&
              !state.items.any((t) => t.id == todo.id);
          return state.copyWith(
            items: visible ? [todo, ...state.items] : null,
            failure: () => null,
          );
        },
      ),
    );
  }

  Future<void> _toggle(TodoToggled event, Emitter<TodoListState> emit) async {
    final original = state.items.firstWhere(
      (t) => t.id == event.todo.id,
      orElse: () => event.todo,
    );
    final toggled = original.copyWith(isDone: !original.isDone);
    final correlationId = _analytics.trackAction(
      name: 'todo_toggle',
      parameters: {'is_done': toggled.isDone},
    );
    final query = state.query;
    final originalIndex = state.items.indexWhere((t) => t.id == original.id);
    emit(
      state.copyWith(
        items: _place(toggled, query: query),
        failure: () => null,
      ),
    );

    final result = await _updateTodo(
      params: UpdateTodoParams(id: original.id, isDone: toggled.isDone),
    );
    emit(
      result.fold(
        (failure) => _failed(
          source: 'todo_toggle',
          failure: failure,
          correlationId: correlationId,
          items: _place(original, query: query, restoreAt: originalIndex),
        ),
        (saved) => state.copyWith(items: _place(saved, query: query)),
      ),
    );
  }

  Future<void> _delete(TodoDeleted event, Emitter<TodoListState> emit) async {
    final correlationId = _analytics.trackAction(name: 'todo_delete');
    emit(state.copyWith(failure: () => null));
    final result = await _deleteTodo(id: event.id);
    emit(
      result.fold(
        (failure) => _failed(
          source: 'todo_delete',
          failure: failure,
          correlationId: correlationId,
        ),
        (_) => state.copyWith(
          items: state.items.where((t) => t.id != event.id).toList(),
          failure: () => null,
        ),
      ),
    );
  }

  TodoListState _failed({
    required String source,
    required Failure failure,
    required String correlationId,
    List<Todo>? items,
  }) {
    _analytics.trackError(
      source: source,
      error: failure,
      correlationId: correlationId,
    );
    return state.copyWith(items: items, failure: () => failure);
  }

  List<Todo> _place(Todo todo, {required TodoQuery query, int? restoreAt}) {
    final items = state.items;
    if (query != state.query) {
      return items;
    }
    final present = items.any((t) => t.id == todo.id);
    if (!query.matches(todo)) {
      return present ? items.where((t) => t.id != todo.id).toList() : items;
    }
    if (present) {
      return [for (final t in items) t.id == todo.id ? todo : t];
    }
    if (restoreAt == null || restoreAt < 0) {
      return items;
    }
    return [...items]..insert(restoreAt.clamp(0, items.length), todo);
  }
}
