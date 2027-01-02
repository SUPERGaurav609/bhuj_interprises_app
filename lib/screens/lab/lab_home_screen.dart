import 'package:flutter/material.dart';
import '../../core/session/session_manager.dart';
import '../../services/lab_service.dart';
import 'lab_tests_screen.dart';
import 'result_entry_screen.dart';
import 'specimen_pipeline_screen.dart';
import 'upload_report_screen.dart';

class LabHomeScreen extends StatefulWidget {
  const LabHomeScreen({
    super.key,
    required this.onSwitchTab,
    required this.onOpenMenu,
  });

  final ValueChanged<int> onSwitchTab;
  final VoidCallback onOpenMenu;

  @override
  State<LabHomeScreen> createState() => _LabHomeScreenState();
}

class _LabHomeScreenState extends State<LabHomeScreen> {
  List<LabTestOrderModel> _orders = [];
  List<LabReportModel> _reports = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        LabService.instance.fetchTestOrders(),
        LabService.instance.fetchLabReports(),
      ]);
      if (!mounted) return;
      setState(() {
        _orders = results[0] as List<LabTestOrderModel>;
        _reports = results[1] as List<LabReportModel>;
      });
    } catch (_) {
      // Keep current counts on transient network failure
    }
  }

  int get _processingCount => _orders.where((o) {
        final s = o.status.toLowerCase();
        return s == 'accepted' || s == 'sample collected' || s == 'processing';
      }).length;

  int get _completedCount =>
      _orders.where((o) => o.status.toLowerCase() == 'completed').length;

  int get _publishedCount =>
      _reports.where((r) => r.status.toLowerCase() == 'published').length;

  void _showNotificationsSheet(BuildContext context) {
    final pendingOrders = _orders
        .where((o) =>
            o.status == 'Requested' ||
            o.priority == 'Urgent' ||
            o.priority == 'Stat')
        .take(3)
        .toList();
    final recentReports = _reports.take(2).toList();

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lab Notifications',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0B1315),
                ),
              ),
              const SizedBox(height: 14),
              if (pendingOrders.isEmpty && recentReports.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'No pending lab alerts right now.',
                    style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                  ),
                )
              else ...[
                for (final o in pendingOrders) ...[
                  _LabNoticeTile(
                    icon: Icons.science_rounded,
                    title: '${o.testName} (${o.status})',
                    subtitle:
                        '${o.orderCode} · ${o.patientName} · Priority: ${o.priority}',
                  ),
                  const SizedBox(height: 10),
                ],
                for (final r in recentReports) ...[
                  _LabNoticeTile(
                    icon: Icons.fact_check_rounded,
                    title: '${r.testName} (${r.status})',
                    subtitle: '${r.reportCode} · ${r.patientName} · ${r.resultSummary}',
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = SessionManager.instance.currentUser;
    final displayName =
        (user?.fullName.isNotEmpty == true) ? user!.fullName : 'Lab Technician';
    final roleLabel = (user?.designation.isNotEmpty == true)
        ? user!.designation
        : 'Lab Technician';
    final hasAlerts = _orders.any((o) => o.status == 'Requested');

    return ColoredBox(
      color: const Color(0xFFF0F7F5),
      child: RefreshIndicator(
        color: const Color(0xFF00A878),
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Emerald Header + Overlapping Microscope Hero Card
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: 132,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF00A878), Color(0xFF14533D)],
                      ),
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(26),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 10, 12, 0),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              onPressed: widget.onOpenMenu,
                              icon: const Icon(
                                Icons.menu_rounded,
                                size: 26,
                                color: Colors.white,
                              ),
                            ),
                            const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'BHUJ',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                    color: Colors.white,
                                    height: 1.05,
                                  ),
                                ),
                                Text(
                                  'ENTERPRISES',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.8,
                                    color: Color(0xFFE3F7EF),
                                  ),
                                ),
                              ],
                            ),
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                IconButton(
                                  onPressed: () =>
                                      _showNotificationsSheet(context),
                                  icon: const Icon(
                                    Icons.notifications_none_rounded,
                                    size: 25,
                                    color: Colors.white,
                                  ),
                                ),
                                if (hasAlerts)
                                  const Positioned(
                                    top: 10,
                                    right: 11,
                                    child: CircleAvatar(
                                      radius: 4.2,
                                      backgroundColor: Color(0xFFF97316),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Overlapping Microscope Hero Banner Card
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 68, 16, 0),
                    child: Container(
                      height: 150,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00A878)
                                .withValues(alpha: 0.12),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/images/lab_header_bg.jpg',
                            fit: BoxFit.cover,
                            alignment: Alignment.bottomRight,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                stops: const [0.0, 0.56, 0.85],
                                colors: [
                                  const Color(0xFFD8F6EE)
                                      .withValues(alpha: 0.94),
                                  const Color(0xFFE7FAF5)
                                      .withValues(alpha: 0.82),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 18, 130, 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'Hello,',
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1E293B),
                                    height: 1.15,
                                  ),
                                ),
                                Text(
                                  '$displayName 👋',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0B1315),
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  roleLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF2C3E3D),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 2x2 KPI Stat Cards Grid
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            icon: Icons.picture_as_pdf_rounded,
                            iconColor: const Color(0xFF1D72F3),
                            iconBg: const Color(0xFFE7F0FF),
                            count: '${_orders.length}',
                            label: 'Total Orders',
                            onTap: () => widget.onSwitchTab(1),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatCard(
                            icon: Icons.history_rounded,
                            iconColor: const Color(0xFF009B70),
                            iconBg: const Color(0xFFE3F7EF),
                            count: '$_processingCount',
                            label: 'Processing',
                            onTap: () => widget.onSwitchTab(1),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            icon: Icons.check_circle_rounded,
                            iconColor: const Color(0xFFF97316),
                            iconBg: const Color(0xFFFFF0E5),
                            count: '$_completedCount',
                            label: 'Completed',
                            onTap: () => widget.onSwitchTab(2),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatCard(
                            icon: Icons.cloud_upload_rounded,
                            iconColor: const Color(0xFF7C3AED),
                            iconBg: const Color(0xFFF1E9FF),
                            count: '$_publishedCount',
                            label: 'Published',
                            onTap: () => widget.onSwitchTab(2),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Quick Actions Container
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE4EFEC)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00A878).withValues(alpha: 0.05),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Quick Actions',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0B1315),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => widget.onSwitchTab(1),
                            child: const Text(
                              'View All →',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF00A878),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionCard(
                              icon: Icons.assignment_rounded,
                              iconColor: const Color(0xFF00A878),
                              iconBg: const Color(0xFFE3F7EF),
                              cardTint: const Color(0xFFF6FCF9),
                              label: 'Test Orders',
                              onTap: () => widget.onSwitchTab(1),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionCard(
                              icon: Icons.science_rounded,
                              iconColor: const Color(0xFF1D72F3),
                              iconBg: const Color(0xFFE7F0FF),
                              cardTint: const Color(0xFFF8FBFF),
                              label: 'Result Entry',
                              onTap: () => Navigator.of(context)
                                  .push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const ResultEntryScreen(),
                                    ),
                                  )
                                  .then((_) => _loadData()),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionCard(
                              icon: Icons.water_drop_rounded,
                              iconColor: const Color(0xFFEA580C),
                              iconBg: const Color(0xFFFFEDE1),
                              cardTint: const Color(0xFFFFFAF4),
                              label: 'Specimen\nPipeline',
                              onTap: () => Navigator.of(context)
                                  .push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const SpecimenPipelineScreen(),
                                    ),
                                  )
                                  .then((_) => _loadData()),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionCard(
                              icon: Icons.cloud_upload_rounded,
                              iconColor: const Color(0xFF7C3AED),
                              iconBg: const Color(0xFFF0E8FF),
                              cardTint: const Color(0xFFFAF8FF),
                              label: 'Upload Report',
                              onTap: () => Navigator.of(context)
                                  .push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const UploadReportScreen(),
                                    ),
                                  )
                                  .then((_) => _loadData()),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionCard(
                              icon: Icons.biotech_rounded,
                              iconColor: const Color(0xFF0F766E),
                              iconBg: const Color(0xFFCCFBF1),
                              cardTint: const Color(0xFFF4FDFB),
                              label: 'Lab Catalog\n& Book Test',
                              onTap: () => Navigator.of(context)
                                  .push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const LabTestsScreen(),
                                    ),
                                  )
                                  .then((_) => _loadData()),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.count,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String count;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE4EFEC)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00A878).withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0B1315),
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4B635E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.cardTint,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Color cardTint;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardTint,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 104),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE6F0EE)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 21),
              ),
              const SizedBox(height: 7),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0B1315),
                  height: 1.18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabNoticeTile extends StatelessWidget {
  const _LabNoticeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F7F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2F0EC)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFE3F7EF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: const Color(0xFF00A878)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0B1315),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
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
    );
  }
}
