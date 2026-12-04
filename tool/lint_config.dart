import 'dart:convert';
import 'dart:io';

abstract final class LintConfig {
  static const path = 'tool/lint_rules.json';

  static bool isEnabled({required String rule}) {
    final file = File(path);
    if (!file.existsSync()) {
      return true;
    }
    final settings =
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    return settings[rule] as bool? ?? true;
  }
}
