class ApiConfig {
  ApiConfig._();

  /// Override at build/run time with:
  /// flutter run --dart-define=API_BASE_URL=https://medical-software-backend.onrender.com/api/v1
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://medical-software-backend.onrender.com/api/v1',
  );

  static const Duration requestTimeout = Duration(seconds: 30);

  static const String health = '/health';
  static const String login = '/auth/login';
  static const String authMe = '/auth/me';
  static const String changePassword = '/auth/change-password';
  static const String fcmToken = '/auth/fcm-token';
  static const String patientRegister = '/auth/patient/register';
  static const String doctorDashboard = '/doctors/me/dashboard';
  static const String doctorProfile = '/doctors/me/profile';
  static const String hospitals = '/hospitals';
  static const String doctors = '/doctors';
  static const String doctorDiseases = '/doctors/diseases';
  static const String patients = '/patients';
  static const String patientMe = '/patients/me';
  static const String appointments = '/appointments';
  static const String consultations = '/consultations';
  static const String prescriptions = '/prescriptions';
  static const String testOrders = '/test-orders';
  static const String labReports = '/lab-reports';
  static const String labCatalog = '/lab-tests';

  static String get origin {
    final uri = Uri.parse(baseUrl);
    return '${uri.scheme}://${uri.authority}';
  }

  static String resolveMediaUrl(String path) {
    if (path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    return '$origin${path.startsWith('/') ? '' : '/'}$path';
  }
}
