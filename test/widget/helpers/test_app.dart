import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_all_template/app/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

void loadTestTranslations() {
  EasyLocalization.logger.enableBuildModes = [];
  var dir = Directory.current;
  while (!File('${dir.path}/pubspec.yaml').existsSync() &&
      dir.parent.path != dir.path) {
    dir = dir.parent;
  }
  final json =
      jsonDecode(
            File(
              '${dir.path}/assets/translations/en-GB.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  Localization.load(const Locale('en', 'GB'), translations: Translations(json));
}

Widget routerApp(RouterConfig<Object> config, {GetIt? locator}) {
  final app = MaterialApp.router(theme: AppTheme.light, routerConfig: config);
  return locator == null
      ? app
      : RepositoryProvider<GetIt>.value(value: locator, child: app);
}
