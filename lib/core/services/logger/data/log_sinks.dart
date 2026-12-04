import 'dart:async';
import 'dart:developer' as developer;

import 'package:logger/logger.dart';

import 'enums/log_level.dart';
import 'log_redactor.dart';

export 'enums/log_level.dart';

/// One log event, already redacted by `LoggerService`.
final class LogEntry {
  const LogEntry({
    required this.level,
    required this.message,
    required this.time,
    this.name,
    this.error,
    this.stackTrace,
  });

  final LogLevel level;
  final String message;
  final DateTime time;
  final String? name;
  final Object? error;
  final StackTrace? stackTrace;

  /// The error's description, redacted (error objects may embed secrets).
  String? get redactedError =>
      error == null ? null : LogRedactor.redact(error.toString());
}

/// Destination for log entries (console, crash reporter, ...).
abstract interface class ILogSink {
  void write(LogEntry entry);
}

/// Pretty console output. Intended for debug builds only.
class ConsoleLogSink implements ILogSink {
  ConsoleLogSink({Logger? logger})
    : _logger =
          logger ??
          Logger(
            filter: DevelopmentFilter(),
            printer: PrettyPrinter(methodCount: 0),
            level: Level.trace,
          );

  final Logger _logger;

  @override
  void write(LogEntry entry) {
    final message = entry.name == null
        ? entry.message
        : '[${entry.name}] ${entry.message}';
    final error = entry.redactedError;
    switch (entry.level) {
      case LogLevel.debug:
        _logger.d(message, error: error, stackTrace: entry.stackTrace);
      case LogLevel.info:
        _logger.i(message, error: error, stackTrace: entry.stackTrace);
      case LogLevel.warning:
        _logger.w(message, error: error, stackTrace: entry.stackTrace);
      case LogLevel.error:
        _logger.e(message, error: error, stackTrace: entry.stackTrace);
    }
  }
}

/// Bridge to a crash/error reporting service.
///
/// The template ships without a vendor SDK. To wire one up, implement this
/// interface and pass it to `LoggerService.platformDefault(crashReporter: …)`
/// in `bootstrap.dart`, e.g. for Firebase Crashlytics:
///
/// ```dart
/// class CrashlyticsReporter implements ICrashReporter {
///   @override
///   void log(String message) => FirebaseCrashlytics.instance.log(message);
///
///   @override
///   Future<void> recordError(Object error, StackTrace? stackTrace,
///       {String? reason, bool fatal = false}) =>
///       FirebaseCrashlytics.instance
///           .recordError(error, stackTrace, reason: reason, fatal: fatal);
/// }
/// ```
///
/// Sentry: `Sentry.addBreadcrumb(Breadcrumb(message: message))` for [log] and
/// `Sentry.captureException(error, stackTrace: stackTrace)` for [recordError].
abstract interface class ICrashReporter {
  /// Breadcrumb / non-fatal context message (already redacted).
  void log(String message);

  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
    bool fatal = false,
  });
}

class NoopCrashReporter implements ICrashReporter {
  const NoopCrashReporter();

  @override
  void log(String message) {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {}
}

/// Forwards **warnings and errors only** to a [ICrashReporter]. The reporter
/// never sees the raw error object (it may embed secrets), only its redacted
/// description plus the original stack trace.
class CrashReporterSink implements ILogSink {
  CrashReporterSink({required ICrashReporter reporter}) : _reporter = reporter;

  final ICrashReporter _reporter;

  @override
  void write(LogEntry entry) {
    final reason = entry.name == null
        ? entry.message
        : '[${entry.name}] ${entry.message}';
    switch (entry.level) {
      case LogLevel.debug:
      case LogLevel.info:
        return;
      case LogLevel.warning:
        _reporter.log(reason);
      case LogLevel.error:
        final error = entry.redactedError;
        if (error == null) {
          _reporter.log(reason);
        } else {
          unawaited(
            _reporter
                .recordError(error, entry.stackTrace, reason: reason)
                .catchError((Object e, StackTrace s) {
                  // The logger cannot log through itself; the VM log still
                  // shows that crash reporting is failing.
                  developer.log(
                    'Crash reporter failed',
                    name: 'Logger',
                    error: e,
                    stackTrace: s,
                  );
                }),
          );
        }
    }
  }
}
