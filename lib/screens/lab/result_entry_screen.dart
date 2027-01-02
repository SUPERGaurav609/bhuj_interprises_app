import 'package:flutter/material.dart';
import '../../core/session/session_manager.dart';
import '../../services/lab_service.dart';

class _EditableParameter {
  _EditableParameter({
    required String name,
    required String value,
    required String normalRange,
  })  : nameCtrl = TextEditingController(text: name),
        valueCtrl = TextEditingController(text: value),
        rangeCtrl = TextEditingController(text: normalRange);

  final TextEditingController nameCtrl;
  final TextEditingController valueCtrl;
  final TextEditingController rangeCtrl;

  void dispose() {
    nameCtrl.dispose();
    valueCtrl.dispose();
    rangeCtrl.dispose();
  }
}

class ResultEntryScreen extends StatefulWidget {
  const ResultEntryScreen({
    super.key,
    this.initialPatientName = '',
    this.initialTestName = '',
    this.initialOrderId = '',
    this.existingReport,
    this.onBack,
  });

  final String initialPatientName;
  final String initialTestName;
  final String initialOrderId;
  final LabReportModel? existingReport;
  final VoidCallback? onBack;

  @override
  State<ResultEntryScreen> createState() => _ResultEntryScreenState();
}

class _ResultEntryScreenState extends State<ResultEntryScreen> {
  final _patientCtrl = TextEditingController();
  final _testCtrl = TextEditingController();
  final _commentsController = TextEditingController();
  final _orderSearchCtrl = TextEditingController();

  List<LabTestOrderModel> _orders = [];
  String _orderSearchQuery = '';
  String _selectedOrderId = '';
  String _selectedOrderCode = '';
  String _resultSummary = 'Normal';
  String _publishStatus = 'Published';
  bool _loadingOrders = true;
  bool _saving = false;

  final List<_EditableParameter> _parameters = [
    _EditableParameter(
      name: 'Hemoglobin',
      value: '',
      normalRange: '13.0 - 17.0 g/dL',
    ),
    _EditableParameter(
      name: 'WBC Count',
      value: '',
      normalRange: '4,000 - 11,000 /µL',
    ),
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingReport;
    if (existing != null) {
      _patientCtrl.text = existing.patientName;
      _testCtrl.text = existing.testName;
      _commentsController.text = existing.findings;
      _resultSummary = existing.resultSummary;
      _publishStatus = existing.status;
      if (existing.parameters.isNotEmpty) {
        for (final p in _parameters) {
          p.dispose();
        }
        _parameters
          ..clear()
          ..addAll(
            existing.parameters.map(
              (p) => _EditableParameter(
                name: p.parameter,
                value: p.result,
                normalRange: p.normalRange,
              ),
            ),
          );
      }
      _loadingOrders = false;
    } else {
      _patientCtrl.text = widget.initialPatientName;
      _testCtrl.text = widget.initialTestName;
      _selectedOrderId = widget.initialOrderId;
      _loadOrders();
    }
  }

