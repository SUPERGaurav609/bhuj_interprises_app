import 'package:flutter/material.dart';
import '../../services/lab_service.dart';
import 'result_entry_screen.dart';
import 'upload_report_screen.dart';

class SpecimenPipelineScreen extends StatefulWidget {
  const SpecimenPipelineScreen({
    super.key,
    this.orderId = '',
  });

  final String orderId;

  @override
  State<SpecimenPipelineScreen> createState() => _SpecimenPipelineScreenState();
}

class _SpecimenPipelineScreenState extends State<SpecimenPipelineScreen> {
  static const List<String> _stages = [
    'Requested',
    'Accepted',
    'Sample Collected',
    'Processing',
    'Completed',
    'Published',
  ];

  List<LabTestOrderModel> _orders = [];
  int _selectedOrderIndex = 0;
  bool _loading = true;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => _loading = _orders.isEmpty);
    try {
      final list = await LabService.instance.fetchTestOrders();
      int idx = 0;
      if (widget.orderId.isNotEmpty && list.isNotEmpty) {
        final target = widget.orderId.trim().toLowerCase();
        final found = list.indexWhere(
          (o) =>
              o.orderCode.toLowerCase() == target ||
              o.id.toLowerCase() == target,
        );
        if (found != -1) idx = found;
      }
      if (!mounted) return;
      setState(() {
        _orders = list;
        _selectedOrderIndex = idx;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  LabTestOrderModel? get _currentOrder =>
      _orders.isNotEmpty && _selectedOrderIndex < _orders.length
          ? _orders[_selectedOrderIndex]
          : null;

  int get _activeStep {
    final status = _currentOrder?.status ?? 'Requested';
    final idx = _stages.indexOf(status);
    return idx >= 0 ? idx : 0;
  }

  Future<void> _advanceStage() async {
    final current = _currentOrder;
    if (current == null || _activeStep >= _stages.length - 1) return;
    final nextStage = _stages[_activeStep + 1];
    setState(() => _updating = true);
    try {
      final updated = await LabService.instance.updateTestOrderStatus(
        orderId: current.id,
        status: nextStage,
      );
      if (!mounted) return;
      setState(() {
        _orders[_selectedOrderIndex] = updated;
        _updating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF00A878),
          content: Text('Order ${updated.orderCode} moved to $nextStage'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _updating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  void _showQrDialog() {
    final code = _currentOrder?.orderCode ?? widget.orderId;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Specimen QR · $code',
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0B1315),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F7F5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFDDECE8)),
              ),
              child: const Icon(
                Icons.qr_code_2_rounded,
                size: 132,
                color: Color(0xFF0B1315),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Scan to verify specimen tracking & lab batch',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: Color(0xFF5C6D70)),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF009B70),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Close',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = _currentOrder;
    final activeIdx = _activeStep;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F5),
      body: Column(
        children: [
          _buildHeader(context),
          if (_orders.length > 1)
            SizedBox(
              height: 48,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                scrollDirection: Axis.horizontal,
                itemCount: _orders.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final o = _orders[idx];
                  final sel = idx == _selectedOrderIndex;
                  return ChoiceChip(
                    label: Text('${o.orderCode} · ${o.patientName}'),
                    selected: sel,
                    selectedColor: const Color(0xFF00A878),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: sel ? Colors.white : const Color(0xFF1E293B),
                    ),
                    onSelected: (_) =>
                        setState(() => _selectedOrderIndex = idx),
                  );
                },
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF00A878)),
                  )
                : current == null
                    ? const Center(
                        child: Text(
                          'No active specimen orders found.',
                          style: TextStyle(color: Color(0xFF64748B)),
                        ),
                      )
                    : RefreshIndicator(
                        color: const Color(0xFF00A878),
                        onRefresh: _loadOrders,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border:
                                  Border.all(color: const Color(0xFFE4EFEC)),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0D0B2B23),
                                  blurRadius: 16,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                ...List.generate(_stages.length, (index) {
                                  final stageTitle = _stages[index];
                                  final isLast = index == _stages.length - 1;
                                  final _PipelineState state;
                                  if (index < activeIdx) {
                                    state = _PipelineState.done;
                                  } else if (index == activeIdx) {
                                    state = _PipelineState.active;
                                  } else {
                                    state = _PipelineState.pending;
                                  }

                                  final String subtitleText = switch (state) {
                                    _PipelineState.done => 'Completed',
                                    _PipelineState.active =>
                                      'Current Stage (${current.orderDate})',
                                    _PipelineState.pending => '',
                                  };

                                  return _PipelineStepRow(
                                    title: stageTitle,
                                    subtitle: subtitleText,
                                    state: state,
                                    isLast: isLast,
                                  );
                                }),
                                const SizedBox(height: 16),
                                _buildOrderIdCard(),
                                if (activeIdx < 4) ...[
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: ElevatedButton(
                                      onPressed:
                                          _updating ? null : _advanceStage,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF00A878),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      child: Text(
                                        _updating
                                            ? 'Updating...'
                                            : 'Move to ${_stages[activeIdx + 1]}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ] else if (activeIdx == 4) ...[
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: ElevatedButton.icon(
                                      onPressed: () => Navigator.of(context)
                                          .push(
                                            MaterialPageRoute<void>(
                                              builder: (_) => ResultEntryScreen(
                                                initialPatientName:
                                                    current.patientName,
                                                initialTestName:
                                                    current.testName,
                                                initialOrderId: current.id,
                                              ),
                                            ),
                                          )
                                          .then((_) => _loadOrders()),
                                      icon: const Icon(
                                        Icons.science_rounded,
                                        size: 19,
                                      ),
                                      label: const Text(
                                        'Enter Test Results',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF00A878),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 46,
                                    child: OutlinedButton.icon(
                                      onPressed: () => Navigator.of(context)
                                          .push(
                                            MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  UploadReportScreen(
                                                initialOrder: current,
                                              ),
                                            ),
                                          )
                                          .then((_) => _loadOrders()),
                                      icon: const Icon(
                                        Icons.cloud_upload_rounded,
                                        size: 19,
                                        color: Color(0xFF00A878),
                                      ),
                                      label: const Text(
                                        'Upload Report Scan / PDF',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF00A878),
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(
                                          color: Color(0xFF00A878),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                    ),
                                  ),
                                ] else ...[
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE3F7EF),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: const Color(0xFFE3F7EF),
                                      ),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.lock_rounded,
                                          size: 18,
                                          color: Color(0xFF00A878),
                                        ),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Report published & locked.',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF00A878),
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
        boxShadow: [
          BoxShadow(
            color: Color(0x1F008F6B),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -16,
            top: 4,
            child: Icon(
              Icons.hexagon_outlined,
              size: 86,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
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
                    'Specimen Pipeline',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderIdCard() {
    return Material(
      color: const Color(0xFFF3F8FC),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _showQrDialog,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE1EDF5)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF1D72F3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.description_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Order ID',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF5C6D70),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _currentOrder != null
                          ? '${_currentOrder!.orderCode} · ${_currentOrder!.testName}'
                          : widget.orderId,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0B1315),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2ECEF)),
                ),
                child: const Icon(
                  Icons.qr_code_2_rounded,
                  size: 38,
                  color: Color(0xFF0B1315),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _PipelineState { done, active, pending }

class _PipelineStepRow extends StatelessWidget {
  const _PipelineStepRow({
    required this.title,
    required this.subtitle,
    required this.state,
    required this.isLast,
  });

  final String title;
  final String subtitle;
  final _PipelineState state;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final Color circleColor = switch (state) {
      _PipelineState.done => const Color(0xFF009B70),
      _PipelineState.active => const Color(0xFF1D72F3),
      _PipelineState.pending => const Color(0xFFC5D2D9),
    };

    final IconData circleIcon = switch (state) {
      _PipelineState.done => Icons.check_rounded,
      _PipelineState.active => Icons.sync_rounded,
      _PipelineState.pending => Icons.add_rounded,
    };

    final Color lineColor = switch (state) {
      _PipelineState.done => const Color(0xFF00A878),
      _PipelineState.active => const Color(0xFF9EC3FA),
      _PipelineState.pending => const Color(0xFFE2ECEE),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: circleColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(circleIcon, color: Colors.white, size: 17),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2.2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: lineColor,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 4 : 22, top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: state == _PipelineState.pending
                          ? FontWeight.w600
                          : FontWeight.w800,
                      color: state == _PipelineState.pending
                          ? const Color(0xFF5C6D70)
                          : const Color(0xFF0B1315),
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: state == _PipelineState.active
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: state == _PipelineState.active
                            ? const Color(0xFF1D72F3)
                            : const Color(0xFF5C6D70),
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
}
