import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  try {
    await TemplateAdoption.install(args: args);
  } on FormatException catch (error) {
    stderr.writeln(error.message);
    exitCode = 1;
  } on FileSystemException catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}

abstract final class TemplateAdoption {
  static const directoryName = '.flutter_template';
  static const manifest = '''name: flutter_template_tools
publish_to: none
environment:
  sdk: ^3.10.4
dependencies:
  analyzer: ^8.4.0
  cryptography: ^2.9.0
''';
  static const scripts = {
    'adoption_runner.dart': 'run.dart',
    'comment_lint.dart': 'comment_lint.dart',
    'rule_lint.dart': 'rule_lint.dart',
    'lint_config.dart': 'lint_config.dart',
    'build_changed.dart': 'build_changed.dart',
    'lint_rules.json': 'lint_rules.json',
  };

  static Future<void> install({required List<String> args}) async {
    final paths = args.where((arg) => !arg.startsWith('--')).toList();
    if (paths.length != 1 ||
        args.any((arg) => arg.startsWith('--') && arg != '--offline')) {
      throw const FormatException(
        'Usage: dart tool/adopt.dart <flutter-app-directory> [--offline]',
      );
    }

    final app = Directory(Directory(paths.single).resolveSymbolicLinksSync());
    final lib = Directory.fromUri(app.uri.resolve('lib/'));
    final pubspec = File.fromUri(app.uri.resolve('pubspec.yaml'));
    final isFlutter =
        pubspec.existsSync() &&
        RegExp(r'\bsdk\s*:\s*flutter\b').hasMatch(
          pubspec
              .readAsStringSync()
              .split('\n')
              .where((line) => !line.trimLeft().startsWith('#'))
              .join('\n'),
        );
    if (!lib.existsSync() || !isFlutter) {
      throw const FormatException(
        'Choose an existing Flutter project with lib/ and pubspec.yaml.',
      );
    }

    final destination = app.uri.resolve('$directoryName/');
    final destinationPath = app.uri.resolve(directoryName).toFilePath();
    final existing = FileSystemEntity.typeSync(
      destinationPath,
      followLinks: false,
    );
    if (existing != FileSystemEntityType.notFound) {
      if (existing == FileSystemEntityType.directory &&
          [
            ...scripts.values,
            'pubspec.yaml',
            'comment_baseline.json',
            'rule_baseline.json',
          ].every(
            (name) => File.fromUri(destination.resolve(name)).existsSync(),
          )) {
        stdout.writeln(
          'Template tooling is already installed. Settings and baselines were preserved.',
        );
        return;
      }
      throw FormatException('The path $destinationPath already exists.');
    }

    final source = File.fromUri(Platform.script).parent;
    final stage = await Directory(
      app.uri.toFilePath(),
    ).createTemp('.flutter-template-install-');
    try {
      for (final entry in scripts.entries) {
        File.fromUri(
          source.uri.resolve(entry.key),
        ).copySync(File.fromUri(stage.uri.resolve(entry.value)).path);
      }
      File.fromUri(
        stage.uri.resolve('pubspec.yaml'),
      ).writeAsStringSync(manifest);
      File.fromUri(
        stage.uri.resolve('.gitignore'),
      ).writeAsStringSync('.dart_tool/\n');

      await run(
        args: ['pub', 'get', if (args.contains('--offline')) '--offline'],
        directory: stage.path,
      );
      final config = File.fromUri(
        stage.uri.resolve('.dart_tool/package_config.json'),
      ).path;
      for (final entry in {
        'comment': 'comment_lint.dart',
        'rule': 'rule_lint.dart',
      }.entries) {
        final result = await run(
          args: [
            '--packages=$config',
            File.fromUri(stage.uri.resolve(entry.value)).path,
            '--inventory',
          ],
          directory: app.path,
          toolDirectory: stage.path,
        );
        final inventory = jsonDecode(result);
        final baseline = entry.key == 'comment'
            ? commentBaseline(inventory: inventory as List<dynamic>)
            : inventory as Map<String, dynamic>;
        File.fromUri(
          stage.uri.resolve('${entry.key}_baseline.json'),
        ).writeAsStringSync(
          '${const JsonEncoder.withIndent('  ').convert(baseline)}\n',
        );
      }

      await stage.rename(destinationPath);
      stdout
        ..writeln('Installed in $destinationPath.')
        ..writeln(
          'From the existing app, run: dart .flutter_template/run.dart lint',
        );
    } finally {
      if (stage.existsSync() &&
          stage.parent.resolveSymbolicLinksSync() == app.path) {
        await stage.delete(recursive: true);
      }
    }
  }

  static Map<String, int> commentBaseline({required List<dynamic> inventory}) {
    final counts = <String, int>{};
    for (final item in inventory.cast<Map<String, dynamic>>()) {
      if (item['directive'] != true) {
        final key = "${item['path']}\n${item['text']}";
        counts.update(key, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    return counts;
  }

  static Future<String> run({
    required List<String> args,
    required String directory,
    String? toolDirectory,
  }) async {
    final process = await Process.run(
      Platform.resolvedExecutable,
      args,
      workingDirectory: directory,
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
      environment: {'FLUTTER_TEMPLATE_TOOL_DIR': ?toolDirectory},
    );
    if (process.exitCode != 0) {
      throw FormatException(
        'Dart command failed in $directory.\n${process.stdout}${process.stderr}',
      );
    }
    return process.stdout as String;
  }
}
