import 'dart:io';
import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/session/session_manager.dart';

class DoctorKpis {
  final int todayAppointments;
  final int pendingAppointments;
  final int inProgressConsultations;
  final int completedToday;

  const DoctorKpis({
    required this.todayAppointments,
    required this.pendingAppointments,
    required this.inProgressConsultations,
    required this.completedToday,
  });

  factory DoctorKpis.fromJson(Map<String, dynamic> json) {
    return DoctorKpis(
      todayAppointments: _toInt(json['todayAppointments']),
      pendingAppointments: _toInt(json['pendingAppointments']),
      inProgressConsultations: _toInt(json['inProgressConsultations']),
      completedToday: _toInt(json['completedToday']),
    );
  }
}

class WeeklyBarPoint {
  final String day;
  final int count;

  const WeeklyBarPoint({required this.day, required this.count});

  factory WeeklyBarPoint.fromJson(Map<String, dynamic> json) {
    return WeeklyBarPoint(
      day: (json['day'] ?? '').toString(),
      count: _toInt(json['count']),
    );
  }
}

class DoctorNotificationItem {
  final String type;
  final String title;
  final String subtitle;

  const DoctorNotificationItem({
    required this.type,
    required this.title,
    required this.subtitle,
  });

  factory DoctorNotificationItem.fromJson(Map<String, dynamic> json) {
    return DoctorNotificationItem(
      type: (json['type'] ?? 'appointment').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
    );
  }
}

class NextPatientSummary {
  final String patientName;
  final String patientCode;
  final String phone;
  final String department;
  final String appointmentTime;
  final String type;

  const NextPatientSummary({
    required this.patientName,
    required this.patientCode,
    required this.phone,
    required this.department,
    required this.appointmentTime,
    required this.type,
  });

