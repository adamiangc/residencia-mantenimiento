class ApiException implements Exception {
  final int? statusCode;
  final String code;
  final String message;
  final Map<String, dynamic>? detalles;

  ApiException({
    this.statusCode,
    required this.code,
    required this.message,
    this.detalles,
  });

  @override
  String toString() => 'ApiException($statusCode/$code): $message';
}