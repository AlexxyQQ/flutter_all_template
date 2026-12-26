import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) => ProjectBrickSync.run(args: args);

abstract final class ProjectBrickSync {
  static const String _brickDir = 'bricks/project_brick/__brick__';

  static const String _projectDir = '{{app_name.snakeCase()}}';

  static final List<RegExp> _excluded = <RegExp>[
    RegExp(r'^bricks/'),
    RegExp(
      r'^tool/(?!(?:comment_(?:lint\.dart|baseline\.json)|rule_(?:lint\.dart|baseline\.json)|lint_config\.dart|lint_rules\.json|build_changed\.dart)$)',
    ),
    RegExp(r'^\.git/'),
    RegExp(r'^\.claude/'),
    RegExp(r'^\.graphene/'),
    RegExp(r'^\.mason/'),
    RegExp(r'^mason(-lock)?\.(yaml|json)$'),
    RegExp(r'^CHANGELOG\.md$'),
    RegExp(r'^README\.md$'),
  ];

  static final List<RegExp> _literalBraces = <RegExp>[
    RegExp(r'^\.github/'),
    RegExp(r'^\.maestro/'),
    RegExp(r'^docs/'),
    RegExp(r'^scripts/'),
    RegExp(r'^codemagic\.yaml$'),
  ];

  static final RegExp _marker = RegExp(
    r'^(\s*|.+?\s+)(?:(?://|#)\s*brick:(if|unless|end|repo-only)(?:\s+(\w+))?|<!--\s*brick:(if|unless|end|repo-only)(?:\s+(\w+))?\s*-->)\s*$',
  );

  static final RegExp _masonTag = RegExp(
    r'\{\{([#^/]\w+|app_name\.\w+\(\))\}\}',
  );

  static Future<void> run({List<String> args = const []}) async {
    final checkOnly = args.length == 1 && args.single == '--check';
    if (args.isNotEmpty && !checkOnly) {
      stderr.writeln('Usage: dart run tool/sync_brick.dart [--check]');
      exitCode = 64;
      return;
    }

    final files = await _trackedFiles();
    final output = <String, List<int>>{};
    final problems = <String>[];

    for (final path in files) {
      if (_excluded.any((r) => r.hasMatch(path))) {
        continue;
      }
      final file = File(path);
      if (!file.existsSync()) {
        continue;
      }
      final bytes = file.readAsBytesSync();
      final text = _tryDecode(bytes);
      if (text == null) {
        output[path] = bytes;
        continue;
      }
      try {
        output[path] = utf8.encode(_transform(path, text));
      } on FormatException catch (e) {
        problems.add('$path: ${e.message}');
      }
    }

    output['README.md'] = utf8.encode(_projectReadme);

    if (problems.isNotEmpty) {
      stderr.writeln('sync_brick failed:\n  ${problems.join('\n  ')}');
      exit(2);
    }

    if (checkOnly) {
      stdout.writeln('sync_brick check passed (${output.length} files).');
      return;
    }

    _writeAtomically(output);
    stdout.writeln('Wrote ${output.length} files to $_brickDir');
  }

  static void _writeAtomically(Map<String, List<int>> output) {
    final root = Directory(_brickDir);
    final parent = root.parent..createSync(recursive: true);
    final staging = parent.createTempSync('.brick-sync-');
    Directory? backup;
    try {
      for (final entry in output.entries) {
        File('${staging.path}/$_projectDir/${entry.key}')
          ..createSync(recursive: true)
          ..writeAsBytesSync(entry.value);
      }
      if (root.existsSync()) {
        final backupPath =
            '${root.path}.bak-$pid-${DateTime.now().microsecondsSinceEpoch}';
        backup = root.renameSync(backupPath);
      }
      try {
        staging.renameSync(_brickDir);
      } catch (_) {
        if (backup != null && backup.existsSync() && !root.existsSync()) {
          backup.renameSync(_brickDir);
          backup = null;
        }
        rethrow;
      }
      if (backup != null && backup.existsSync()) {
        try {
          backup.deleteSync(recursive: true);
        } on FileSystemException catch (e) {
          stderr.writeln('Warning: could not remove ${backup.path}: $e');
        }
      }
    } finally {
      if (staging.existsSync()) {
        staging.deleteSync(recursive: true);
      }
    }
  }

