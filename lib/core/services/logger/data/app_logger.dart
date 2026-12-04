import 'dart:async';

import '../domain/logger_service.dart';
import 'log_redactor.dart';
import 'logger_service.dart';

export '../domain/logger_service.dart';
export 'log_sinks.dart' show ICrashReporter, LogLevel, NoopCrashReporter;

/// Static logging facade used across the codebase.
///
/// ```dart
/// AppLogger.info('Loaded 12 items', name: 'TodoRepository');
/// AppLogger.error('Sync failed', error: e, stackTrace: s);
/// ```
///
/// Never log secrets (tokens, passwords, storage values, route arguments,
/// push tokens). Messages are additionally passed through [LogRedactor].
abstract final class AppLogger {
  static ILoggerService get service =>
      Zone.current[AppLogger] as ILoggerService? ??
      LoggerService.platformDefault();

  static T runWith<T>({
    required ILoggerService logger,
    required T Function() body,
  }) => runZoned(body, zoneValues: {AppLogger: logger});

  static void debug(String message, {String? name}) =>
      service.debug(message, name: name);

  static void info(String message, {String? name}) =>
      service.info(message, name: name);

  static void warning(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String? name,
  }) => service.warning(
    message,
    error: error,
    stackTrace: stackTrace,
    name: name,
  );

  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String? name,
  }) =>
      service.error(message, error: error, stackTrace: stackTrace, name: name);
}