  factory NextPatientSummary.fromJson(Map<String, dynamic> json) {
    return NextPatientSummary(
      patientName: (json['patientName'] ?? '').toString(),
      patientCode: (json['patientCode'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      department: (json['department'] ?? '').toString(),
      appointmentTime: (json['appointmentTime'] ?? '').toString(),
      type: (json['type'] ?? 'OPD').toString(),
    );
  }
}

class DoctorDashboardData {
  final String doctorName;
  final String department;
  final String specialization;
  final String qualifications;
  final int fee;
  final String room;
  final String schedule;
  final String avatarUrl;
  final DoctorKpis kpis;
  final List<WeeklyBarPoint> thisWeek;
  final List<WeeklyBarPoint> lastWeek;
  final List<DoctorNotificationItem> notifications;
  final NextPatientSummary? nextPatient;

  const DoctorDashboardData({
    required this.doctorName,
    required this.department,
    required this.specialization,
    required this.qualifications,
    required this.fee,
    required this.room,
    required this.schedule,
    required this.avatarUrl,
    required this.kpis,
    required this.thisWeek,
    required this.lastWeek,
    required this.notifications,
    required this.nextPatient,
  });

  factory DoctorDashboardData.fromJson(Map<String, dynamic> json) {
    final doctorMap = json['doctor'] as Map<String, dynamic>? ?? {};
    final kpisMap = json['kpis'] as Map<String, dynamic>? ?? {};
    final trendMap = json['weeklyTrend'] as Map<String, dynamic>? ?? {};
    final rawThisWeek = trendMap['thisWeek'] as List<dynamic>? ?? [];
    final rawLastWeek = trendMap['lastWeek'] as List<dynamic>? ?? [];
    final rawNotifs = json['notifications'] as List<dynamic>? ?? [];
    final rawNextPatient = json['nextPatient'];

    return DoctorDashboardData(
      doctorName: (doctorMap['name'] ?? '').toString(),
      department: (doctorMap['department'] ?? '').toString(),
      specialization: (doctorMap['specialization'] ?? '').toString(),
      qualifications: (doctorMap['qualifications'] ?? 'MBBS, MD').toString(),
      fee: _toInt(doctorMap['fee']),
      room: (doctorMap['room'] ?? '101').toString(),
      schedule: (doctorMap['schedule'] ?? 'Mon - Sat, 09AM - 05PM').toString(),
      avatarUrl: (doctorMap['avatarUrl'] ?? '').toString(),
      kpis: DoctorKpis.fromJson(kpisMap),
      thisWeek: rawThisWeek
          .whereType<Map<String, dynamic>>()
          .map(WeeklyBarPoint.fromJson)
          .toList(),
      lastWeek: rawLastWeek
          .whereType<Map<String, dynamic>>()
          .map(WeeklyBarPoint.fromJson)
          .toList(),
      notifications: rawNotifs
          .whereType<Map<String, dynamic>>()
          .map(DoctorNotificationItem.fromJson)
          .toList(),
      nextPatient: rawNextPatient is Map<String, dynamic>
          ? NextPatientSummary.fromJson(rawNextPatient)
          : null,
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

class AppointmentRecord {
  final String id;
  final String code;
  final String patientName;
  final String phone;
  final String doctorName;
  final String department;
  final String date;
  final String time;
  final String type;
  final String status;
  final String patientAvatarUrl;
  final int patientAge;
  final String patientGender;
  final String patientUhid;
  final String doctorAvatarUrl;
  final int queuePosition;
  final int queueTotal;
  final int patientsAhead;
  final String currentlyServing;
  final int delayMinutes;
  final String delayReason;
  final int estimatedWaitMinutes;
  final int amount;
  final String queueApprovalStatus;
  final String queueExpiredReason;
  final String approvalDeadline;
  final String paymentStatus;

  const AppointmentRecord({
    required this.id,
    required this.code,
    required this.patientName,
    required this.phone,
    required this.doctorName,
    required this.department,
    required this.date,
    required this.time,
    required this.type,
    required this.status,
    this.patientAvatarUrl = '',
    this.patientAge = 0,
    this.patientGender = '',
    this.patientUhid = '',
    this.doctorAvatarUrl = '',
    this.queuePosition = 0,
    this.queueTotal = 0,
    this.patientsAhead = 0,
    this.currentlyServing = '',
    this.delayMinutes = 0,
    this.delayReason = '',
    this.estimatedWaitMinutes = 0,
    this.amount = 0,
    this.queueApprovalStatus = 'Approved',
    this.queueExpiredReason = '',
    this.approvalDeadline = '',
    this.paymentStatus = 'Pending',
  });

  factory AppointmentRecord.fromJson(Map<String, dynamic> json) {
    return AppointmentRecord(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      patientName: (json['patientName'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      doctorName: (json['doctorName'] ?? '').toString(),
      department: (json['department'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      time: (json['time'] ?? '').toString(),
      type: (json['type'] ?? 'OPD').toString(),
      status: (json['status'] ?? 'Scheduled').toString(),
      patientAvatarUrl: (json['patientAvatarUrl'] ?? '').toString(),
      patientAge: _toInt(json['patientAge']),
      patientGender: (json['patientGender'] ?? '').toString(),
      patientUhid: (json['patientUhid'] ?? '').toString(),
      doctorAvatarUrl: (json['doctorAvatarUrl'] ?? '').toString(),
      queuePosition: _toInt(json['queuePosition']),
      queueTotal: _toInt(json['queueTotal']),
      patientsAhead: _toInt(json['patientsAhead']),
      currentlyServing: (json['currentlyServing'] ?? '').toString(),
      delayMinutes: _toInt(json['delayMinutes']),
      delayReason: (json['delayReason'] ?? '').toString(),
      estimatedWaitMinutes: _toInt(json['estimatedWaitMinutes']),
      amount: _toInt(json['amount']),
      queueApprovalStatus: (json['queueApprovalStatus'] ?? 'Approved').toString(),
      queueExpiredReason: (json['queueExpiredReason'] ?? '').toString(),
      approvalDeadline: (json['approvalDeadline'] ?? '').toString(),
      paymentStatus: (json['paymentStatus'] ?? 'Pending').toString(),
    );
  }
}

class LabCatalogTest {
  final String id;
  final String name;
  final String category;
  final double price;
  final String turnaroundTime;

  const LabCatalogTest({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.turnaroundTime,
  });

  factory LabCatalogTest.fromJson(Map<String, dynamic> json) {
    return LabCatalogTest(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? json['testName'] ?? '').toString(),
      category: (json['category'] ?? 'Pathology').toString(),
      price: (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : double.tryParse(json['price']?.toString() ?? '') ?? 0,
      turnaroundTime: (json['turnaroundTime'] ?? 'Same Day').toString(),
    );
  }
}

class ConsultationRecord {
  final String id;
  final String code;
  final String patientName;
  final String doctorName;
  final String department;
  final String date;
  final String diagnosis;
  final String notes;
  final String status;

  const ConsultationRecord({
    required this.id,
    required this.code,
    required this.patientName,
    required this.doctorName,
    required this.department,
    required this.date,
    required this.diagnosis,
    required this.notes,
    required this.status,
  });

  factory ConsultationRecord.fromJson(Map<String, dynamic> json) {
    return ConsultationRecord(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      patientName: (json['patientName'] ?? '').toString(),
      doctorName: (json['doctorName'] ?? '').toString(),
      department: (json['department'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      diagnosis: (json['diagnosis'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      status: (json['status'] ?? 'Completed').toString(),
    );
  }
}

class DoctorLabReportItem {
  final String id;
  final String reportCode;
  final String patientName;
  final String testName;
  final String technician;
  final String publishedDate;
  final String resultSummary;
  final String status;
  final String findings;
  final List<({String parameter, String result, String normalRange})> parameters;

  const DoctorLabReportItem({
    required this.id,
    required this.reportCode,
    required this.patientName,
    required this.testName,
    required this.technician,
    required this.publishedDate,
    required this.resultSummary,
    required this.status,
    required this.findings,
    this.parameters = const [],
  });

  factory DoctorLabReportItem.fromJson(Map<String, dynamic> json) {
    final rawParams = json['parameters'] as List<dynamic>? ?? [];
    return DoctorLabReportItem(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      reportCode: (json['reportCode'] ?? '').toString(),
      patientName: (json['patientName'] ?? '').toString(),
      testName: (json['testName'] ?? '').toString(),
      technician: (json['technician'] ?? '').toString(),
      publishedDate: (json['publishedDate'] ?? '').toString(),
      resultSummary: (json['resultSummary'] ?? 'Pending').toString(),
      status: (json['status'] ?? 'Draft').toString(),
      findings: (json['findings'] ?? '').toString(),
      parameters: rawParams.whereType<Map<String, dynamic>>().map((p) {
        return (
          parameter: (p['parameter'] ?? '').toString(),
          result: (p['result'] ?? '').toString(),
          normalRange: (p['normalRange'] ?? '').toString(),
        );
      }).toList(),
    );
  }
}

class DoctorService {
  DoctorService._();

  static final DoctorService instance = DoctorService._();

  Future<DoctorDashboardData> fetchDashboard() async {
    final token = SessionManager.instance.token;
    final response = await ApiClient.instance.get(
      ApiConfig.doctorDashboard,
      token: token,
    );
    return DoctorDashboardData.fromJson(response);
  }

  Future<List<AppointmentRecord>> fetchAppointments() async {
    final token = SessionManager.instance.token;
    final response = await ApiClient.instance.get(
      ApiConfig.appointments,
      token: token,
    );
    final raw = response['appointments'] as List<dynamic>? ?? [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(AppointmentRecord.fromJson)
        .toList();
  }

  Future<AppointmentRecord> updateAppointment(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final token = SessionManager.instance.token;
    final response = await ApiClient.instance.put(
      '${ApiConfig.appointments}/$id',
      payload,
      token: token,
    );
    return AppointmentRecord.fromJson(
      response['appointment'] as Map<String, dynamic>? ?? {},
    );
  }

  Future<List<ConsultationRecord>> fetchConsultations({
    String? patientName,
  }) async {
    final token = SessionManager.instance.token;
    final response = await ApiClient.instance.get(
      ApiConfig.consultations,
      token: token,
    );
    final raw = response['consultations'] as List<dynamic>? ?? [];
    final all = raw
        .whereType<Map<String, dynamic>>()
        .map(ConsultationRecord.fromJson)
        .toList();
    if (patientName != null && patientName.trim().isNotEmpty) {
      final target = patientName.trim().toLowerCase();
      return all
          .where((c) => c.patientName.trim().toLowerCase() == target)
          .toList();
    }
    return all;
  }

  Future<void> createConsultation({
    required String patientName,
    required String doctorName,
    required String department,
    required String diagnosis,
    required String vitals,
    required String notes,
  }) async {
    final token = SessionManager.instance.token;
    await ApiClient.instance.post(
      ApiConfig.consultations,
      {
        'patientName': patientName,
        'doctorName': doctorName,
        'department': department,
        'diagnosis': diagnosis,
        'vitals': vitals,
        'notes': notes,
        'status': 'Completed',
      },
      token: token,
    );
  }

  Future<void> createPrescription({
    required String patientName,
    required String doctorName,
    required List<Map<String, String>> medicines,
  }) async {
    final token = SessionManager.instance.token;
    await ApiClient.instance.post(
      ApiConfig.prescriptions,
      {
        'patientName': patientName,
        'doctorName': doctorName,
        'medicines': medicines,
        'status': 'Issued',
      },
      token: token,
    );
  }

  Future<List<LabCatalogTest>> fetchLabCatalog() async {
    final token = SessionManager.instance.token;
    final response = await ApiClient.instance.get(
      ApiConfig.labCatalog,
      token: token,
    );
    final raw = response['labTests'] as List<dynamic>? ??
        response['tests'] as List<dynamic>? ??
        [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(LabCatalogTest.fromJson)
        .toList();
  }

  Future<List<({String id, String name, String department, String hospitalName})>>
      fetchAvailableLabs() async {
    final token = SessionManager.instance.token;
    final response = await ApiClient.instance.get(
      '${ApiConfig.testOrders}/labs',
      token: token,
    );
    final raw = response['labs'] as List<dynamic>? ?? [];
    return raw.whereType<Map<String, dynamic>>().map((l) {
      return (
        id: (l['id'] ?? '').toString(),
        name: (l['name'] ?? '').toString(),
        department: (l['department'] ?? '').toString(),
        hospitalName: (l['hospitalName'] ?? '').toString(),
      );
    }).toList();
  }

  Future<void> createTestOrder({
    required String patientName,
    required String testName,
    required String doctorName,
    required String priority,
    String? labId,
    String? labName,
  }) async {
    final token = SessionManager.instance.token;
    await ApiClient.instance.post(
      ApiConfig.testOrders,
      {
        'patientName': patientName,
        'testName': testName,
        'doctorName': doctorName,
        'priority': priority,
        'status': 'Requested',
        if (labId != null && labId.isNotEmpty) 'labId': labId,
        if (labName != null && labName.isNotEmpty) 'labName': labName,
      },
      token: token,
    );
  }

  Future<AuthUser> updateMyProfile({
    String? name,
    String? email,
    String? phone,
    String? department,
    String? specialization,
    String? qualifications,
    String? fee,
    String? room,
    String? schedule,
    File? avatarFile,
  }) async {
    final token = SessionManager.instance.token;
    final fields = <String, String>{
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (department != null) 'department': department,
      if (specialization != null) 'specialization': specialization,
      if (qualifications != null) 'qualifications': qualifications,
      if (fee != null) 'fee': fee,
      if (room != null) 'room': room,
      if (schedule != null) 'schedule': schedule,
    };

    final response = await ApiClient.instance.uploadMultipart(
      method: 'PUT',
      path: ApiConfig.doctorProfile,
      fields: fields,
      file: avatarFile,
      token: token,
    );

    final rawUser = response['user'];
    if (rawUser is Map<String, dynamic> && token != null && token.isNotEmpty) {
      final updatedUser = AuthUser.fromJson(rawUser);
      await SessionManager.instance.saveSession(token: token, user: updatedUser);
      return updatedUser;
    }
    return SessionManager.instance.currentUser!;
  }

  Future<void> approveAppointmentQueue(String id) async {
    await updateAppointment(id, {
      'queueApprovalStatus': 'Approved',
      'paymentStatus': 'Paid',
    });
  }

  Future<void> updateQueueStatus({
    required int delayMinutes,
    String reason = '',
    String? date,
  }) async {
    final token = SessionManager.instance.token;
    await ApiClient.instance.put(
      '${ApiConfig.appointments}/queue-status',
      {
        'delayMinutes': delayMinutes,
        'reason': reason,
        if (date != null && date.isNotEmpty) 'date': date,
      },
      token: token,
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final token = SessionManager.instance.token;
    await ApiClient.instance.put(
      ApiConfig.changePassword,
      {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
      token: token,
    );
  }

  Future<List<DoctorLabReportItem>> fetchLabReports() async {
    final token = SessionManager.instance.token;
    final response = await ApiClient.instance.get(
      ApiConfig.labReports,
      token: token,
    );
    final raw = response['reports'] as List<dynamic>? ??
        response['labReports'] as List<dynamic>? ??
        [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(DoctorLabReportItem.fromJson)
        .toList();
  }
}