  static Future<List<String>> _trackedFiles() async {
    final result = await Process.run('git', <String>[
      'ls-files',
      '--cached',
      '-z',
    ], stdoutEncoding: utf8);
    if (result.exitCode != 0) {
      stderr.writeln(result.stderr);
      exit(2);
    }
    return (result.stdout as String)
        .split('\u0000')
        .where((p) => p.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
  }

  static String? _tryDecode(List<int> bytes) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return null;
    }
  }

  static String _transform(String path, String input) {
    final out = StringBuffer();
    final open = <String>[];
    const repoOnly = '<repo-only>';

    for (final line in input.split('\n')) {
      final cr = line.endsWith('\r') ? '\r' : '';
      final match = _marker.firstMatch(line);
      final skipping = open.isNotEmpty && open.last == repoOnly;
      if (match == null) {
        if (skipping) {
          continue;
        }
        out
          ..write(line)
          ..write('\n');
        continue;
      }
      final prefix = match.group(1)!.trimRight();
      if (prefix.isNotEmpty && !skipping) {
        out.write('$prefix$cr\n');
      }
      final kind = match.group(2) ?? match.group(4)!;
      final name = match.group(3) ?? match.group(5);
      if (skipping && kind != 'end') {
        throw FormatException('brick:$kind inside brick:repo-only');
      }
      switch (kind) {
        case 'if':
          if (name == null) {
            throw const FormatException('brick:if requires a variable name');
          }
          open.add(name);
          out.write('{{#$name}}$cr\n');
        case 'unless':
          if (name == null) {
            throw const FormatException(
              'brick:unless requires a variable name',
            );
          }
          open.add(name);
          out.write('{{^$name}}$cr\n');
        case 'repo-only':
          if (name != null) {
            throw FormatException(
              'brick:repo-only does not accept an argument ($name)',
            );
          }
          open.add(repoOnly);
        case _:
          if (name != null) {
            throw FormatException(
              'brick:end does not accept an argument ($name)',
            );
          }
          if (open.isEmpty) {
            throw const FormatException('brick:end without an open section');
          }
          final closed = open.removeLast();
          if (closed != repoOnly) {
            out.write('{{/$closed}}$cr\n');
          }
      }
    }
    if (open.isNotEmpty) {
      throw FormatException('unclosed brick section(s): ${open.join(', ')}');
    }

    var result = out.toString();
    if (input.endsWith('\n') && result.endsWith('\n\n')) {
      result = result.substring(0, result.length - 1);
    } else if (!input.endsWith('\n') && result.endsWith('\n')) {
      result = result.substring(0, result.length - 1);
    }

    if (path == 'pubspec.yaml') {
      result = result
          .replaceFirst(
            RegExp(r'^name: flutter_all_template', multiLine: true),
            'name: {{app_name.snakeCase()}}',
          )
          .replaceFirst(
            RegExp(r'^description: [^\r\n]*', multiLine: true),
            'description: "{{app_name.titleCase()}}"',
          );
    }

    final stripped = result.replaceAll(_masonTag, '');
    if (stripped.contains('{{')) {
      if (_literalBraces.any((r) => r.hasMatch(path))) {
        final converted = result.replaceAllMapped(
          _masonTag,
          (m) => '<%${m.group(1)}%>',
        );
        return _prependDelimiter(converted);
      }
      throw const FormatException(
        'contains a literal "{{" that Mason would treat as a template tag; '
        'rewrite it or add the file to _literalBraces',
      );
    }
    return result;
  }

  static String _prependDelimiter(String content) {
    if (content.startsWith('#!')) {
      final newline = content.indexOf('\n');
      if (newline >= 0) {
        return '${content.substring(0, newline + 1)}{{=<% %>=}}\n${content.substring(newline + 1)}';
      }
    }
    return '{{=<% %>=}}\n$content';
  }

  static const String _projectReadme = '''# {{app_name.titleCase()}}

Flutter app generated from the Flutter All Template: Clean Architecture, BLoC,
get_it + injectable, auto_route, Freezed, Material 3.

## First run

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
dart run easy_localization:generate -S assets/translations -s en-GB.json -f keys -O lib/config/constants/gen -o locale_keys.g.dart
dart fix --apply && dart format .
cp env/dev.example.json env/dev.json   # then edit BASE_URL
flutter run --dart-define-from-file=env/dev.json
```

Generated code (`*.g.dart`, `*.freezed.dart`, `*.gr.dart`, `*.config.dart`, locale
keys) is git-ignored. Re-run the two generators after changing models, routes,
injectable classes or translations.

## Docs

- `FOLDER_STRUCTURE.md` - where things live and the layering rules
- `RULES.md` - coding rules with do/don't examples (read before your first PR)
- `docs/LINTING.md` - rule switches and changed-file code generation
{{#use_ci_docs}}- `docs/CI_CD.md` - PR CI, local Android releases, Codemagic for iOS
{{/use_ci_docs}}{{#use_maestro}}- `docs/MAESTRO.md` - end-to-end tests
{{/use_maestro}}- `docs/FLAVORS.md`, `docs/CODE_SIGNING.md`, `docs/PLATFORM_SETUP.md`
- `SECURITY.md` - secret handling and release hardening
''';
}
