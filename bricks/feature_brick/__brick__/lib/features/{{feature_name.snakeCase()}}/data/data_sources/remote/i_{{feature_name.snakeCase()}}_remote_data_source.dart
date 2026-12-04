import '../../../../../core/generic/domain/entities/page.dart';
{{^use_params}}{{#include_update}}import '../../../domain/entities/{{feature_name.snakeCase()}}.dart';
{{/include_update}}{{/use_params}}{{#use_params}}import '../../../domain/params/{{feature_name.snakeCase()}}_params.dart';
{{/use_params}}import '../../models/{{feature_name.snakeCase()}}_model.dart';

abstract interface class I{{feature_name.pascalCase()}}RemoteDataSource {
  Future<PageResult<{{feature_name.pascalCase()}}Model>> get{{feature_plural.pascalCase()}}({
    required PageRequest page,
    required {{#use_params}}{{feature_name.pascalCase()}}Query{{/use_params}}{{^use_params}}String{{/use_params}} query,
  });

  Future<{{feature_name.pascalCase()}}Model> get{{feature_name.pascalCase()}}({required String id});{{#include_create}}

  Future<{{feature_name.pascalCase()}}Model> create{{feature_name.pascalCase()}}({{#use_params}}{required Create{{feature_name.pascalCase()}}Params params}{{/use_params}}{{^use_params}}{required String title}{{/use_params}});{{/include_create}}{{#include_update}}

  Future<{{feature_name.pascalCase()}}Model> update{{feature_name.pascalCase()}}({{#use_params}}{required Update{{feature_name.pascalCase()}}Params params}{{/use_params}}{{^use_params}}{required {{feature_name.pascalCase()}} item}{{/use_params}});{{/include_update}}{{#include_delete}}

  Future<void> delete{{feature_name.pascalCase()}}({required String id});{{/include_delete}}
}
