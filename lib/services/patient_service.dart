import 'dart:io';

import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/session/session_manager.dart';
import 'doctor_service.dart';

class PublicDoctorItem {
  final String id;
  final String name;
  final String phone;
  final String department;
  final String hospitalId;
  final String hospitalName;
  final String specialization;
  final List<String> diseases;
  final String qualifications;
  final int fee;
  final String room;
  final String schedule;
  final String avatarUrl;
  final String status;

  const PublicDoctorItem({
    required this.id,
    required this.name,
    this.phone = '',
    required this.department,
    this.hospitalId = '',
    this.hospitalName = '',
    required this.specialization,
    this.diseases = const [],
    required this.qualifications,
    required this.fee,
    required this.room,
    required this.schedule,
    required this.avatarUrl,
    required this.status,
  });

  factory PublicDoctorItem.fromJson(Map<String, dynamic> json) {
    final rawDiseases = json['diseases'] as List<dynamic>? ?? [];
    return PublicDoctorItem(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      department: (json['department'] ?? 'General').toString(),
      hospitalId: (json['hospitalId'] ?? '').toString(),
      hospitalName: (json['hospitalName'] ?? '').toString(),
      specialization: (json['specialization'] ?? 'Physician').toString(),
      diseases: rawDiseases.map((e) => e.toString()).where((e) => e.isNotEmpty).toList(),
      qualifications: (json['qualifications'] ?? 'MBBS').toString(),
      fee: (json['fee'] is num)
          ? (json['fee'] as num).toInt()
          : int.tryParse(json['fee']?.toString() ?? '') ?? 500,
      room: (json['room'] ?? '101').toString(),
      schedule: (json['schedule'] ?? 'Mon-Sat, 10-2 PM').toString(),
      avatarUrl: (json['avatarUrl'] ?? '').toString(),
      status: (json['status'] ?? 'Active').toString(),
    );
  }
}

class PublicHospitalItem {
  final String id;
  final String name;
  final String code;
  final String city;
  final String address;
  final String phone;
  final int doctorsCount;
  final String status;

  const PublicHospitalItem({
    required this.id,
    required this.name,
    this.code = '',
    this.city = '',
    this.address = '',
    this.phone = '',
    this.doctorsCount = 0,
    this.status = 'Active',
  });

  factory PublicHospitalItem.fromJson(Map<String, dynamic> json) {
    return PublicHospitalItem(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      doctorsCount: (json['doctorsCount'] is num)
          ? (json['doctorsCount'] as num).toInt()
          : int.tryParse(json['doctorsCount']?.toString() ?? '') ?? 0,
      status: (json['status'] ?? 'Active').toString(),
    );
  }
}

class DiseaseOptionItem {
  final String name;
  final String category;
  final List<String> departments;

  const DiseaseOptionItem({
    required this.name,
    this.category = 'General',
    this.departments = const [],
  });

  factory DiseaseOptionItem.fromJson(Map<String, dynamic> json) {
    final rawDepts = json['departments'] as List<dynamic>? ?? [];
    return DiseaseOptionItem(
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? 'General').toString(),
      departments: rawDepts.map((e) => e.toString()).where((e) => e.isNotEmpty).toList(),
    );
  }
}

class PatientPrescriptionItem {
  final String id;
  final String code;
  final String patientName;
  final String doctorName;
  final String date;
  final String status;
  final List<({String name, String dosage, String duration})> medicines;

  const PatientPrescriptionItem({
    required this.id,
    required this.code,
    required this.patientName,
    required this.doctorName,
    required this.date,
    required this.status,
    required this.medicines,
  });

