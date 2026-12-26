/// Exception thrown by [DirectoryService] for domain-specific errors.
class DirectoryException implements Exception {
  const DirectoryException({
    required this.code,
    required this.message,
    this.statusCode = 400,
  });

  final String code;
  final String message;
  final int statusCode;

  @override
  String toString() => 'DirectoryException($code): $message';
}