  Future<void> _loadOrders() async {
    try {
      final list = await LabService.instance.fetchTestOrders();
      final pending = list
          .where((o) => o.status != 'Published' && !o.hasPublishedReport)
          .toList();
      if (!mounted) return;
      setState(() {
        _orders = pending;
        _loadingOrders = false;
        if (_selectedOrderId.isEmpty &&
            _patientCtrl.text.trim().isEmpty &&
            _orders.isNotEmpty) {
          _selectOrder(_orders.first);
        } else if (_selectedOrderId.isNotEmpty) {
          final match = _orders.where((o) => o.id == _selectedOrderId).toList();
          if (match.isNotEmpty) {
            _selectedOrderCode = match.first.orderCode;
          }
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingOrders = false);
    }
  }

  void _selectOrder(LabTestOrderModel order) {
    setState(() {
      _selectedOrderId = order.id;
      _selectedOrderCode = order.orderCode;
      _patientCtrl.text = order.patientName;
      _testCtrl.text = order.testName;
    });
  }

  @override
  void dispose() {
    _patientCtrl.dispose();
    _testCtrl.dispose();
    _commentsController.dispose();
    _orderSearchCtrl.dispose();
    for (final p in _parameters) {
      p.dispose();
    }
    super.dispose();
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _addParameter() {
    setState(() {
      _parameters.add(
        _EditableParameter(name: '', value: '', normalRange: ''),
      );
    });
  }

  void _removeParameter(int index) {
    if (_parameters.length <= 1) return;
    setState(() {
      _parameters[index].dispose();
      _parameters.removeAt(index);
    });
  }

  Future<void> _saveResults() async {
    FocusScope.of(context).unfocus();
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

    final params = _parameters
        .map(
          (p) => LabParameterEntry(
            parameter: p.nameCtrl.text.trim(),
            result: p.valueCtrl.text.trim(),
            normalRange: p.rangeCtrl.text.trim().isNotEmpty
                ? p.rangeCtrl.text.trim()
                : 'Standard',
          ),
        )
        .where((p) => p.parameter.isNotEmpty && p.result.isNotEmpty)
        .toList();

    final techName = SessionManager.instance.currentUser?.fullName ?? 'Lab Tech';
    final today = DateTime.now().toIso8601String().substring(0, 10);

    setState(() => _saving = true);
    try {
      final existing = widget.existingReport;
      final LabReportModel report;
      if (existing != null) {
        report = await LabService.instance.updateLabReport(
          reportId: existing.id,
          resultSummary: _resultSummary,
          status: _publishStatus,
          findings: _commentsController.text.trim(),
          parameters: params,
        );
      } else {
        report = await LabService.instance.createLabReport(
          patientName: patientName,
          testName: testName,
          technician: techName,
          publishedDate: today,
          resultSummary: _resultSummary,
          status: _publishStatus,
          findings: _commentsController.text.trim(),
          parameters: params,
        );
      }

      if (_selectedOrderId.isNotEmpty) {
        await LabService.instance.updateTestOrderStatus(
          orderId: _selectedOrderId,
          status: _publishStatus == 'Published' ? 'Published' : 'Completed',
        );
      }

      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF00A878),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            'Report ${report.reportCode} (${report.status}) saved for ${report.patientName}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      );
      if (widget.onBack == null && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      } else {
        _loadOrders();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!_loadingOrders && _orders.isNotEmpty) ...[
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
                    onChanged: (v) => setState(() => _orderSearchQuery = v),
                    decoration: InputDecoration(
                      hintText: 'Search pending patient, test, or order...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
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
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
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
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0B0B2B23),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_selectedOrderCode.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCF6EE),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Order: $_selectedOrderCode',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF00A878),
                              ),
                            ),
                          ),
                        ),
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
                        children: ['Normal', 'Abnormal', 'Pending'].map((s) {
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
                                onTap: () => setState(() => _resultSummary = s),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: sel
                                        ? activeColor
                                        : const Color(0xFFF0F7F5),
                                    borderRadius: BorderRadius.circular(12),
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
                      const SizedBox(height: 8),
                      Row(
                        children: ['Published', 'Draft'].map((st) {
                          final sel = _publishStatus == st;
                          return Expanded(
                            child: Padding(
                              padding:
                                  EdgeInsets.only(right: st == 'Draft' ? 0 : 8),
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _publishStatus = st),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: sel
                                        ? const Color(0xFF0F766E)
                                        : const Color(0xFFF0F7F5),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: sel
                                          ? const Color(0xFF0F766E)
                                          : const Color(0xFFE4EFEC),
                                    ),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      st,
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
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _buildResultsTable(),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE4EFEC)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Findings & Remarks',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0B1315),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _commentsController,
                        maxLines: 3,
                        minLines: 2,
                        decoration: InputDecoration(
                          hintText: 'Enter clinical findings or remarks...',
                          filled: true,
                          fillColor: const Color(0xFFF0F7F5),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _saving ? null : _saveResults,
                    icon: const Icon(Icons.save_rounded, size: 20),
                    label: Text(
                      _saving
                          ? 'Saving...'
                          : (_publishStatus == 'Published'
                              ? 'Save & Publish Report'
                              : 'Save Draft Report'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF009B70),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (widget.onBack != null) {
      return ColoredBox(color: const Color(0xFFF0F7F5), child: content);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F5),
      body: content,
    );
  }

  Widget _buildHeader() {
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
                onTap: _handleBack,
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
                'Result Entry',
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

  Widget _buildResultsTable() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Test Parameters',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0B1315),
              ),
            ),
            TextButton.icon(
              onPressed: _addParameter,
              icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
              label: const Text('Add Row'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF00A878),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...List.generate(_parameters.length, (index) {
          final param = _parameters[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE0ECE9)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: param.nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Parameter (e.g. Hemoglobin)',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    if (_parameters.length > 1)
                      IconButton(
                        onPressed: () => _removeParameter(index),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: param.valueCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Observed Value',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: param.rangeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Normal Range',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
