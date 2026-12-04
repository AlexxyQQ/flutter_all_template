import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/todo.dart';

part 'todo_model.freezed.dart';
part 'todo_model.g.dart';

@freezed
abstract class TodoModel with _$TodoModel {
  const TodoModel._();

  // Keep field names compatible with the API and stored records.
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory TodoModel({
    required String id,
    required String title,
    required DateTime updatedAt,
    @Default(false) bool isDone,
  }) = _TodoModel;

  factory TodoModel.fromJson(Map<String, dynamic> json) =>
      _$TodoModelFromJson(json);

  Todo toEntity() =>
      Todo(id: id, title: title, updatedAt: updatedAt, isDone: isDone);
}
