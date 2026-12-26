import 'dart:convert';
import 'dart:io';

import 'package:mason/mason.dart';

abstract final class FeatureBrickPaths {
  static const apiPathsFile = 'lib/config/constants/api/api_paths.dart';
  static const routerFile = 'lib/app/router/app_router.dart';
  static const translationFiles = [
    'assets/translations/en-GB.json',
  ];
  static const testHelper = 'test/widget/helpers/test_app.dart';
}

Future<void> run(HookContext context) async {
  final vars = context.vars;
  final name = vars['feature_name'] as String;
  final useParams = vars['use_params'] == true;
  final includeCreate = vars['include_create'] == true;
  final generateTests = vars['generate_tests'] == true;

  final snake = name.snakeCase;
  final pascal = name.pascalCase;
  final plural = vars['feature_plural'] as String;
  final pathConstant = plural.camelCase;
  final pathValue = vars['api_path'] as String;
  final featureDir = 'lib/features/$snake';
  final testDir = 'test/widget/features/$snake';
  final testFile = '$testDir/${snake}_flow_test.dart';

  final progress = context.logger.progress('Configuring $featureDir');
  final addedPath =
      vars['register_api_path'] == true && _addApiPath(pathConstant, pathValue);
  final addedRoute = vars['register_route'] == true && _addRoute(snake, pascal);
  final translated = [
    if (vars['add_translations'] == true)
      for (final file in FeatureBrickPaths.translationFiles)
        _addTranslations(file, snake, name, plural, includeCreate),
  ];
  final testPatched = !generateTests || _fixTestPackage(testFile, snake);
  if (vars['format_code'] == true) {
    final targets = [
      featureDir,
      if (generateTests) testDir,
    ];
    final formatted = await Process.run(
      Platform.resolvedExecutable,
      ['format', ...targets],
    );
    if (formatted.exitCode != 0) {
      progress.fail('dart format failed');
      throw ProcessException(
        Platform.resolvedExecutable,
        ['format', ...targets],
        '${formatted.stdout}\n${formatted.stderr}',
        formatted.exitCode,
      );
    }
  }
  progress.complete('Generated $featureDir');

  final log = context.logger;
  final keys = includeCreate ? '{title, add, hint}' : '{title}';
  log.info('');
  if (vars['register_api_path'] == true) {
    log.info(
      addedPath
          ? 'Added ApiPaths.$pathConstant = $pathValue to ${FeatureBrickPaths.apiPathsFile}.'
          : 'Add to ${FeatureBrickPaths.apiPathsFile} (inside ApiPaths):\n'
              "  static const String $pathConstant = '$pathValue';",
    );
  } else {
    log.info(
      'Add to ${FeatureBrickPaths.apiPathsFile} (inside ApiPaths):\n'
      "  static const String $pathConstant = '$pathValue';",
    );
  }
  if (vars['register_route'] == true && addedRoute) {
    log.info(
        'Registered ${pascal}Routes.route in ${FeatureBrickPaths.routerFile}.');
  } else {
    log.info(
      'Register the route by hand in ${FeatureBrickPaths.routerFile}:\n'
      "  import '../../features/$snake/presentation/routes/"
      "${snake}_routes.dart';\n"
      '  and add ${pascal}Routes.route, to the routes list.',
    );
  }
  if (vars['add_translations'] == true) {
    for (var i = 0; i < FeatureBrickPaths.translationFiles.length; i++) {
      log.info(
        translated[i]
            ? 'Added features.$snake.* keys to ${FeatureBrickPaths.translationFiles[i]}.'
            : 'Add features.$snake $keys to '
                '${FeatureBrickPaths.translationFiles[i]} by hand.',
      );
    }
  } else {
    log.info(
        'Add features.$snake $keys to every file in assets/translations/.');
  }
  log.info('Translate features.$snake $keys in '
      'assets/translations/ne-NP.json.');
  if (!testPatched) {
    log.warn(
      'No package name found in pubspec.yaml: in $testFile replace '
      '"package:__package__/" with your package name.',
    );
  }
  if (generateTests && !File(FeatureBrickPaths.testHelper).existsSync()) {
    log.warn(
        '${FeatureBrickPaths.testHelper} not found: the generated widget test needs it.');
  }
  final usecases = [
    'list',
    if (includeCreate) 'create',
    if (vars['include_update'] == true) 'update',
    if (vars['include_delete'] == true) 'delete',
  ];
  log
    ..info('')
    ..info('Next steps:')
    ..info('  1. Add your fields to $pascal, ${pascal}Model'
        '${useParams ? ' and the params in domain/params/' : ''}.')
    ..info('  2. dart run build_runner build --delete-conflicting-outputs')
    ..info('     (generates the JSON code, registers the data sources,')
    ..info('     ${pascal}RepositoryImpl, the ${usecases.join('/')} use cases '
        'and ${pascal}ListBloc')
    ..info('     with injectable, and the auto_route routes).')
    ..info('  3. dart run easy_localization:generate -S assets/translations '
        '-s en-GB.json -f keys -O lib/config/constants/gen -o locale_keys.g.dart')
    ..info('     (generates the LocaleKeys the new screen uses).')
    ..info('  4. Adapt the API contract documented in '
        '${snake}_remote_data_source.dart to your backend.')
    ..info(
        '  5. Open the page with context.router.push(const ${pascal}Route())')
    ..info('     (or add a button for it on the home screen).')
    ..info('');
}

