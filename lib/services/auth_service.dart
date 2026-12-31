import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/notifications/fcm_service.dart';
import '../core/session/session_manager.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  Future<AuthUser> login({
    required String identifier,
    required String password,
    String? role,
  }) async {
    final payload = <String, dynamic>{
      'identifier': identifier.trim(),
      'password': password,
      if (role != null && role.trim().isNotEmpty) 'role': role.trim(),
    };
    final response = await ApiClient.instance.post(ApiConfig.login, payload);

    final token = response['token']?.toString() ?? '';
    final rawUser = response['user'];
    if (token.isEmpty || rawUser is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Unexpected login response from server.',
      );
    }

    final user = AuthUser.fromJson(rawUser);
    await SessionManager.instance.saveSession(token: token, user: user);
    await FcmService.instance.registerToken();
    return user;
  }

  Future<AuthUser> registerPatient({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required int age,
    required String gender,
    required String bloodGroup,
  }) async {
    final response = await ApiClient.instance.post(ApiConfig.patientRegister, {
      'fullName': fullName.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'password': password,
      'age': age,
      'gender': gender,
      'bloodGroup': bloodGroup,
    });

    final token = response['token']?.toString() ?? '';
    final rawUser = response['user'];
    if (token.isEmpty || rawUser is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Unexpected registration response from server.',
      );
    }

    final user = AuthUser.fromJson(rawUser);
    await SessionManager.instance.saveSession(token: token, user: user);
    await FcmService.instance.registerToken();
    return user;
  }

  Future<void> logout() async {
    await FcmService.instance.unregisterToken();
    await SessionManager.instance.clear();
  }
}
