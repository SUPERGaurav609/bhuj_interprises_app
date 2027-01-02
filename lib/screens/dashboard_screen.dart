import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/session/session_manager.dart';
import '../services/doctor_service.dart';
import 'lab_test_orders_screen.dart';
import 'patient_details_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.onSwitchTab,
    this.onOpenMenu,
  });

  final ValueChanged<int>? onSwitchTab;
  final VoidCallback? onOpenMenu;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _selectedWeek = 'This Week';
  bool _isLoading = true;
  String? _errorMessage;
  DoctorDashboardData? _data;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    if (!mounted) return;
    setState(() {
      _isLoading = _data == null;
      _errorMessage = null;
    });

    try {
      final result = await DoctorService.instance.fetchDashboard();
      if (!mounted) return;
      setState(() {
        _data = result;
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
        _errorMessage = 'Failed to load dashboard data.';
        _isLoading = false;
      });
    }
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

  String get _doctorName {
    final fromApi = _data?.doctorName.trim() ?? '';
    if (fromApi.isNotEmpty) return fromApi;
    final fromSession = SessionManager.instance.currentUser?.fullName.trim() ?? '';
    return fromSession.isNotEmpty ? fromSession : 'Doctor';
  }

  String get _doctorSubtitle {
    final spec = _data?.specialization.trim() ?? '';
    final dept = _data?.department.trim() ?? '';
    if (spec.isNotEmpty && dept.isNotEmpty) return '$spec · $dept';
    if (dept.isNotEmpty) return dept;
    return "Here's your today's overview";
  }

  String get _avatarUrl {
    final raw =
        (_data?.avatarUrl.isNotEmpty ?? false)
            ? _data!.avatarUrl
            : (SessionManager.instance.currentUser?.avatarUrl ?? '');
    return ApiConfig.resolveMediaUrl(raw);
  }

  String _formatCount(int value) => value.toString().padLeft(2, '0');

  String _initialsOf(String name) {
    final parts = name
        .replaceAll(RegExp(r'^Dr\.?\s*', caseSensitive: false), '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'PT';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  void _showNotificationsSheet() {
    final notifications = _data?.notifications ?? const [];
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
                'Notifications',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0B1315),
                ),
              ),
              const SizedBox(height: 14),
              if (notifications.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: Text(
                      'No new notifications right now.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF5C6D70),
                      ),
                    ),
                  ),
                )
              else
                ...notifications.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _NotificationTile(
                      icon: item.type == 'lab_report'
                          ? Icons.science_rounded
                          : Icons.event_available_rounded,
                      title: item.title,
                      subtitle: item.subtitle,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _openLabOrders() {
    final nextPatient = _data?.nextPatient;
    if (nextPatient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF00A878),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: const Text(
            'No active appointment found. Open Appointments to select a patient.',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LabTestOrdersScreen(
          patient: PatientDetailsArgs(
            patientName: nextPatient.patientName,
            patientId: nextPatient.patientCode,
            age: 30,
            gender: 'Patient',
            phone: nextPatient.phone.isNotEmpty
                ? nextPatient.phone
                : '+91 98765 00000',
            department: nextPatient.department,
            appointmentTime: nextPatient.appointmentTime,
            reason: nextPatient.type,
            initials: _initialsOf(nextPatient.patientName),
            avatarBg: const Color(0xFFE3F7EF),
            avatarFg: const Color(0xFF00A878),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kpis = _data?.kpis;
    final chartPoints = _selectedWeek == 'This Week'
        ? (_data?.thisWeek ?? const [])
        : (_data?.lastWeek ?? const []);
    final maxDataVal = chartPoints.fold<int>(
      0,
      (prev, item) => math.max(prev, item.count),
    );
    final axisTop = math.max(15, ((maxDataVal + 4) ~/ 5) * 5);
    final hasNotifications = (_data?.notifications.isNotEmpty ?? false);

    return ColoredBox(
      color: const Color(0xFFF0F7F5),
      child: Column(
        children: [
          // Top App Bar with Horizontal Logo
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Color(0xFFE4EFEC), width: 1),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: widget.onOpenMenu,
                  icon: const Icon(
                    Icons.menu_rounded,
                    size: 25,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Image.asset(
                  'assets/images/bhuj_logo_horizontal.png',
                  height: 34,
                  fit: BoxFit.contain,
                ),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      onPressed: _showNotificationsSheet,
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        size: 25,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    if (hasNotifications)
                      const Positioned(
                        top: 10,
                        right: 11,
                        child: CircleAvatar(
                          radius: 4.2,
                          backgroundColor: Color(0xFFEF4444),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Scrollable Dashboard Body with Pull-to-Refresh
          Expanded(
            child: RefreshIndicator(
              color: const Color(0xFF00A878),
              onRefresh: _loadDashboard,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_errorMessage != null) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 18,
                              color: Color(0xFFDC2626),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _loadDashboard,
                              child: const Text(
                                'Retry',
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

                    // Greeting + Doctor Portrait
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _greeting,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$_doctorName 👋',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 19.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                  color: Color(0xFF0B1315),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _doctorSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.8,
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFF5C6D70),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 72,
                          height: 76,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE3F5F0),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0xFFE3F7EF),
                              width: 1.2,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _avatarUrl.isNotEmpty
                              ? Image.network(
                                  _avatarUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      _fallbackPortrait(),
                                )
                              : _fallbackPortrait(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF00A878),
                          ),
                        ),
                      )
                    else ...[
                      // 2x2 KPI Grid
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _KpiCard(
                                icon: Icons.calendar_today_rounded,
                                iconColor: const Color(0xFF00A878),
                                iconBg: const Color(0xFFE3F7EF),
                                label: "Today's\nAppointments",
                                value: _formatCount(
                                  kpis?.todayAppointments ?? 0,
                                ),
                                onTap: () => widget.onSwitchTab?.call(1),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _KpiCard(
                                icon: Icons.access_time_rounded,
                                iconColor: const Color(0xFFF59E0B),
                                iconBg: const Color(0xFFFEF3C7),
                                label: 'Pending\nAppointments',
                                value: _formatCount(
                                  kpis?.pendingAppointments ?? 0,
                                ),
                                onTap: () => widget.onSwitchTab?.call(1),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _KpiCard(
                                icon: Icons.people_alt_rounded,
                                iconColor: const Color(0xFF0F766E),
                                iconBg: const Color(0xFFE3F7EF),
                                label: 'In Progress\nConsultation',
                                value: _formatCount(
                                  kpis?.inProgressConsultations ?? 0,
                                ),
                                onTap: () => widget.onSwitchTab?.call(1),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _KpiCard(
                                icon: Icons.check_circle_rounded,
                                iconColor: Colors.white,
                                iconBg: const Color(0xFF00A878),
                                label: 'Completed\nToday',
                                value: _formatCount(kpis?.completedToday ?? 0),
                                onTap: () => widget.onSwitchTab?.call(1),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Weekly Appointment Trend Header
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Weekly Appointment Trend',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0B1315),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFDFECE8),
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedWeek,
                                isDense: true,
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: Color(0xFF00A878),
                                ),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF00A878),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'This Week',
                                    child: Text('This Week'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Last Week',
                                    child: Text('Last Week'),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _selectedWeek = val);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Bar Chart Card
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE4EFEC)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00A878)
                                  .withValues(alpha: 0.04),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: SizedBox(
                          height: 150,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 24),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    _AxisText('$axisTop'),
                                    _AxisText('${(axisTop * 2) ~/ 3}'),
                                    _AxisText('${axisTop ~/ 3}'),
                                    const _AxisText('0'),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: chartPoints.isEmpty
                                    ? const Center(
                                        child: Text(
                                          'No appointment trend data yet',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: Color(0xFF5C6D70),
                                          ),
                                        ),
                                      )
                                    : Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceAround,
                                        children: chartPoints.map((item) {
                                          const maxBarHeight = 112.0;
                                          final barHeight = item.count == 0
                                              ? 4.0
                                              : ((item.count / axisTop) *
                                                      maxBarHeight)
                                                  .clamp(8.0, maxBarHeight);
                                          return Tooltip(
                                            message:
                                                '${item.day}: ${item.count}',
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.end,
                                              children: [
                                                AnimatedContainer(
                                                  duration: const Duration(
                                                    milliseconds: 350,
                                                  ),
                                                  curve: Curves.easeOutCubic,
                                                  width: 20,
                                                  height: barHeight,
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        const BorderRadius
                                                            .vertical(
                                                      top: Radius.circular(6),
                                                    ),
                                                    gradient: LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: item.count == 0
                                                          ? const [
                                                              Color(0xFFDCEEE9),
                                                              Color(0xFFCDE5DE),
                                                            ]
                                                          : const [
                                                              Color(0xFF00C48C),
                                                              Color(0xFF009B70),
                                                            ],
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  item.day,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFF334155),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }).toList(),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Quick Actions
                      const Text(
                        'Quick Actions',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0B1315),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _QuickActionTile(
                            icon: Icons.event_note_rounded,
                            label: 'Appointments',
                            onTap: () => widget.onSwitchTab?.call(1),
                          ),
                          _QuickActionTile(
                            icon: Icons.groups_rounded,
                            label: 'Patients',
                            onTap: () => widget.onSwitchTab?.call(1),
                          ),
                          _QuickActionTile(
                            icon: Icons.description_rounded,
                            label: 'Prescriptions',
                            onTap: () => widget.onSwitchTab?.call(2),
                          ),
                          _QuickActionTile(
                            icon: Icons.science_rounded,
                            label: 'Lab Tests',
                            onTap: _openLabOrders,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackPortrait() {
    return Transform.scale(
      scale: 1.22,
      alignment: const Alignment(0.35, -0.85),
      child: Image.asset(
        'assets/images/doctor_login_bg.jpg',
        fit: BoxFit.cover,
        alignment: const Alignment(0.35, -0.85),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE4EFEC)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00A878).withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 17),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 11.2,
                        height: 1.22,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0B1315),
                        height: 1.0,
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

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE4EFEC)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00A878).withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 25,
              color: const Color(0xFF00A878),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}

class _AxisText extends StatelessWidget {
  const _AxisText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: Color(0xFF475569),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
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
        border: Border.all(color: const Color(0xFFE4EFEC)),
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
