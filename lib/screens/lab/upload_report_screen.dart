import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/session/session_manager.dart';
import '../../services/lab_service.dart';
import 'lab_results_screen.dart';

class UploadReportScreen extends StatefulWidget {
  const UploadReportScreen({
    super.key,
    this.initialOrder,
  });

  final LabTestOrderModel? initialOrder;

  @override
  State<UploadReportScreen> createState() => _UploadReportScreenState();
}

class _UploadReportScreenState extends State<UploadReportScreen> {
  static const _mediaChannel = MethodChannel('com.example.aap/media');

  final _patientCtrl = TextEditingController();
  final _testCtrl = TextEditingController();
  final _findingsCtrl = TextEditingController();
  final _fileNameCtrl = TextEditingController();
  final _orderSearchCtrl = TextEditingController();

  List<LabTestOrderModel> _orders = [];
  String _orderSearchQuery = '';
  List<LabReportModel> _recentReports = [];
  String _selectedOrderId = '';
  String _resultSummary = 'Normal';
  File? _pickedFile;
  bool _loading = true;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialOrder != null) {
      _selectedOrderId = widget.initialOrder!.id;
      _patientCtrl.text = widget.initialOrder!.patientName;
      _testCtrl.text = widget.initialOrder!.testName;
    }
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        LabService.instance.fetchTestOrders(),
        LabService.instance.fetchLabReports(),
      ]);
      final orders = results[0] as List<LabTestOrderModel>;
      final reports = results[1] as List<LabReportModel>;
      final pending = orders
          .where((o) => o.status != 'Published' && !o.hasPublishedReport)
          .toList();

      if (!mounted) return;
      setState(() {
        _orders = pending;
        _recentReports = reports.take(8).toList();
        _loading = false;
        if (_selectedOrderId.isEmpty &&
            _patientCtrl.text.isEmpty &&
            _orders.isNotEmpty) {
          _selectOrder(_orders.first);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _selectOrder(LabTestOrderModel o) {
    setState(() {
      _selectedOrderId = o.id;
      _patientCtrl.text = o.patientName;
      _testCtrl.text = o.testName;
    });
  }

  Future<void> _pickImageFile() async {
    try {
      final path = await _mediaChannel.invokeMethod<String>('pickImage');
      if (path == null || path.isEmpty || !mounted) return;
      final file = File(path);
      final name = file.uri.pathSegments.isNotEmpty
          ? file.uri.pathSegments.last
          : 'lab_report.jpg';
      setState(() {
        _pickedFile = file;
        _fileNameCtrl.text = name;
      });
    } on MissingPluginException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFDC2626),
          content: Text('Full app rebuild required for file picker'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: Text(e.toString()),
        ),
      );
    }
  }

  Future<void> _publishReport() async {
    final patientName = _patientCtrl.text.trim();
    final testName = _testCtrl.text.trim();
    if (patientName.isEmpty || testName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFDC2626),
          content: Text('Patient name and test name are required'),
        ),
      );
      return;
    }

    final techName = SessionManager.instance.currentUser?.fullName ?? 'Lab Tech';
    final today = DateTime.now().toIso8601String().substring(0, 10);

    setState(() => _uploading = true);
    try {
      final created = await LabService.instance.createLabReport(
        patientName: patientName,
        testName: testName,
        technician: techName,
        publishedDate: today,
        resultSummary: _resultSummary,
        status: 'Published',
        findings: _findingsCtrl.text.trim(),
        fileName: _fileNameCtrl.text.trim().isNotEmpty
            ? _fileNameCtrl.text.trim()
            : '${patientName.replaceAll(' ', '_')}_Report.pdf',
      );

      if (_selectedOrderId.isNotEmpty) {
        await LabService.instance.updateTestOrderStatus(
          orderId: _selectedOrderId,
          status: 'Published',
        );
      }

      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF00A878),
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Published ${created.reportCode} for ${created.patientName}',
          ),
        ),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: LabResultsScreen()),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  void dispose() {
    _patientCtrl.dispose();
    _testCtrl.dispose();
    _findingsCtrl.dispose();
    _fileNameCtrl.dispose();
    _orderSearchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F5),
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF00A878)),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_orders.isNotEmpty) ...[
                          Text(
                            'Select Pending Order (${_orders.length})',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0B1315),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _orderSearchCtrl,
                            onChanged: (v) =>
                                setState(() => _orderSearchQuery = v),
                            decoration: InputDecoration(
                              hintText:
                                  'Search pending patient, test, or order...',
                              prefixIcon:
                                  const Icon(Icons.search_rounded, size: 19),
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 38,
                            child: () {
                              final q = _orderSearchQuery.trim().toLowerCase();
                              final filtered = _orders.where((o) {
                                return q.isEmpty ||
                                    o.patientName.toLowerCase().contains(q) ||
                                    o.testName.toLowerCase().contains(q) ||
                                    o.orderCode.toLowerCase().contains(q);
                              }).toList();
                              return ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: filtered.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (_, idx) {
                                  final o = filtered[idx];
                                  final sel = o.id == _selectedOrderId;
                                  return ChoiceChip(
                                    label: Text(
                                      '${o.orderCode} · ${o.patientName} (${o.status})',
                                    ),
                                    selected: sel,
                                    selectedColor: const Color(0xFF00A878),
                                    labelStyle: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: sel
                                          ? Colors.white
                                          : const Color(0xFF1E293B),
                                    ),
                                    onSelected: (_) => _selectOrder(o),
                                  );
                                },
                              );
                            }(),
                          ),
                          const SizedBox(height: 14),
                        ],
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE4EFEC)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextField(
                                controller: _patientCtrl,
                                decoration: InputDecoration(
                                  labelText: 'Patient Name *',
                                  filled: true,
                                  fillColor: const Color(0xFFF0F7F5),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _testCtrl,
                                decoration: InputDecoration(
                                  labelText: 'Test Name *',
                                  filled: true,
                                  fillColor: const Color(0xFFF0F7F5),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children:
                                    ['Normal', 'Abnormal', 'Pending'].map((s) {
                                  final sel = _resultSummary == s;
                                  final activeColor = s == 'Abnormal'
                                      ? const Color(0xFFDC2626)
                                      : const Color(0xFF00A878);
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: s == 'Pending' ? 0 : 8,
                                      ),
                                      child: GestureDetector(
                                        onTap: () =>
                                            setState(() => _resultSummary = s),
                                        child: AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 180),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                            horizontal: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: sel
                                                ? activeColor
                                                : const Color(0xFFF0F7F5),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: sel
                                                  ? activeColor
                                                  : const Color(0xFFE4EFEC),
                                            ),
                                          ),
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              s,
                                              maxLines: 1,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: sel
                                                    ? Colors.white
                                                    : const Color(0xFF1E293B),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: _pickImageFile,
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF2FBF8),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(0xFF00A878),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFD9F7EE),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: const Icon(
                                          Icons.add_photo_alternate_rounded,
                                          color: Color(0xFF00A878),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _pickedFile != null
                                                  ? 'Report Scan Selected'
                                                  : 'Attach Report Image / Scan',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF0B1315),
                                              ),
                                            ),
                                            Text(
                                              _fileNameCtrl.text.isNotEmpty
                                                  ? _fileNameCtrl.text
                                                  : 'Tap to pick from device gallery',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF5C6D70),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _findingsCtrl,
                                maxLines: 3,
                                minLines: 2,
                                decoration: InputDecoration(
                                  labelText: 'Findings & Summary',
                                  filled: true,
                                  fillColor: const Color(0xFFF0F7F5),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: 50,
                                child: ElevatedButton.icon(
                                  onPressed:
                                      _uploading ? null : _publishReport,
                                  icon: const Icon(
                                    Icons.cloud_upload_rounded,
                                    size: 20,
                                  ),
                                  label: Text(
                                    _uploading
                                        ? 'Publishing...'
                                        : 'Upload & Publish Report',
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF009B70),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(25),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_recentReports.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          const Text(
                            'Recently Published Reports',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0B1315),
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final r in _recentReports)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border:
                                    Border.all(color: const Color(0xFFE4EFEC)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE3F7EF),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.description_rounded,
                                      color: Color(0xFF00A878),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${r.testName} · ${r.patientName}',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0B1315),
                                          ),
                                        ),
                                        Text(
                                          '${r.reportCode} · ${r.publishedDate} · ${r.resultSummary}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE3F7EF),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      r.status,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF047857),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF008F6B), Color(0xFF00A878), Color(0xFF00A878)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(26),
          bottomRight: Radius.circular(26),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          14,
          MediaQuery.of(context).padding.top + 10,
          14,
          18,
        ),
        child: Row(
          children: [
            Material(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.of(context).pop(),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ),
            const Expanded(
              child: Text(
                'Upload Report',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }
}
