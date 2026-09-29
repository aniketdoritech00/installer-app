class AppDatabaseException implements Exception {
  final String message;
  final int? code;

  AppDatabaseException(this.message, [this.code]);

  @override
  String toString() => 'AppDatabaseException: $message (code: $code)';
}

class SmsException implements Exception {
  final String message;

  SmsException(this.message);

  @override
  String toString() => 'SmsException: $message';
}

class ValidationException implements Exception {
  final String message;

  ValidationException(this.message);

  @override
  String toString() => 'ValidationException: $message';
}