bool _addApiPath(String constant, String value) {
  final file = File(FeatureBrickPaths.apiPathsFile);
  if (!file.existsSync()) {
    return false;
  }
  final source = file.readAsStringSync();
  final start = RegExp(
    r'^abstract final class ApiPaths \{[ \t]*\r?$',
    multiLine: true,
  ).allMatches(source).toList();
  if (start.length != 1) {
    return false;
  }
  final rest = source.substring(start.single.end);
  final close = RegExp(r'^\}', multiLine: true).firstMatch(rest);
  if (close == null) {
    return false;
  }
  final end = start.single.end + close.start;
  final body = source.substring(start.single.end, end);
  final existing = RegExp(
    'static\\s+const\\s+(?:String\\s+)?$constant\\s*=\\s*([^;]*);',
  ).firstMatch(body);
  if (existing != null) {
    final raw = existing.group(1)!.trim();
    return raw == "'$value'" || raw == '"$value"';
  }
  final eol = source.contains('\r\n') ? '\r\n' : '\n';
  final blank = RegExp(r'\n[ \t]*\r?\n$').hasMatch(body) ? '' : eol;
  file.writeAsStringSync(source.replaceRange(
    end,
    end,
    "$blank  static const String $constant = '$value';$eol",
  ));
  return true;
}

bool _addRoute(String snake, String pascal) {
  final file = File(FeatureBrickPaths.routerFile);
  if (!file.existsSync()) {
    return false;
  }
  final source = file.readAsStringSync();
  final eol = source.contains('\r\n') ? '\r' : '';
  final lines = source.split('\n');

  final importPath = '../../features/$snake/presentation/routes/'
      '${snake}_routes.dart';
  final importLine = "import '$importPath';$eol";
  final entry = '    ${pascal}Routes.route,$eol';

  final hasImport = lines.any((l) => l.trim() == importLine.trim());
  final hasEntry = lines.any((l) => l.trim() == '${pascal}Routes.route,');
  if (hasImport && hasEntry) {
    return true;
  }

  final listStart = lines.indexWhere(
    (l) => RegExp(r'routes\s*=>\s*(<AutoRoute>)?\[').hasMatch(l),
  );
  var listEnd = -1;
  if (listStart >= 0) {
    listEnd = lines.indexWhere((l) => l.trim() == '];', listStart);
  }
  if (!hasEntry && listEnd < 0) {
    return false;
  }

  if (!hasEntry) {
    var insertAt = listStart + 1;
    for (var i = listStart + 1; i < listEnd; i++) {
      final t = lines[i].trim();
      if (t.startsWith('//')) {
        break;
      }
      if (RegExp(r'^\w+(\.\w+)+,$').hasMatch(t)) {
        insertAt = i + 1;
      }
    }
    lines.insert(insertAt, entry);
  }

  if (!hasImport) {
    final featureImport = RegExp(r"^import '\.\./\.\./features/");
    final features = [
      for (var i = 0; i < lines.length; i++)
        if (featureImport.hasMatch(lines[i])) i,
    ];
    var insertAt = -1;
    for (final i in features) {
      if (lines[i].trim().compareTo(importLine.trim()) > 0) {
        insertAt = i;
        break;
      }
    }
    if (insertAt < 0 && features.isNotEmpty) {
      insertAt = features.last + 1;
    }
    if (insertAt < 0) {
      final export = lines.indexWhere((l) => l.startsWith('export '));
      final lastImport = lines.lastIndexWhere((l) => l.startsWith('import '));
      insertAt = export >= 0 ? export : lastImport + 1;
    }
    lines.insert(insertAt, importLine);
  }

  file.writeAsStringSync(lines.join('\n'));
  return true;
}

