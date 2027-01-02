import 'package:flutter/material.dart';
import '../../services/lab_service.dart';
import 'lab_results_screen.dart';
import 'lab_test_orders_screen.dart';
import 'result_entry_screen.dart';
import 'specimen_pipeline_screen.dart';
import 'upload_report_screen.dart';

class LabTestOrderDetailsScreen extends StatefulWidget {
  const LabTestOrderDetailsScreen({
    super.key,
    required this.order,
    required this.onGoToResults,
  });

  final LabOrderItem order;
  final VoidCallback onGoToResults;

  @override
  State<LabTestOrderDetailsScreen> createState() =>
      _LabTestOrderDetailsScreenState();
}

class _LabTestOrderDetailsScreenState extends State<LabTestOrderDetailsScreen> {
  static const List<String> _stages = [
    'Requested',
    'Accepted',
    'Sample Collected',
    'Processing',
    'Completed',
    'Published',
  ];

  late String _currentStatus;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _currentStatus = _stages.contains(widget.order.rawStatus)
        ? widget.order.rawStatus
        : 'Requested';
  }

  int get _stageIndex {
    final idx = _stages.indexOf(_currentStatus);
    return idx >= 0 ? idx : 0;
  }

  Future<void> _advanceAndNavigate() async {
    if (_currentStatus == 'Published') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: LabResultsScreen()),
        ),
      );
      return;
    }

    if (_currentStatus == 'Completed') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResultEntryScreen(
            initialPatientName: widget.order.patientName,
            initialTestName: widget.order.tests.isNotEmpty
                ? widget.order.tests.first
                : '',
            initialOrderId: widget.order.id,
          ),
        ),
      );
      await _refreshOrderStatus();
      return;
    }

    final nextIdx = (_stageIndex + 1).clamp(0, _stages.length - 1);
    final nextStatus = _stages[nextIdx];
    setState(() => _updating = true);
    try {
      await LabService.instance.updateTestOrderStatus(
        orderId: widget.order.id,
        status: nextStatus,
      );
      if (!mounted) return;
      setState(() {
        _currentStatus = nextStatus;
        _updating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF00A878),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Text(
            'Status updated to $nextStatus',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      );

      // Auto-navigate to the next screen in the workflow
      if (nextStatus == 'Processing') {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SpecimenPipelineScreen(orderId: widget.order.pid),
          ),
        );
        await _refreshOrderStatus();
      } else if (nextStatus == 'Completed') {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ResultEntryScreen(
              initialPatientName: widget.order.patientName,
              initialTestName: widget.order.tests.isNotEmpty
                  ? widget.order.tests.first
                  : '',
              initialOrderId: widget.order.id,
            ),
          ),
        );
        await _refreshOrderStatus();
      }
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

  Future<void> _refreshOrderStatus() async {
    try {
      final list = await LabService.instance.fetchTestOrders();
      final match = list.where((o) => o.id == widget.order.id).toList();
      if (match.isNotEmpty && mounted) {
        setState(() => _currentStatus = match.first.status);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final buttonText = switch (_currentStatus) {
      'Requested' => 'Accept Order',
      'Accepted' => 'Mark Sample Collected',
      'Sample Collected' => 'Start Processing & Pipeline',
      'Processing' => 'Complete & Enter Results',
      'Completed' => 'Enter & Publish Results',
      _ => 'View Published Report',
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F5),
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildPatientHeroCard(order),
                  const SizedBox(height: 14),
                  _buildDetailsContainer(order),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            SpecimenPipelineScreen(orderId: order.pid),
                      ),
                    ),
                    child: _buildTimelineCard(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _updating ? null : _advanceAndNavigate,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00A878),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shadowColor: const Color(0x4000A878),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      child: Text(
                        _updating ? 'Updating...' : buttonText,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                  if (_currentStatus == 'Completed') ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context)
                              .push(
                                MaterialPageRoute<void>(
                                  builder: (_) => UploadReportScreen(
                                    initialOrder: LabTestOrderModel(
                                      id: order.id,
                                      orderCode: order.pid,
                                      patientName: order.patientName,
                                      testName: order.tests.isNotEmpty
                                          ? order.tests.first
                                          : '',
                                      doctorName: order.doctorName,
                                      orderDate: order.requestedAt,
                                      priority: order.priority.name,
                                      status: _currentStatus,
                                    ),
                                  ),
                                ),
                              )
                              .then((_) => _refreshOrderStatus());
                        },
                        icon: const Icon(
                          Icons.cloud_upload_rounded,
                          color: Color(0xFF00A878),
                        ),
                        label: const Text(
                          'Or Upload Scan / PDF Report',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF00A878),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF00A878)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (_currentStatus == 'Published') ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE3F7EF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE3F7EF)),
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
                              'Report published & locked. No further edits allowed.',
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
                    'Test Order Details',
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

  Widget _buildPatientHeroCard(LabOrderItem order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE4EFEC)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0B2B23),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFE1F3FE),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFBAE6FD), width: 2),
            ),
            child: const Icon(
              Icons.person_rounded,
              size: 40,
              color: Color(0xFF0284C7),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.patientName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0B1315),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'PID: ${order.pid}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF5C6D70),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: OrderPriorityBadge(priority: order.priority),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsContainer(LabOrderItem order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE4EFEC)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x090B2B23),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitleRow(
            icon: Icons.person_rounded,
            title: 'Patient Details',
          ),
          const SizedBox(height: 12),
          _InfoPairRow(label: 'Age / Gender', value: order.ageGender),
          const SizedBox(height: 8),
          _InfoPairRow(label: 'Phone', value: order.phone),
          const SizedBox(height: 8),
          _InfoPairRow(label: 'Doctor', value: order.doctorName),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: Color(0xFFE4EFEC)),
          ),
          const _SectionTitleRow(
            icon: Icons.science_rounded,
            title: 'Test Details',
          ),
          const SizedBox(height: 12),
          _InfoPairRow(label: 'Test Name', value: order.tests.join(', ')),
          const SizedBox(height: 8),
          _InfoPairRow(label: 'Test Count', value: '${order.testCount}'),
          const SizedBox(height: 8),
          _InfoPairRow(label: 'Requested', value: order.requestedAt),
        ],
      ),
    );
  }

  Widget _buildTimelineCard() {
    final activeIdx = _stageIndex;
    final steps = List.generate(_stages.length, (index) {
      final title = _stages[index];
      final _StepState state;
      if (index < activeIdx ||
          (_currentStatus == 'Published' && index == activeIdx)) {
        state = _StepState.done;
      } else if (index == activeIdx) {
        state = _StepState.active;
      } else {
        state = _StepState.pending;
      }
      final String timeText = switch (state) {
        _StepState.done => index == 0 ? widget.order.requestedAt : 'Completed',
        _StepState.active => 'Current Stage',
        _StepState.pending => 'Pending',
      };
      return (title: title, time: timeText, state: state);
    });

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE4EFEC)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x090B2B23),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: List.generate(steps.length, (index) {
          final step = steps[index];
          final isLast = index == steps.length - 1;
          return _TimelineRow(
            title: step.title,
            time: step.time,
            state: step.state,
            isLast: isLast,
          );
        }),
      ),
    );
  }
}

