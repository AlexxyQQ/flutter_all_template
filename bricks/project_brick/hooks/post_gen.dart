import 'dart:convert';
import 'dart:io';

import 'package:mason/mason.dart';

abstract final class ProjectBrickPaths {
  static const firebaseConfigFiles = <String>[
    'android/app/google-services.json',
    'ios/Runner/GoogleService-Info.plist',
    'firebase.json',
    'lib/config/firebase/firebase_options.dart',
  ];
}

Future<void> run(HookContext context) async {
  final appName = (context.vars['app_name'] as String).snakeCase;
  final appOrg = context.vars['app_org'] as String;
  final useFirebase = context.vars['use_firebase'] as bool;
  final useNotifications = context.vars['use_notifications'] as bool;
  final usePermissions = context.vars['use_permissions'] as bool;
  final useCi = context.vars['use_ci'] != false;
  final useCodemagic = context.vars['use_codemagic'] != false;
  final useMaestro = context.vars['use_maestro'] != false;
  final displayName =
      (context.vars['app_display_name'] as String?)?.trim().isNotEmpty == true
          ? (context.vars['app_display_name'] as String).trim()
          : appName.titleCase;
  final baseUrl = ((context.vars['base_url'] as String?) ?? '').trim();

  final progress = context.logger.progress('Configuring project...');

  final originalDirectory = Directory.current;
  try {
    Directory.current = Directory(appName);
    await _replaceInDartFiles(
      Directory('.'),
      'flutter_all_template',
      appName,
    );

    _updateAndroidConfig(appOrg, appName);
    _updateIosBundleId(appOrg, appName);
    _setDisplayName(displayName, appName);
    if (baseUrl.isNotEmpty) {
      _setDevBaseUrl(baseUrl);
    }

    _renameInConfigFiles(appOrg, appName);

    if (useFirebase) {
      _materialiseFirebaseConfig();
    } else {
      _deleteDir('lib/config/firebase');
      _deleteDir('lib/core/services/analytics/data/firebase');
      _deleteDir('test/unit/core/services/analytics/firebase');
      for (final f in ProjectBrickPaths.firebaseConfigFiles) {
        _deleteFile(f);
        _deleteFile('$f.example');
      }
      _deleteFile('scripts/firebase_init.sh');
    }
    if (!useNotifications) {
      _deleteDir('lib/core/services/notification');
      _deleteDir('test/unit/core/services/notification');
      _deleteFile('ios/Runner/Runner.entitlements');
      _deleteFile('ios/Runner/RunnerRelease.entitlements');
      _removeLinesMatching(
        'ios/Runner.xcodeproj/project.pbxproj',
        RegExp(r'CODE_SIGN_ENTITLEMENTS\s*='),
      );
    }
    if (!usePermissions) {
      _deleteDir('lib/features/permission');
      _deleteDir('test/unit/features/permission');
    }
    if (!useCi) {
      _deleteDir('.github');
      _deleteFile('.gitleaks.toml');
    }
    if (!useCodemagic) {
      _deleteFile('codemagic.yaml');
    }
    if (!useMaestro) {
      _deleteDir('.maestro');
      _deleteFile('scripts/maestro.sh');
      _deleteFile('docs/MAESTRO.md');
    }
    if (!useCi && !useCodemagic) {
      _deleteFile('docs/CI_CD.md');
    }

    progress.complete('Project configured successfully!');
  } catch (e) {
    progress.fail('Configuration failed: $e');
    rethrow;
  } finally {
    Directory.current = originalDirectory;
  }

  context.logger.info('');
  context.logger.info('✅ Your project is ready! Next steps:');
  context.logger.info('');
  context.logger.info('  cd $appName');
  var step = 1;
  if (useFirebase) {
    context.logger.info(
      '  ${step++}. flutterfire configure   (replaces the YOUR_* placeholders)',
    );
  }
  context.logger.info('  ${step++}. flutter pub get');
  context.logger.info(
    '  ${step++}. dart run easy_localization:generate -S assets/translations '
    '-s en-GB.json -f keys -O lib/config/constants/gen -o locale_keys.g.dart',
  );
  context.logger.info(
    '  ${step++}. dart run build_runner build --delete-conflicting-outputs',
  );
  context.logger.info(
    '  ${step++}. dart fix --apply && dart format .   '
    '(re-sorts imports after the package rename)',
  );
  context.logger.info(
    baseUrl.isEmpty
        ? '  ${step++}. cp env/dev.example.json env/dev.json   (set BASE_URL)'
        : '  ${step++}. cp env/dev.example.json env/dev.json   '
            '(BASE_URL is already $baseUrl)',
  );
  context.logger.info(
    '  ${step++}. flutter run --dart-define-from-file=env/dev.json',
  );
  if (baseUrl.startsWith('http://') && !_isLocalHost(Uri.parse(baseUrl).host)) {
    context.logger.warn(
      'base_url uses plain http: debug builds only allow cleartext traffic '
      'to the emulator/localhost (see android/app/src/debug/res/xml/'
      'network_security_config.xml), and release builds block it.',
    );
  }
  context.logger.info('');
}

void _materialiseFirebaseConfig() {
  for (final path in ProjectBrickPaths.firebaseConfigFiles) {
    final example = File('$path.example');
    final real = File(path);
    if (example.existsSync() && !real.existsSync()) {
      example.copySync(path);
    }
  }
}

Future<void> _replaceInDartFiles(
  Directory dir,
  String from,
  String to,
) async {
  await for (final entity in dir.list(recursive: true)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      final content = await entity.readAsString();
      if (content.contains(from)) {
        await entity.writeAsString(content.replaceAll(from, to));
      }
    }
  }
}

