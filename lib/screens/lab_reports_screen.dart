import 'package:flutter/material.dart';
import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/session/session_manager.dart';
import '../services/doctor_service.dart';

class LabReportsScreen extends StatefulWidget {
  const LabReportsScreen({
    super.key,
    this.onBack,
  });

  final VoidCallback? onBack;

  @override
  State<LabReportsScreen> createState() => _LabReportsScreenState();
}

class _LabReportsScreenState extends State<LabReportsScreen> {
  int _selectedTab = 0; // 0: All, 1: Pending, 2: Published
  bool _isLoading = true;
  String? _errorMessage;
  List<DoctorLabReportItem> _apiReports = const [];
  List<Map<String, dynamic>> _apiOrders = const [];

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    if (!mounted) return;
    setState(() {
      _isLoading = _apiReports.isEmpty && _apiOrders.isEmpty;
      _errorMessage = null;
    });
    try {
      final token = SessionManager.instance.token;
      final results = await Future.wait([
        DoctorService.instance.fetchLabReports(),
        ApiClient.instance.get(ApiConfig.testOrders, token: token),
      ]);
      final reports = results[0] as List<DoctorLabReportItem>;
      final orderRes = results[1] as Map<String, dynamic>;
      final rawOrders = (orderRes['testOrders'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();
      if (!mounted) return;
      setState(() {
        _apiReports = reports;
        _apiOrders = rawOrders;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to load lab reports.';
        _isLoading = false;
      });
    }
  }

  List<_LabReportItem> get _reports {
    final reportCards = _apiReports.map((r) {
      final isPublished = r.status == 'Published';
      final params = <_ReportParam>[
        for (final p in r.parameters)
          _ReportParam(p.parameter, p.result, p.normalRange),
        if (r.findings.isNotEmpty)
          _ReportParam('Findings', r.findings, r.resultSummary),
      ];
      return _LabReportItem(
        title: r.testName,
        meta: '${r.publishedDate} • ${r.reportCode}',
        status: isPublished ? 'Published' : 'Pending',
        iconBg: isPublished
            ? const Color(0xFFE0F2FE)
            : const Color(0xFFFFEDD5),
        iconColor: isPublished
            ? const Color(0xFF0284C7)
            : const Color(0xFFEA580C),
        patientName: r.patientName,
        summary: r.resultSummary,
        parameters: params,
      );
    }).toList();

    final pendingOrders = _apiOrders
        .where((o) => (o['status'] ?? '').toString() != 'Published')
        .map((o) {
      final st = (o['status'] ?? 'Requested').toString();
      return _LabReportItem(
        title: (o['testName'] ?? 'Lab Test').toString(),
        meta: '${o['orderDate'] ?? ''} • ${o['orderCode'] ?? ''}',
        status: 'Pending',
        iconBg: const Color(0xFFFFEDD5),
        iconColor: const Color(0xFFEA580C),
        patientName: (o['patientName'] ?? '').toString(),
        summary: 'Stage: $st',
        parameters: [
          _ReportParam('Current Stage', st, 'Lab Pipeline'),
          _ReportParam(
            'Priority',
            (o['priority'] ?? 'Normal').toString(),
            'Order',
          ),
        ],
      );
    }).toList();

    return [...reportCards, ...pendingOrders];
  }

  void _showReportPreview(_LabReportItem report) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    report.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F7EF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      report.summary,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF00A878),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${report.patientName} · ${report.meta}',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF5C6D70),
                ),
              ),
              const SizedBox(height: 14),
              for (final p in report.parameters)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F7F5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE4EFEC)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0B1315),
                            ),
                          ),
                          Text(
                            'Normal: ${p.normalRange}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        p.value,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF00A878),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _reports.where((r) {
      if (_selectedTab == 1) return r.status == 'Pending';
      if (_selectedTab == 2) return r.status == 'Published';
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Top Header
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 16, 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (widget.onBack != null) {
                      widget.onBack!();
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 20,
                    color: Color(0xFF0B1315),
                  ),
                ),
                const Expanded(
                  child: Text(
                    'Lab Reports',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),

          // Filter Tabs
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: Row(
              children: [
                Expanded(
                  child: _FilterTab(
                    label: 'All',
                    selected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FilterTab(
                    label: 'Pending',
                    selected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FilterTab(
                    label: 'Published',
                    selected: _selectedTab == 2,
                    onTap: () => setState(() => _selectedTab = 2),
                  ),
                ),
              ],
            ),
          ),

          // Reports List + Up-to-date Status Card
          Expanded(
            child: RefreshIndicator(
              color: const Color(0xFF00A878),
              onRefresh: _loadReports,
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF00A878),
                      ),
                    )
                  : _errorMessage != null
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 40),
                            Center(
                              child: Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Center(
                              child: ElevatedButton(
                                onPressed: _loadReports,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00A878),
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Retry'),
                              ),
                            ),
                          ],
                        )
                      : SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (filtered.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 40),
                                  child: Center(
                                    child: Text(
                                      'No lab reports found in this category.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF5C6D70),
                                      ),
                                    ),
                                  ),
                                ),
                  for (final report in filtered) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE4EFEC)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00A878)
                                .withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: report.iconBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.description_rounded,
                              size: 24,
                              color: report.iconColor,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  report.title,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0B1315),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  report.meta,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF5C6D70),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => _showReportPreview(report),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE3F7EF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'View',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF00A878),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 8),

                  // Bottom "All reports are up to date" Card
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F9F7),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE4EFEC)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: const BoxDecoration(
                            color: Color(0xFFCBEFE3),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 38,
                            color: Color(0xFF00A878),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'All reports are up to date',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ],
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF00A878) : const Color(0xFFF0F7F5),
          borderRadius: BorderRadius.circular(12),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF00A878).withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF1E293B),
          ),
        ),
      ),
    );
  }
}

class _LabReportItem {
  const _LabReportItem({
    required this.title,
    required this.meta,
    required this.status,
    required this.iconBg,
    required this.iconColor,
    required this.patientName,
    required this.summary,
    required this.parameters,
  });

  final String title;
  final String meta;
  final String status;
  final Color iconBg;
  final Color iconColor;
  final String patientName;
  final String summary;
  final List<_ReportParam> parameters;
}

class _ReportParam {
  const _ReportParam(this.name, this.value, this.normalRange);

  final String name;
  final String value;
  final String normalRange;
}
