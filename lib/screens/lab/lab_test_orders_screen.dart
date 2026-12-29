import 'package:flutter/material.dart';
import '../../services/lab_service.dart';
import 'lab_test_order_details_screen.dart';

enum OrderPriority { urgent, normal, stat, priority }

class LabOrderItem {
  final String id;
  final String patientName;
  final String pid;
  final int testCount;
  final OrderPriority priority;
  final String dayLabel;
  final String timeLabel;
  final String status;
  final String rawStatus;
  final List<String> tests;
  final String ageGender;
  final String phone;
  final String doctorName;
  final String requestedAt;

  const LabOrderItem({
    required this.id,
    required this.patientName,
    required this.pid,
    required this.testCount,
    required this.priority,
    required this.dayLabel,
    required this.timeLabel,
    required this.status,
    required this.rawStatus,
    required this.tests,
    required this.ageGender,
    required this.phone,
    required this.doctorName,
    required this.requestedAt,
  });
}

class LabTestOrdersScreen extends StatefulWidget {
  const LabTestOrdersScreen({
    super.key,
    required this.onBack,
    required this.onGoToResults,
  });

  final VoidCallback onBack;
  final VoidCallback onGoToResults;

  @override
  State<LabTestOrdersScreen> createState() => _LabTestOrdersScreenState();
}

