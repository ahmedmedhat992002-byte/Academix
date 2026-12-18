import 'package:flutter/foundation.dart';

/// Small logging facade for save/sync paths.
///
/// Failures in persistence must never disappear silently: callers either
/// surface the error to the user or log it here with enough context to
/// diagnose it, while avoiding personal data and credentials in messages.
abstract final class AppLogger {
  static void warning(String context, Object error, [StackTrace? stack]) {
    debugPrint('[Academix][warning][$context] $error');
    if (stack != null && kDebugMode) debugPrintStack(stackTrace: stack);
  }

  static void error(String context, Object error, [StackTrace? stack]) {
    debugPrint('[Academix][error][$context] $error');
    if (stack != null && kDebugMode) debugPrintStack(stackTrace: stack);
  }
}
