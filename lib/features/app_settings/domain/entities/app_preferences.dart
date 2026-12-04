import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_preferences.freezed.dart';

@freezed
abstract class AppPreferences with _$AppPreferences {
  const factory AppPreferences({
    // Null uses the device locale until the user chooses a language.
    String? localeTag,
    @Default(false) bool hasOnboarded,
  }) = _AppPreferences;
}