class _LabTestOrdersScreenState extends State<LabTestOrdersScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedFilterIndex = 0;
  String _searchQuery = '';
  List<LabOrderItem> _orders = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _loading = _orders.isEmpty;
      _error = null;
    });
    try {
      final list = await LabService.instance.fetchTestOrders();
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final mapped = list.map((o) {
        final prio = switch (o.priority.toLowerCase()) {
          'urgent' => OrderPriority.urgent,
          'stat' => OrderPriority.stat,
          _ => OrderPriority.normal,
        };
        final uiStatus = switch (o.status) {
          'Requested' || 'Accepted' => 'Pending',
          'Sample Collected' || 'Processing' => 'In Process',
          _ => o.status,
        };
        return LabOrderItem(
          id: o.id,
          patientName: o.patientName,
          pid: o.orderCode,
          testCount: 1,
          priority: prio,
          dayLabel: o.orderDate == today ? 'Today' : o.orderDate,
          timeLabel: o.status,
          status: uiStatus,
          rawStatus: o.status,
          tests: [o.testName],
          ageGender: 'OPD Patient',
          phone: 'Hospital Record',
          doctorName: o.doctorName,
          requestedAt: o.orderDate,
        );
      }).toList();
      if (!mounted) return;
      setState(() {
        _orders = mapped;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  List<String> get _filterLabels {
    final pendingCount = _orders.where((o) => o.status == 'Pending').length;
    final inProcessCount =
        _orders.where((o) => o.status == 'In Process').length;
    final doneCount = _orders
        .where((o) => o.rawStatus == 'Completed' || o.rawStatus == 'Published')
        .length;
    return [
      'All (${_orders.length})',
      'Pending ($pendingCount)',
      'In Process ($inProcessCount)',
      'Done ($doneCount)',
    ];
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<LabOrderItem> get _filteredOrders {
    return _orders.where((order) {
      final matchesFilter =
          _selectedFilterIndex == 0 ||
          (_selectedFilterIndex == 1 && order.status == 'Pending') ||
          (_selectedFilterIndex == 2 && order.status == 'In Process') ||
          (_selectedFilterIndex == 3 &&
              (order.rawStatus == 'Completed' ||
                  order.rawStatus == 'Published'));

      final q = _searchQuery.trim().toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          order.patientName.toLowerCase().contains(q) ||
          order.pid.toLowerCase().contains(q) ||
          order.tests.any((t) => t.toLowerCase().contains(q));

      return matchesFilter && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final orders = _filteredOrders;

    return ColoredBox(
      color: const Color(0xFFFAF4E6),
      child: Column(
        children: [
          _buildHeader(),
          const SizedBox(height: 14),
          _buildFilterPills(),
          const SizedBox(height: 10),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF0B3B2B)),
                  )
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _loadOrders,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        color: const Color(0xFF0B3B2B),
                        onRefresh: _loadOrders,
                        child: orders.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  const SizedBox(height: 40),
                                  _buildEmptyState(),
                                ],
                              )
                            : ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(16, 4, 16, 20),
                                itemCount: orders.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final order = orders[index];
                                  return _OrderCard(
                                    order: order,
                                    onTap: () => Navigator.of(context)
                                        .push(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                LabTestOrderDetailsScreen(
                                              order: order,
                                              onGoToResults:
                                                  widget.onGoToResults,
                                            ),
                                          ),
                                        )
                                        .then((_) => _loadOrders()),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF007A5B), Color(0xFF0B3B2B), Color(0xFF08B88C)],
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
              size: 90,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
            child: Column(
              children: [
                Row(
                  children: [
                    Material(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: widget.onBack,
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
                        'Test Orders',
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
                const SizedBox(height: 14),
                Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF0F2922),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search by Patient Name...',
                      hintStyle: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF7B938D),
                        fontWeight: FontWeight.w500,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF5D7670),
                        size: 22,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: Color(0xFF7B938D),
                              ),
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPills() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: List.generate(_filterLabels.length, (index) {
          final isSelected = _selectedFilterIndex == index;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: index == _filterLabels.length - 1 ? 0 : 8,
              ),
              child: GestureDetector(
                onTap: () => setState(() => _selectedFilterIndex = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF009B72) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF009B72)
                          : const Color(0xFFE1EEEC),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isSelected
                            ? const Color(0x28009B72)
                            : const Color(0x0A0B2B23),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _filterLabels[index],
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF1A342E),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: const BoxDecoration(
                color: Color(0xFFECEFE4),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.assignment_late_outlined,
                color: Color(0xFF0B3B2B),
                size: 28,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'No test orders found',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F2922),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Try a different patient name or filter tab.',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF5D7670)),
            ),
          ],
        ),
      ),
    );
  }

  void _showOrderDetailsSheet(BuildContext context, LabOrderItem order) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD3E2DF),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDCEFFF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: Color(0xFF1D72F3),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.patientName,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F2922),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'PID: ${order.pid}  •  ${order.dayLabel}, ${order.timeLabel}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF5D7670),
                          ),
                        ),
                      ],
                    ),
                  ),
                  OrderPriorityBadge(priority: order.priority),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Ordered Tests',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F2922),
                ),
              ),
              const SizedBox(height: 8),
              ...order.tests.map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.science_outlined,
                        size: 17,
                        color: Color(0xFF009B72),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF26403A),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF0B3B2B),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            content: Text(
                              'Sample collected for ${order.patientName} (${order.pid})',
                            ),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF009B72),
                        side: const BorderSide(color: Color(0xFF009B72)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Collect Sample',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        widget.onGoToResults();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF009B72),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Enter Results',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final LabOrderItem order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final testLabel = order.testCount == 1
        ? '1 Test'
        : '${order.testCount} Tests';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFEDE4D3)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0B0B2B23),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFFDCEFFF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Color(0xFF1D72F3),
                  size: 23,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.patientName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F291E),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        OrderPriorityBadge(priority: order.priority),
                        const SizedBox(width: 8),
                        Text(
                          order.dayLabel,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF5D7670),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'PID: ${order.pid}  •  $testLabel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF47635D),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: order.rawStatus == 'Published'
                                ? const Color(0xFFDCFCE7)
                                : order.rawStatus == 'Completed'
                                    ? const Color(0xFFD9F7EE)
                                    : order.rawStatus == 'Processing' ||
                                            order.rawStatus == 'Sample Collected'
                                        ? const Color(0xFFFFF0E5)
                                        : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            order.rawStatus,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: order.rawStatus == 'Published'
                                  ? const Color(0xFF15803D)
                                  : order.rawStatus == 'Completed'
                                      ? const Color(0xFF0B3B2B)
                                      : order.rawStatus == 'Processing' ||
                                              order.rawStatus ==
                                                  'Sample Collected'
                                          ? const Color(0xFFC2410C)
                                          : const Color(0xFF475569),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF009B72),
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OrderPriorityBadge extends StatelessWidget {
  const OrderPriorityBadge({super.key, required this.priority});

  final OrderPriority priority;

  @override
  Widget build(BuildContext context) {
    final (String label, Color bg, Color text) = switch (priority) {
      OrderPriority.urgent => (
        'Urgent',
        const Color(0xFFFDE8E8),
        const Color(0xFFDC2626),
      ),
      OrderPriority.normal => (
        'Normal',
        const Color(0xFFE2F7EC),
        const Color(0xFF0B3B2B),
      ),
      OrderPriority.stat => (
        'Stat',
        const Color(0xFFE3EEFF),
        const Color(0xFF2563EB),
      ),
      OrderPriority.priority => (
        'Priority',
        const Color(0xFFFFEDD5),
        const Color(0xFFEA580C),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: text,
        ),
      ),
    );
  }
}