enum _StepState { done, active, pending }

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.title,
    required this.time,
    required this.state,
    required this.isLast,
  });

  final String title;
  final String time;
  final _StepState state;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final Color dotColor = switch (state) {
      _StepState.done => const Color(0xFF00A878),
      _StepState.active => const Color(0xFFF97316),
      _StepState.pending => const Color(0xFFB6C7C4),
    };

    final IconData dotIcon = switch (state) {
      _StepState.done => Icons.check_rounded,
      _StepState.active => Icons.check_rounded,
      _StepState.pending => Icons.add_rounded,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(dotIcon, color: Colors.white, size: 15),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2.2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: state == _StepState.done
                        ? const Color(0xFF00A878)
                        : const Color(0xFFE2ECEA),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 2 : 18, top: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: state == _StepState.pending
                          ? FontWeight.w600
                          : FontWeight.w700,
                      color: state == _StepState.pending
                          ? const Color(0xFF5C6D70)
                          : const Color(0xFF0B1315),
                    ),
                  ),
                  if (time.isNotEmpty)
                    Text(
                      time,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF5C6D70),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitleRow extends StatelessWidget {
  const _SectionTitleRow({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: const Color(0xFFE3F7EF),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 17, color: const Color(0xFF00A878)),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0B1315),
          ),
        ),
      ],
    );
  }
}

class _InfoPairRow extends StatelessWidget {
  const _InfoPairRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF5C6D70),
            ),
          ),
        ),
        const Text(
          ':  ',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF5C6D70),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B1315),
            ),
          ),
        ),
      ],
    );
  }
}