bool _addTranslations(
  String path,
  String snake,
  String name,
  String plural,
  bool includeCreate,
) {
  final file = File(path);
  if (!file.existsSync()) {
    return false;
  }
  final source = file.readAsStringSync();
  final Object? decoded;
  try {
    decoded = jsonDecode(source);
  } on FormatException {
    return false;
  }
  if (decoded is! Map<String, dynamic>) {
    return false;
  }

  final label = snake.split('_').join(' ');
  final pluralLabel = plural.split('_').map(_capitalize).join(' ');
  final texts = {
    'title': pluralLabel,
    if (includeCreate) 'add': 'Add $label',
    if (includeCreate) 'hint': '${_capitalize(label)} title',
  };

  var node = decoded;
  for (final key in ['features', snake]) {
    final next = node[key];
    if (next is Map<String, dynamic>) {
      node = next;
    } else if (next == null) {
      node = node[key] = <String, dynamic>{};
    } else {
      return false;
    }
  }
  final screen = node;
  var changed = false;
  for (final entry in texts.entries) {
    if (!screen.containsKey(entry.key)) {
      screen[entry.key] = entry.value;
      changed = true;
    }
  }
  if (changed) {
    final indent = RegExp(r'\n([ \t]+)"').firstMatch(source)?.group(1) ?? '  ';
    final eol = source.contains('\r\n') ? '\r\n' : '\n';
    var out = JsonEncoder.withIndent(indent).convert(decoded);
    if (eol != '\n') {
      out = out.replaceAll('\n', eol);
    }
    file.writeAsStringSync(
      source.endsWith('\n') ? '$out$eol' : out,
    );
  }
  return true;
}

String _capitalize(String word) =>
    word.isEmpty ? word : word[0].toUpperCase() + word.substring(1);

bool _fixTestPackage(String path, String snake) {
  final file = File(path);
  if (!file.existsSync()) {
    return false;
  }
  final pubspec = File('pubspec.yaml');
  final packageName = pubspec.existsSync()
      ? RegExp(r'^name:\s*(\S+)', multiLine: true)
          .firstMatch(pubspec.readAsStringSync())
          ?.group(1)
      : null;
  if (packageName == null) {
    return false;
  }

  final lines = file.readAsStringSync().split('\n');
  const marker = 'package:__package__/';
  final ours = [
    for (var i = 0; i < lines.length; i++)
      if (lines[i].contains(marker)) i,
  ];
  if (ours.isEmpty) {
    return true;
  }
  final first = ours.first;
  final last = ours.last;
  var start = first;
  while (start > 0 && lines[start - 1].startsWith("import 'package:")) {
    start--;
  }
  var end = last;
  while (
      end + 1 < lines.length && lines[end + 1].startsWith("import 'package:")) {
    end++;
  }
  final block = lines.sublist(start, end + 1);

  final sorted = [
    for (final l in block) l.replaceFirst(marker, 'package:$packageName/'),
  ]..sort();
  lines.replaceRange(start, end + 1, sorted);
  file.writeAsStringSync(lines.join('\n'));
  return true;
}
