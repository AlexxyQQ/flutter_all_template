import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/{{feature_name.snakeCase()}}.dart';

part '{{feature_name.snakeCase()}}_model.freezed.dart';
part '{{feature_name.snakeCase()}}_model.g.dart';

@freezed
abstract class {{feature_name.pascalCase()}}Model with _${{feature_name.pascalCase()}}Model {
  const {{feature_name.pascalCase()}}Model._();

  // Keep field names compatible with the API and stored records.
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory {{feature_name.pascalCase()}}Model({
    required String id,
    required String title,
    required DateTime updatedAt,
  }) = _{{feature_name.pascalCase()}}Model;

  factory {{feature_name.pascalCase()}}Model.fromJson(Map<String, dynamic> json) =>
      _${{feature_name.pascalCase()}}ModelFromJson(json);

  {{feature_name.pascalCase()}} toEntity() =>
      {{feature_name.pascalCase()}}(id: id, title: title, updatedAt: updatedAt);
}