void _replaceInFile(String path, String from, String to) {
  final file = File(path);
  if (!file.existsSync()) return;
  final content = file.readAsStringSync();
  if (content.contains(from)) {
    file.writeAsStringSync(content.replaceAll(from, to));
  }
}

bool _isLocalHost(String host) =>
    host == 'localhost' || host == '10.0.2.2' || host == '127.0.0.1';

void _setDisplayName(String displayName, String appName) {
  _replaceInFile(
    'android/app/src/main/AndroidManifest.xml',
    'android:label="flutter_all_template"',
    'android:label="${_xmlEscape(displayName)}"',
  );
  final plist = File('ios/Runner/Info.plist');
  if (plist.existsSync()) {
    final updated = plist.readAsStringSync().replaceFirstMapped(
          RegExp(
              r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)'),
          (m) => '${m[1]}${_xmlEscape(displayName)}${m[2]}',
        );
    plist.writeAsStringSync(updated);
  }
}

void _setDevBaseUrl(String baseUrl) {
  final file = File('env/dev.example.json');
  if (!file.existsSync()) {
    return;
  }
  final updated = file.readAsStringSync().replaceFirstMapped(
        RegExp(r'("BASE_URL"\s*:\s*)"[^"]*"'),
        (m) => '${m[1]}${jsonEncode(baseUrl)}',
      );
  file.writeAsStringSync(updated);
}

String _xmlEscape(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

void _updateAndroidConfig(String appOrg, String appName) {
  final packageId = '$appOrg.$appName';

  _replaceInFile(
    'android/app/build.gradle.kts',
    'com.alexxy.flutter_all_template',
    packageId,
  );

  _replaceInFile(
    'android/app/google-services.json.example',
    'com.alexxy.flutter_all_template',
    packageId,
  );

  _replaceInFile(
    'android/app/src/main/AndroidManifest.xml',
    'com.alexxy.flutter_all_template',
    packageId,
  );

  _moveMainActivity(packageId);
}

void _moveMainActivity(String packageId) {
  const oldPackage = 'com.alexxy.flutter_all_template';
  if (packageId == oldPackage) return;
  const kotlinRoot = 'android/app/src/main/kotlin';
  final oldFile = File(
    '$kotlinRoot/${oldPackage.replaceAll('.', '/')}/MainActivity.kt',
  );
  if (!oldFile.existsSync()) return;

  final newDir = Directory('$kotlinRoot/${packageId.replaceAll('.', '/')}')
    ..createSync(recursive: true);
  File('${newDir.path}/MainActivity.kt').writeAsStringSync(
    oldFile.readAsStringSync().replaceAll(oldPackage, packageId),
  );
  oldFile.deleteSync();

  var dir = oldFile.parent;
  while (dir.path.replaceAll('\\', '/') != kotlinRoot &&
      dir.existsSync() &&
      dir.listSync().isEmpty) {
    dir.deleteSync();
    dir = dir.parent;
  }
}

String _iosBundleId(String appOrg, String appName) {
  final parts = appName.split('_').where((p) => p.isNotEmpty).toList();
  final camel = parts.first +
      parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
  return '$appOrg.$camel';
}

void _updateIosBundleId(String appOrg, String appName) {
  _replaceInFile(
    'ios/Runner.xcodeproj/project.pbxproj',
    'com.alexxy.flutterAllTemplate',
    _iosBundleId(appOrg, appName),
  );
}

void _renameInConfigFiles(String appOrg, String appName) {
  final replacements = <String, String>{
    'com.alexxy.flutterAllTemplate': _iosBundleId(appOrg, appName),
    'com.alexxy.flutter_all_template': '$appOrg.$appName',
    'com/alexxy/flutter_all_template':
        '${appOrg.replaceAll('.', '/')}/$appName',
    'flutter_all_template': appName,
  };
  const targets = <String>[
    'codemagic.yaml',
    'scripts',
    '.maestro',
    'docs',
    '.github',
    'SECURITY.md',
    'FOLDER_STRUCTURE.md',
    'env',
    '.gitleaks.toml',
    'ios/Runner/Info.plist',
    'android/app/src/main/AndroidManifest.xml',
    'lib/core/services/notification/docs',
  ];
  const textExtensions = <String>[
    '.yaml',
    '.yml',
    '.sh',
    '.md',
    '.json',
    '.mjs',
    '.toml',
    '.plist',
    '.xml',
  ];
  for (final target in targets) {
    final files = <File>[];
    if (FileSystemEntity.isDirectorySync(target)) {
      files.addAll(
          Directory(target).listSync(recursive: true).whereType<File>());
    } else if (File(target).existsSync()) {
      files.add(File(target));
    }
    for (final file in files) {
      if (!textExtensions.any(file.path.endsWith)) continue;
      var content = file.readAsStringSync();
      final original = content;
      replacements
          .forEach((from, to) => content = content.replaceAll(from, to));
      if (content != original) file.writeAsStringSync(content);
    }
  }
}

void _deleteFile(String path) {
  final file = File(path);
  if (file.existsSync()) {
    file.deleteSync();
  }
}

void _deleteDir(String path) {
  final dir = Directory(path);
  if (dir.existsSync()) {
    dir.deleteSync(recursive: true);
  }
}

void _removeLinesMatching(String path, RegExp pattern) {
  final file = File(path);
  if (!file.existsSync()) {
    return;
  }
  final lines = file.readAsLinesSync();
  final filtered = lines.where((line) => !pattern.hasMatch(line)).toList();
  if (filtered.length != lines.length) {
    file.writeAsStringSync('${filtered.join('\n')}\n');
  }
}