  factory PatientPrescriptionItem.fromJson(Map<String, dynamic> json) {
    final rawMeds = json['medicines'] as List<dynamic>? ?? [];
    return PatientPrescriptionItem(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      patientName: (json['patientName'] ?? '').toString(),
      doctorName: (json['doctorName'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      status: (json['status'] ?? 'Pending').toString(),
      medicines: rawMeds.whereType<Map<String, dynamic>>().map((m) {
        return (
          name: (m['name'] ?? '').toString(),
          dosage: (m['dosage'] ?? '').toString(),
          duration: (m['duration'] ?? '').toString(),
        );
      }).toList(),
    );
  }
}

class PatientTestOrderItem {
  final String id;
  final String orderCode;
  final String patientName;
  final String testName;
  final String doctorName;
  final String orderDate;
  final String priority;
  final String status;

  const PatientTestOrderItem({
    required this.id,
    required this.orderCode,
    required this.patientName,
    required this.testName,
    required this.doctorName,
    required this.orderDate,
    required this.priority,
    required this.status,
  });

  factory PatientTestOrderItem.fromJson(Map<String, dynamic> json) {
    return PatientTestOrderItem(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      orderCode: (json['orderCode'] ?? '').toString(),
      patientName: (json['patientName'] ?? '').toString(),
      testName: (json['testName'] ?? '').toString(),
      doctorName: (json['doctorName'] ?? '').toString(),
      orderDate: (json['orderDate'] ?? '').toString(),
      priority: (json['priority'] ?? 'Normal').toString(),
      status: (json['status'] ?? 'Requested').toString(),
    );
  }
}

class PatientProfileData {
  final String uhid;
  final String name;
  final String email;
  final String phone;
  final int age;
  final String gender;
  final String bloodGroup;
  final String avatarUrl;
  final String status;

  const PatientProfileData({
    required this.uhid,
    required this.name,
    required this.email,
    required this.phone,
    required this.age,
    required this.gender,
    required this.bloodGroup,
    required this.avatarUrl,
    required this.status,
  });

  factory PatientProfileData.fromResponse(Map<String, dynamic> json) {
    final userMap = json['user'] as Map<String, dynamic>? ?? {};
    final patMap = json['patient'] as Map<String, dynamic>? ?? {};
    return PatientProfileData(
      uhid: (patMap['uhid'] ?? '').toString(),
      name: (patMap['name'] ?? userMap['fullName'] ?? '').toString(),
      email: (patMap['email'] ?? userMap['email'] ?? '').toString(),
      phone: (patMap['phone'] ?? userMap['phone'] ?? '').toString(),
      age: (patMap['age'] is num)
          ? (patMap['age'] as num).toInt()
          : int.tryParse(patMap['age']?.toString() ?? '') ?? 0,
      gender: (patMap['gender'] ?? '').toString(),
      bloodGroup: (patMap['bloodGroup'] ?? '').toString(),
      avatarUrl: (patMap['avatarUrl'] ?? userMap['avatarUrl'] ?? '').toString(),
      status: (patMap['status'] ?? 'Active').toString(),
    );
  }
}

class PatientService {
  PatientService._();

  static final PatientService instance = PatientService._();

  Future<List<PublicHospitalItem>> fetchHospitals() async {
    final token = SessionManager.instance.token;
    final response = await ApiClient.instance.get(
      ApiConfig.hospitals,
      token: token,
    );
    final raw = response['hospitals'] as List<dynamic>? ?? [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(PublicHospitalItem.fromJson)
        .where((h) => h.status == 'Active')
        .toList();
  }

  Future<List<DiseaseOptionItem>> fetchDiseases() async {
    final token = SessionManager.instance.token;
    final response = await ApiClient.instance.get(
      ApiConfig.doctorDiseases,
      token: token,
    );
    final raw = response['diseases'] as List<dynamic>? ?? [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(DiseaseOptionItem.fromJson)
        .where((d) => d.name.isNotEmpty)
        .toList();
  }

  Future<List<PublicDoctorItem>> fetchDoctors({
    String? hospitalId,
    String? disease,
  }) async {
    final token = SessionManager.instance.token;
    final params = <String, String>{};
    if (hospitalId != null && hospitalId.trim().isNotEmpty) {
      params['hospitalId'] = hospitalId.trim();
    }
    if (disease != null && disease.trim().isNotEmpty) {
      params['disease'] = disease.trim();
    }
    final query = params.isEmpty
        ? ''
        : '?${Uri(queryParameters: params).query}';
    final response = await ApiClient.instance.get(
      '${ApiConfig.doctors}$query',
      token: token,
    );
    final raw = response['doctors'] as List<dynamic>? ?? [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(PublicDoctorItem.fromJson)
        .where((d) => d.status == 'Active')
        .toList();
  }

  Future<AppointmentRecord> bookAppointment({
    required String doctorName,
    required String department,
    required String date,
    required String time,
    String type = 'OPD',
  }) async {
    final token = SessionManager.instance.token;
    final user = SessionManager.instance.currentUser;
    final response = await ApiClient.instance.post(ApiConfig.appointments, {
      'patientName': user?.fullName ?? 'Patient',
      'phone': user?.phone ?? '+91 98765 00000',
      'doctorName': doctorName,
      'department': department,
      'date': date,
      'time': time,
      'type': type,
      'status': 'Scheduled',
    }, token: token);
    return AppointmentRecord.fromJson(
      response['appointment'] as Map<String, dynamic>? ?? {},
    );
  }

  Future<List<AppointmentRecord>> fetchMyAppointments() async {
    return DoctorService.instance.fetchAppointments();
  }

  Future<void> cancelAppointment(String id) async {
    await DoctorService.instance.updateAppointment(id, {'status': 'Cancelled'});
  }

  Future<List<ConsultationRecord>> fetchMyConsultations() async {
    return DoctorService.instance.fetchConsultations();
  }

  Future<List<PatientPrescriptionItem>> fetchMyPrescriptions() async {
    final token = SessionManager.instance.token;
    final response = await ApiClient.instance.get(
      ApiConfig.prescriptions,
      token: token,
    );
    final raw = response['prescriptions'] as List<dynamic>? ?? [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(PatientPrescriptionItem.fromJson)
        .toList();
  }

  Future<List<DoctorLabReportItem>> fetchMyLabReports() async {
    return DoctorService.instance.fetchLabReports();
  }

  Future<List<PatientTestOrderItem>> fetchMyTestOrders() async {
    final token = SessionManager.instance.token;
    final response = await ApiClient.instance.get(
      ApiConfig.testOrders,
      token: token,
    );
    final rawList = response['testOrders'] as List<dynamic>? ?? [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(PatientTestOrderItem.fromJson)
        .toList();
  }

  Future<PatientProfileData> fetchMyProfile() async {
    final token = SessionManager.instance.token;
    final response = await ApiClient.instance.get(
      ApiConfig.patientMe,
      token: token,
    );
    return PatientProfileData.fromResponse(response);
  }

  Future<PatientProfileData> updateMyProfile({
    String? name,
    String? email,
    String? phone,
    String? age,
    String? gender,
    String? bloodGroup,
    File? avatarFile,
  }) async {
    final token = SessionManager.instance.token;
    final fields = <String, String>{
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (age != null) 'age': age,
      if (gender != null) 'gender': gender,
      if (bloodGroup != null) 'bloodGroup': bloodGroup,
    };

    final response = await ApiClient.instance.uploadMultipart(
      method: 'PUT',
      path: ApiConfig.patientMe,
      fields: fields,
      file: avatarFile,
      token: token,
    );

    final rawUser = response['user'];
    if (rawUser is Map<String, dynamic> && token != null && token.isNotEmpty) {
      await SessionManager.instance.saveSession(
        token: token,
        user: AuthUser.fromJson(rawUser),
      );
    }
    return PatientProfileData.fromResponse(response);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final token = SessionManager.instance.token;
    await ApiClient.instance.put(ApiConfig.changePassword, {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    }, token: token);
  }
}
