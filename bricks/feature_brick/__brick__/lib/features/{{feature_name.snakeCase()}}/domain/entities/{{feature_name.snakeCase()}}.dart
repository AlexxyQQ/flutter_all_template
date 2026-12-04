import 'package:freezed_annotation/freezed_annotation.dart';

part '{{feature_name.snakeCase()}}.freezed.dart';

@freezed
abstract class {{feature_name.pascalCase()}} with _${{feature_name.pascalCase()}} {
  const factory {{feature_name.pascalCase()}}({
    required String id,
    required String title,
    required DateTime updatedAt,
  }) = _{{feature_name.pascalCase()}};
}
