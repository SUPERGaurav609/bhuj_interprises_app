import 'dart:convert';
import 'dart:io';

class AuthUser {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String role;
  final String designation;
  final String department;
  final String? hospitalId;
  final String hospitalName;
  final String avatarUrl;
  final String status;

  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    required this.designation,
    required this.department,
    required this.hospitalId,
    required this.hospitalName,
    required this.avatarUrl,
    required this.status,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      designation: (json['designation'] ?? '').toString(),
      department: (json['department'] ?? '').toString(),
      hospitalId: json['hospitalId']?.toString(),
      hospitalName: (json['hospitalName'] ?? '').toString(),
      avatarUrl: (json['avatarUrl'] ?? '').toString(),
      status: (json['status'] ?? 'Active').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'role': role,
        'designation': designation,
        'department': department,
        'hospitalId': hospitalId,
        'hospitalName': hospitalName,
        'avatarUrl': avatarUrl,
        'status': status,
      };
}

class SessionManager {
  SessionManager._();

  static final SessionManager instance = SessionManager._();

  String? _token;
  AuthUser? _currentUser;

  String? get token => _token;
  AuthUser? get currentUser => _currentUser;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  File _sessionFile() {
    try {
      final parentDir = Directory.systemTemp.parent;
      final filesDir = Directory('${parentDir.path}${Platform.pathSeparator}files');
      if (parentDir.existsSync()) {
        if (!filesDir.existsSync()) {
          filesDir.createSync(recursive: true);
        }
        return File('${filesDir.path}${Platform.pathSeparator}bhuj_session.json');
      }
    } catch (_) {
      // Fallback to systemTemp below.
    }
    return File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}bhuj_session.json',
    );
  }

  Future<void> saveSession({required String token, required AuthUser user}) async {
    _token = token;
    _currentUser = user;
    try {
      final file = _sessionFile();
      await file.writeAsString(
        jsonEncode({'token': token, 'user': user.toJson()}),
        flush: true,
      );
    } catch (_) {
      // Keep in-memory session even if disk write fails.
    }
  }

  Future<bool> restoreSession() async {
    try {
      final file = _sessionFile();
      if (!await file.exists()) return false;
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return false;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return false;
      final token = decoded['token']?.toString() ?? '';
      final rawUser = decoded['user'];
      if (token.isEmpty || rawUser is! Map<String, dynamic>) return false;

      _token = token;
      _currentUser = AuthUser.fromJson(rawUser);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> clear() async {
    _token = null;
    _currentUser = null;
    try {
      final file = _sessionFile();
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore delete failures.
    }
  }
}
