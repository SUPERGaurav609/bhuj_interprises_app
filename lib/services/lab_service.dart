import 'dart:io';
import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/session/session_manager.dart';

class LabTestOrderModel {
  final String id;
  final String orderCode;
  final String patientName;
  final String testName;
  final String doctorName;
  final String labName;
  final String orderDate;
  final String priority;
  final String status;
  final bool hasPublishedReport;

  const LabTestOrderModel({
    required this.id,
    required this.orderCode,
    required this.patientName,
    required this.testName,
    required this.doctorName,
    this.labName = '',
    required this.orderDate,
    required this.priority,
    required this.status,
    this.hasPublishedReport = false,
  });

  factory LabTestOrderModel.fromJson(Map<String, dynamic> json) {
    final statusStr = (json['status'] ?? 'Requested').toString();
    return LabTestOrderModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      orderCode: (json['orderCode'] ?? '').toString(),
      patientName: (json['patientName'] ?? '').toString(),
      testName: (json['testName'] ?? '').toString(),
      doctorName: (json['doctorName'] ?? '').toString(),
      labName: (json['labName'] ?? '').toString(),
      orderDate: (json['orderDate'] ?? '').toString(),
      priority: (json['priority'] ?? 'Normal').toString(),
      status: statusStr,
      hasPublishedReport:
          json['hasPublishedReport'] == true || statusStr == 'Published',
    );
  }
}

class LabCatalogTestModel {
  final String id;
  final String name;
  final String code;
  final String category;
  final double price;
  final String turnaround;
  final String sampleType;
  final String normalRange;
  final String status;

  const LabCatalogTestModel({
    required this.id,
    required this.name,
    required this.code,
    required this.category,
    required this.price,
    required this.turnaround,
    required this.sampleType,
    required this.normalRange,
    required this.status,
  });

  factory LabCatalogTestModel.fromJson(Map<String, dynamic> json) {
    return LabCatalogTestModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      category: (json['category'] ?? 'Pathology').toString(),
      price: (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : double.tryParse(json['price']?.toString() ?? '') ?? 0,
      turnaround: (json['turnaround'] ?? 'Same Day').toString(),
      sampleType: (json['sampleType'] ?? 'Blood').toString(),
      normalRange: (json['normalRange'] ?? 'See reference').toString(),
      status: (json['status'] ?? 'Active').toString(),
    );
  }
}

class LabParameterEntry {
  final String parameter;
  final String result;
  final String normalRange;

  const LabParameterEntry({
    required this.parameter,
    required this.result,
    required this.normalRange,
  });

  factory LabParameterEntry.fromJson(Map<String, dynamic> json) {
    return LabParameterEntry(
      parameter: (json['parameter'] ?? '').toString(),
      result: (json['result'] ?? '').toString(),
      normalRange: (json['normalRange'] ?? '').toString(),
    );
  }

  Map<String, String> toJson() => {
        'parameter': parameter,
        'result': result,
        'normalRange': normalRange,
      };
}

class LabReportModel {
  final String id;
  final String reportCode;
  final String patientName;
  final String testName;
  final String technician;
  final String publishedDate;
  final String resultSummary;
  final String status;
  final String findings;
  final String fileName;
  final List<LabParameterEntry> parameters;

  const LabReportModel({
    required this.id,
    required this.reportCode,
    required this.patientName,
    required this.testName,
    required this.technician,
    required this.publishedDate,
    required this.resultSummary,
    required this.status,
    required this.findings,
    required this.fileName,
    required this.parameters,
  });

  factory LabReportModel.fromJson(Map<String, dynamic> json) {
    final rawParams = json['parameters'] as List<dynamic>? ?? [];
    return LabReportModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      reportCode: (json['reportCode'] ?? '').toString(),
      patientName: (json['patientName'] ?? '').toString(),
      testName: (json['testName'] ?? '').toString(),
      technician: (json['technician'] ?? '').toString(),
      publishedDate: (json['publishedDate'] ?? '').toString(),
      resultSummary: (json['resultSummary'] ?? 'Pending').toString(),
      status: (json['status'] ?? 'Draft').toString(),
      findings: (json['findings'] ?? '').toString(),
      fileName: (json['fileName'] ?? '').toString(),
      parameters: rawParams
          .whereType<Map<String, dynamic>>()
          .map(LabParameterEntry.fromJson)
          .toList(),
    );
  }
}

class LabService {
  LabService._();

  static final LabService instance = LabService._();

