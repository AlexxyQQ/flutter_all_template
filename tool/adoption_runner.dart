import 'dart:io';

Future<void> main(List<String> args) async {
  final command = args.firstOrNull;
  final scripts = switch (command) {
    'lint' => const ['comment_lint.dart', 'rule_lint.dart'],
    'comments' => const ['comment_lint.dart'],
    'rules' => const ['rule_lint.dart'],
    'gen:changed' => const ['build_changed.dart'],
    _ => const <String>[],
  };
  if (scripts.isEmpty) {
    stdout.writeln(
      'Usage: dart .flutter_template/run.dart <lint|comments|rules|gen:changed> [arguments]',
    );
    exitCode = command == null || command == '--help' ? 0 : 64;
    return;
  }

  final tools = File.fromUri(Platform.script).parent;
  final app = tools.parent;
  final config = File.fromUri(
    tools.uri.resolve('.dart_tool/package_config.json'),
  );
  if (!config.existsSync()) {
    final lock = File.fromUri(
      tools.uri.resolve('.pub_get.lock'),
    ).openSync(mode: FileMode.append);
    try {
      lock.lockSync(FileLock.blockingExclusive);
      if (!config.existsSync()) {
        final pub = await Process.start(
          Platform.resolvedExecutable,
          ['pub', 'get'],
          workingDirectory: tools.path,
          mode: ProcessStartMode.inheritStdio,
        );
        exitCode = await pub.exitCode;
        if (exitCode != 0) {
          return;
        }
      }
    } finally {
      lock.closeSync();
    }
  }

  for (final script in scripts) {
    final process = await Process.start(
      Platform.resolvedExecutable,
      [
        '--packages=${config.path}',
        File.fromUri(tools.uri.resolve(script)).path,
        ...args.skip(1),
      ],
      workingDirectory: app.path,
      environment: {
        'FLUTTER_TEMPLATE_TOOL_DIR': tools.uri.pathSegments
            .where((part) => part.isNotEmpty)
            .last,
      },
      mode: ProcessStartMode.inheritStdio,
    );
    exitCode = await process.exitCode;
    if (exitCode != 0) {
      return;
    }
  }
}
