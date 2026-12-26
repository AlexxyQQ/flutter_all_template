import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static ThemeData get light => buildTheme(brightness: Brightness.light);
  static ThemeData get dark => buildTheme(brightness: Brightness.dark);

  static ThemeData buildTheme({required Brightness brightness}) => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.blue,
      brightness: brightness,
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
}