  Future<List<LabTestOrderModel>> fetchTestOrders() async {
    final token = SessionManager.instance.token;
    final res = await ApiClient.instance.get(ApiConfig.testOrders, token: token);
    final raw = res['testOrders'] as List<dynamic>? ?? [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(LabTestOrderModel.fromJson)
        .toList();
  }

  Future<LabTestOrderModel> createTestOrder({
    required String patientName,
    required String testName,
    required String doctorName,
    required String orderDate,
    String priority = 'Normal',
    String status = 'Requested',
  }) async {
    final token = SessionManager.instance.token;
    final res = await ApiClient.instance.post(
      ApiConfig.testOrders,
      {
        'patientName': patientName,
        'testName': testName,
        'doctorName': doctorName,
        'orderDate': orderDate,
        'priority': priority,
        'status': status,
      },
      token: token,
    );
    return LabTestOrderModel.fromJson(
      res['testOrder'] as Map<String, dynamic>? ?? {},
    );
  }

  Future<LabTestOrderModel> updateTestOrderStatus({
    required String orderId,
    required String status,
  }) async {
    final token = SessionManager.instance.token;
    final res = await ApiClient.instance.put(
      '${ApiConfig.testOrders}/$orderId',
      {'status': status},
      token: token,
    );
    return LabTestOrderModel.fromJson(
      res['testOrder'] as Map<String, dynamic>? ?? {},
    );
  }

  Future<List<LabCatalogTestModel>> fetchLabCatalog() async {
    final token = SessionManager.instance.token;
    final res = await ApiClient.instance.get(ApiConfig.labCatalog, token: token);
    final raw = res['tests'] as List<dynamic>? ?? [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(LabCatalogTestModel.fromJson)
        .toList();
  }

  Future<List<LabReportModel>> fetchLabReports() async {
    final token = SessionManager.instance.token;
    final res = await ApiClient.instance.get(ApiConfig.labReports, token: token);
    final raw = res['labReports'] as List<dynamic>? ??
        res['reports'] as List<dynamic>? ??
        [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(LabReportModel.fromJson)
        .toList();
  }

  Future<LabReportModel> createLabReport({
    required String patientName,
    required String testName,
    required String technician,
    required String publishedDate,
    required String resultSummary,
    required String status,
    String findings = '',
    String fileName = '',
    List<LabParameterEntry> parameters = const [],
  }) async {
    final token = SessionManager.instance.token;
    final res = await ApiClient.instance.post(
      ApiConfig.labReports,
      {
        'patientName': patientName,
        'testName': testName,
        'technician': technician,
        'publishedDate': publishedDate,
        'resultSummary': resultSummary,
        'status': status,
        'findings': findings,
        'fileName': fileName,
        'parameters': parameters.map((p) => p.toJson()).toList(),
      },
      token: token,
    );
    return LabReportModel.fromJson(
      res['labReport'] as Map<String, dynamic>? ?? {},
    );
  }

  Future<LabReportModel> updateLabReport({
    required String reportId,
    String? resultSummary,
    String? status,
    String? findings,
    String? fileName,
    List<LabParameterEntry>? parameters,
  }) async {
    final token = SessionManager.instance.token;
    final res = await ApiClient.instance.put(
      '${ApiConfig.labReports}/$reportId',
      {
        if (resultSummary != null) 'resultSummary': resultSummary,
        if (status != null) 'status': status,
        if (findings != null) 'findings': findings,
        if (fileName != null) 'fileName': fileName,
        if (parameters != null)
          'parameters': parameters.map((p) => p.toJson()).toList(),
      },
      token: token,
    );
    return LabReportModel.fromJson(
      res['labReport'] as Map<String, dynamic>? ?? {},
    );
  }

  Future<List<String>> fetchPatientNames() async {
    final token = SessionManager.instance.token;
    final res = await ApiClient.instance.get(ApiConfig.patients, token: token);
    final raw = res['patients'] as List<dynamic>? ?? [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map((p) => (p['name'] ?? '').toString().trim())
        .where((n) => n.isNotEmpty)
        .toList();
  }

  Future<List<String>> fetchDoctorNames() async {
    final token = SessionManager.instance.token;
    final res = await ApiClient.instance.get(ApiConfig.doctors, token: token);
    final raw = res['doctors'] as List<dynamic>? ?? [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map((d) => (d['name'] ?? '').toString().trim())
        .where((n) => n.isNotEmpty)
        .toList();
  }

  Future<AuthUser> fetchMyProfile() async {
    final token = SessionManager.instance.token;
    final res = await ApiClient.instance.get(ApiConfig.authMe, token: token);
    final rawUser = res['user'] as Map<String, dynamic>? ?? {};
    final user = AuthUser.fromJson(rawUser);
    if (token != null && token.isNotEmpty) {
      await SessionManager.instance.saveSession(token: token, user: user);
    }
    return user;
  }

  Future<AuthUser> updateMyProfile({
    String? fullName,
    String? email,
    String? phone,
    String? designation,
    String? department,
    File? avatarFile,
  }) async {
    final token = SessionManager.instance.token;
    final fields = <String, String>{
      if (fullName != null) 'fullName': fullName,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (designation != null) 'designation': designation,
      if (department != null) 'department': department,
    };

    final res = await ApiClient.instance.uploadMultipart(
      method: 'PUT',
      path: ApiConfig.authMe,
      fields: fields,
      file: avatarFile,
      token: token,
    );
    final rawUser = res['user'] as Map<String, dynamic>? ?? {};
    final user = AuthUser.fromJson(rawUser);
    if (token != null && token.isNotEmpty) {
      await SessionManager.instance.saveSession(token: token, user: user);
    }
    return user;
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
}
