import 'package:equatable/equatable.dart';

import '../entities/todo.dart';

final class CreateTodoParams extends Equatable {
  const CreateTodoParams({required this.title});

  final String title;

  @override
  List<Object?> get props => [title];
}

final class UpdateTodoParams extends Equatable {
  const UpdateTodoParams({required this.id, this.title, this.isDone});

  final String id;
  final String? title;
  final bool? isDone;

  @override
  List<Object?> get props => [id, title, isDone];
}

final class TodoQuery extends Equatable {
  const TodoQuery({this.search = '', this.onlyOpen = false});

  final String search;

  final bool onlyOpen;

  TodoQuery copyWith({String? search, bool? onlyOpen}) => TodoQuery(
    search: search ?? this.search,
    onlyOpen: onlyOpen ?? this.onlyOpen,
  );

  bool matches(Todo todo) {
    if (onlyOpen && todo.isDone) {
      return false;
    }
    final needle = search.trim().toLowerCase();
    return needle.isEmpty || todo.title.toLowerCase().contains(needle);
  }

  @override
  List<Object?> get props => [search, onlyOpen];
}
