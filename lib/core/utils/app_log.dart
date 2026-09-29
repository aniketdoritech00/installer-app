import 'dart:convert';
import 'package:flutter/foundation.dart';

enum LogLevel { debug, info, success, warning, error }

void safePrint(
  Object? value, {
  String tag = 'APP',
  LogLevel level = LogLevel.debug,
  Object? error,
  StackTrace? stackTrace,
}) {
  if (!kDebugMode) return;

  const chunkSize = 1000;

  final timestamp = _timestamp();
  final levelName = level.name.toUpperCase();

  final message = _formatValue(value);

  final buffer = StringBuffer()
    ..writeln('[$timestamp][$levelName][$tag]')
    ..writeln(message);

  if (error != null) {
    buffer.writeln('Error: $error');
  }

  if (stackTrace != null) {
    buffer
      ..writeln('StackTrace:')
      ..writeln(stackTrace);
  }

  final output = buffer.toString().trimRight();

  for (var start = 0; start < output.length; start += chunkSize) {
    final end = (start + chunkSize).clamp(0, output.length);

    debugPrint(output.substring(start, end), wrapWidth: chunkSize);
  }
}

String _timestamp() {
  final now = DateTime.now();

  String twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }

  String threeDigits(int value) {
    return value.toString().padLeft(3, '0');
  }

  return '${twoDigits(now.hour)}:'
      '${twoDigits(now.minute)}:'
      '${twoDigits(now.second)}.'
      '${threeDigits(now.millisecond)}';
}

String _formatValue(Object? value) {
  if (value == null) {
    return 'null';
  }

  if (value is Map || value is List) {
    try {
      return const JsonEncoder.withIndent('  ').convert(value);
    } catch (_) {
      return value.toString();
    }
  }

  return value.toString();
}
