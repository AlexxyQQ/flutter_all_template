import 'package:mason/mason.dart';

void run(HookContext context) {
  final vars = context.vars;
  final name = (vars['feature_name'] as String).trim();
  final snake = name.snakeCase;

  if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(snake)) {
    _fail(
      context,
      'feature_name "$name" must start with a letter and contain only '
      'letters, digits, "_" or "-".',
    );
  }

  final given = (vars['feature_plural'] as String?)?.trim() ?? '';
  final plural = (given.isEmpty ? _pluralize(snake) : given.snakeCase);
  if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(plural)) {
    _fail(context, 'feature_plural "$given" is not a valid name.');
  }
  if (plural.pascalCase == name.pascalCase) {
    _fail(
      context,
      'The plural of "$name" is identical to the singular, so '
      'get${name.pascalCase}() and get${plural.pascalCase}() would clash. '
      'Pass a different feature_plural (e.g. "${snake}_list").',
    );
  }

  final apiPath =
      _path(context, 'api_path', vars['api_path'], plural).substring(1);
  final routePath = _path(context, 'route_path', vars['route_path'], plural);

  final create = vars['include_create'] == true;
  final update = vars['include_update'] == true;
  final delete = vars['include_delete'] == true;
  final search = vars['include_search'] == true;
  final mutations = [
    if (create) 'create',
    if (update) 'update',
    if (delete) 'delete',
  ];

  final root = 'lib/features/$snake';
  final widgets = '$root/presentation/views/widgets/${snake}_list';
  String ifOn(bool on, String path) => on ? path : '';

  context.vars = {
    ...vars,
    'feature_plural': plural,
    'api_path': apiPath,
    'route_path': routePath,
    'has_mutations': mutations.isNotEmpty,
    'mutations_label': mutations.join('/'),
    'params_path': ifOn(
      vars['use_params'] == true,
      '$root/domain/params/${snake}_params.dart',
    ),
    'create_params_path': ifOn(
      vars['use_params'] == true && create,
      '$root/domain/params/create_${snake}_params.dart',
    ),
    'update_params_path': ifOn(
      vars['use_params'] == true && update,
      '$root/domain/params/update_${snake}_params.dart',
    ),
    'query_path': ifOn(
      vars['use_params'] == true,
      '$root/domain/params/${snake}_query.dart',
    ),
    'local_interface_path': ifOn(
      vars['use_local_datasource'] == true,
      '$root/data/data_sources/local/i_${snake}_local_data_source.dart',
    ),
    'local_path': ifOn(
      vars['use_local_datasource'] == true,
      '$root/data/data_sources/local/${snake}_local_data_source.dart',
    ),
    'create_use_case_path': ifOn(
      create,
      '$root/domain/usecases/create_${snake}_use_case.dart',
    ),
    'update_use_case_path': ifOn(
      update,
      '$root/domain/usecases/update_${snake}_use_case.dart',
    ),
    'delete_use_case_path': ifOn(
      delete,
      '$root/domain/usecases/delete_${snake}_use_case.dart',
    ),
    'test_path': ifOn(
      vars['generate_tests'] == true,
      'test/widget/features/$snake/${snake}_flow_test.dart',
    ),
    'add_dialog_path': ifOn(create, '$widgets/add_${snake}_dialog.dart'),
    'search_field_path': ifOn(search, '$widgets/${snake}_search_field.dart'),
  };
}

Never _fail(HookContext context, String message) {
  context.logger.err(message);
  throw ArgumentError(message);
}

String _pluralize(String snake) {
  final words = snake.split('_');
  final last = words.removeLast();
  final String plural;
  if (RegExp(r'[^aeiou]y$').hasMatch(last)) {
    plural = '${last.substring(0, last.length - 1)}ies';
  } else if (RegExp(r'(s|x|z|ch|sh)$').hasMatch(last)) {
    plural = '${last}es';
  } else {
    plural = '${last}s';
  }
  return [...words, plural].join('_');
}

String _path(HookContext context, String key, Object? raw, String plural) {
  var value = (raw as String?)?.trim() ?? '';
  if (value.isEmpty) {
    return '/${plural.paramCase}';
  }
  if (!value.startsWith('/')) {
    value = '/$value';
  }
  while (value.length > 1 && value.endsWith('/')) {
    value = value.substring(0, value.length - 1);
  }
  if (!RegExp(r'^/[A-Za-z0-9_/-]+$').hasMatch(value)) {
    _fail(
      context,
      '$key "$value" may only contain letters, digits, "_", "-" and "/".',
    );
  }
  if (key == 'api_path' && (value == '/' || value.contains('//'))) {
    _fail(
      context,
      '$key "$value" must not be "/" or contain "//".',
    );
  }
  return value;
}
