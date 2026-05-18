import 'package:logger/logger.dart';

/// Centralized logging service for the app
/// 
/// Usage:
/// ```dart
/// log.d('Debug message');        // Debug level
/// log.i('Info message');         // Info level
/// log.w('Warning message');      // Warning level
/// log.e('Error message');        // Error level
/// log.wtf('Critical failure');   // WTF level (worst, terrible failure)
/// ```
final log = _AppLogger._instance;

class _AppLogger {
  static final _AppLogger _instance = _AppLogger._internal();
  
  late final Logger _logger;

  factory _AppLogger() {
    return _instance;
  }

  _AppLogger._internal() {
    _logger = Logger(
      filter: ProductionFilter(),
      printer: PrettyPrinter(
        methodCount: 0,  // Number of stack trace methods to show
        errorMethodCount: 5,
        lineLength: 80,
        colors: true,
        printEmojis: true,
      ),
      output: ConsoleOutput(),
    );
  }

  /// Debug level - detailed diagnostic information
  void d(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.d(message, error: error, stackTrace: stackTrace);
  }

  /// Info level - general informational messages
  void i(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.i(message, error: error, stackTrace: stackTrace);
  }

  /// Warning level - something unexpected or degraded
  void w(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.w(message, error: error, stackTrace: stackTrace);
  }

  /// Error level - a serious problem
  void e(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.e(message, error: error, stackTrace: stackTrace);
  }

  /// WTF level - worst, terrible failure
  void wtf(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.wtf(message, error: error, stackTrace: stackTrace);
  }
}
