// Thrown by services, shown by ViewModels/Views. No Firebase dependency.
class ServiceException implements Exception {
  final String message;

  const ServiceException(this.message);

  @override
  String toString() => message;
}
