import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../services/doctor_service.dart';
import '../../services/patient_service.dart';
import 'doctor_details_screen.dart';
import 'our_doctors_screen.dart';

DateTime? _parseAppointmentStart(String date, String time) {
  final parsedDate = DateTime.tryParse(date.trim());
  final match = RegExp(
    r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$',
    caseSensitive: false,
  ).firstMatch(time.trim());
  if (parsedDate == null || match == null) return null;

  var hour = int.tryParse(match.group(1)!) ?? -1;
  final minute = int.tryParse(match.group(2)!) ?? -1;
  final period = match.group(3)?.toUpperCase();
  if (period != null) {
    hour %= 12;
    if (period == 'PM') hour += 12;
  }
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;

  return DateTime(
    parsedDate.year,
    parsedDate.month,
    parsedDate.day,
    hour,
    minute,
  );
}

class MyAppointmentsScreen extends StatefulWidget {
  const MyAppointmentsScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<MyAppointmentsScreen> createState() => _MyAppointmentsScreenState();
}

class _MyAppointmentsScreenState extends State<MyAppointmentsScreen> {
  int _selectedTab = 0; // 0: Upcoming, 1: Completed, 2: Cancelled
  bool _isLoading = true;
  String? _errorMessage;
  List<_PatientAppointment> _appointments = [];

  @override
  void initState() {
    super.initState();
    _loadAppointments();
  }

  String _initialsOf(String name) {
    final parts = name
        .replaceAll(RegExp(r'^Dr\.?\s*', caseSensitive: false), '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'DR';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  _PatientAppointment _mapRecord(AppointmentRecord r, int idx) {
    const palettes = [
      (bg: Color(0xFFE3F7EF), fg: Color(0xFF00A878)),
      (bg: Color(0xFFE0F2FE), fg: Color(0xFF0369A1)),
      (bg: Color(0xFFFEF3C7), fg: Color(0xFFB45309)),
      (bg: Color(0xFFFCE7F3), fg: Color(0xFFBE185D)),
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final parsed = DateTime.tryParse(r.date) ?? DateTime.now();
    final palette = palettes[idx % palettes.length];
    final uiStatus = (r.status == 'Completed' || r.status == 'Cancelled')
        ? r.status
        : 'Upcoming';

    return _PatientAppointment(
      id: r.id,
      code: r.code,
      appointmentDate: r.date,
      month: months[parsed.month - 1],
      dayNum: parsed.day.toString().padLeft(2, '0'),
      weekday: weekdays[parsed.weekday - 1],
      doctorName: r.doctorName,
      specialty: r.department,
      qualifications: 'MBBS, MD',
      rating: '4.8',
      timeSlot: r.time,
      status: uiStatus,
      rawStatus: r.status,
      queueApprovalStatus: r.queueApprovalStatus,
      initials: _initialsOf(r.doctorName),
      avatarUrl: r.doctorAvatarUrl,
      avatarBg: palette.bg,
      avatarFg: palette.fg,
      queuePosition: r.queuePosition,
      queueTotal: r.queueTotal,
      patientsAhead: r.patientsAhead,
      currentlyServing: r.currentlyServing,
      delayMinutes: r.delayMinutes,
      delayReason: r.delayReason,
      estimatedWaitMinutes: r.estimatedWaitMinutes,
    );
  }

  Future<void> _loadAppointments() async {
    if (!mounted) return;
    setState(() {
      _isLoading = _appointments.isEmpty;
      _errorMessage = null;
    });
    try {
      final list = await PatientService.instance.fetchMyAppointments();
      if (!mounted) return;
      setState(() {
        _appointments = List.generate(
          list.length,
          (i) => _mapRecord(list[i], i),
        );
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
        _errorMessage = 'Failed to load appointments.';
        _isLoading = false;
      });
    }
  }

  Future<void> _cancelAppointment(_PatientAppointment item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Cancel Appointment',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Are you sure you want to cancel your appointment with ${item.doctorName} on ${item.month} ${item.dayNum}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('Cancel Visit'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await PatientService.instance.cancelAppointment(item.id);
        if (!mounted) return;
        setState(() => item.status = 'Cancelled');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Appointment with ${item.doctorName} cancelled'),
            backgroundColor: const Color(0xFF475569),
          ),
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  Future<void> _openDoctorDetails(_PatientAppointment item) async {
    PublicDoctorItem? matched;
    try {
      final doctors = await PatientService.instance.fetchDoctors();
      final target = item.doctorName.trim().toLowerCase();
      final found = doctors
          .where((d) => d.name.trim().toLowerCase() == target)
          .toList();
      if (found.isNotEmpty) matched = found.first;
    } catch (_) {}

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DoctorDetailsScreen(
          doctor: DoctorDetailsArgs(
            name: matched?.name ?? item.doctorName,
            specialty: matched?.specialization ?? item.specialty,
            department: matched?.department ?? item.specialty,
            qualifications: matched?.qualifications ?? item.qualifications,
            rating: item.rating,
            initials: item.initials,
            avatarBg: item.avatarBg,
            avatarFg: item.avatarFg,
            avatarUrl: matched?.avatarUrl.isNotEmpty == true
                ? matched!.avatarUrl
                : item.avatarUrl,
            room: matched?.room ?? '101',
            schedule: matched?.schedule ?? 'Mon-Sat, 10-2 PM',
            fee: matched?.fee ?? 500,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final targetStatus = _selectedTab == 0
        ? 'Upcoming'
        : _selectedTab == 1
        ? 'Completed'
        : 'Cancelled';
    final filtered = _appointments
        .where((a) => a.status == targetStatus)
        .toList();

    return ColoredBox(
      color: const Color(0xFFF0F7F5),
      child: Column(
        children: [
          // Top Header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(8, 10, 12, 8),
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
                    'My Appointments',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Find Doctors',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => Scaffold(body: OurDoctorsScreen()),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.person_search_rounded,
                    size: 23,
                    color: Color(0xFF00A878),
                  ),
                ),
              ],
            ),
          ),

          // Filter Tabs
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Row(
              children: [
                Expanded(
                  child: _TabPill(
                    label: 'Upcoming',
                    selected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TabPill(
                    label: 'Completed',
                    selected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TabPill(
                    label: 'Cancelled',
                    selected: _selectedTab == 2,
                    onTap: () => setState(() => _selectedTab = 2),
                  ),
                ),
              ],
            ),
          ),

          // Cards List + Arrival Notice
          Expanded(
            child: RefreshIndicator(
              color: const Color(0xFF00A878),
              onRefresh: _loadAppointments,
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
                            style: const TextStyle(color: Color(0xFFDC2626)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Center(
                          child: ElevatedButton(
                            onPressed: _loadAppointments,
                            child: const Text('Retry'),
                          ),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (filtered.isEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 42),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFFE4EFEC),
                                ),
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.event_busy_rounded,
                                    size: 40,
                                    color: Color(0xFF94A3B8),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'No $targetStatus appointments',
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF5C6D70),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            for (final item in filtered) ...[
                              _AppointmentItemCard(
                                item: item,
                                onViewDetails: () => _openDoctorDetails(item),
                                onCancel: () => _cancelAppointment(item),
                              ),
                              const SizedBox(height: 12),
                            ],
                          const SizedBox(height: 4),

                          // Bottom Arrival Notice Banner
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCF5EE),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFC5EBE0),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF00A878),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.access_time_filled_rounded,
                                    size: 20,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                const Expanded(
                                  child: Text(
                                    'Please arrive 15 minutes early for reception payment & queue approval.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      height: 1.35,
                                      color: Color(0xFF0B1315),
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
          ),
        ],
      ),
    );
  }
}

String _queueEstimateLabel(BuildContext context, _PatientAppointment item) {
  if (item.rawStatus == 'Checked In') {
    return 'Checked In · Consultation in progress';
  }
  final expectedTurn = item.expectedTurnAt;
  final expectedTime = expectedTurn == null
      ? null
      : MaterialLocalizations.of(context)
            .formatTimeOfDay(TimeOfDay.fromDateTime(expectedTurn));
  final estimate = expectedTime == null
      ? 'Estimated wait: about ${item.estimatedWaitMinutes} min'
      : 'Expected turn: $expectedTime · about ${item.estimatedWaitMinutes} min';

  if (item.delayMinutes > 0) {
    return 'Running ${item.delayMinutes} min late · $estimate'
        '${item.delayReason.isNotEmpty ? ' · ${item.delayReason}' : ''}';
  }
  if (item.delayMinutes < 0) {
    return 'Doctor is ${item.delayMinutes.abs()} min early · $estimate'
        '${item.delayReason.isNotEmpty ? ' · ${item.delayReason}' : ''}';
  }
  return estimate;
}

class _TabPill extends StatelessWidget {
  const _TabPill({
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
          borderRadius: BorderRadius.circular(20),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF00A878).withValues(alpha: 0.24),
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
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF1E293B),
          ),
        ),
      ),
    );
  }
}

class _AppointmentItemCard extends StatelessWidget {
  const _AppointmentItemCard({
    required this.item,
    required this.onViewDetails,
    required this.onCancel,
  });

  final _PatientAppointment item;
  final VoidCallback onViewDetails;
  final VoidCallback onCancel;

  Color _statusBg(String s) {
    switch (s) {
      case 'Cancelled':
        return const Color(0xFFFFE4E6);
      case 'Completed':
        return const Color(0xFFE0F2FE);
      default:
        return const Color(0xFFD7F5EA);
    }
  }

  Color _statusFg(String s) {
    switch (s) {
      case 'Cancelled':
        return const Color(0xFFDC2626);
      case 'Completed':
        return const Color(0xFF0369A1);
      default:
        return const Color(0xFF00A878);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4EFEC)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00A878).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date Badge
              Container(
                width: 60,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFD9F7EE), Color(0xFFECFBF6)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      item.month,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF00A878),
                      ),
                    ),
                    Text(
                      item.dayNum,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0B1315),
                        height: 1.15,
                      ),
                    ),
                    Text(
                      item.weekday,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Doctor & Time Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.doctorName,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0B1315),
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: Color(0xFF00A878),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.specialty,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 15,
                          color: Color(0xFF00A878),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            item.timeSlot,
                            style: const TextStyle(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _statusBg(item.status),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            item.rawStatus == 'Checked In'
                                ? 'Checked In'
                                : item.status,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _statusFg(item.status),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (item.status == 'Upcoming' && item.queuePosition > 0) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: item.delayMinutes > 0
                    ? const Color(0xFFFFF7ED)
                    : item.delayMinutes < 0
                    ? const Color(0xFFE3F7EF)
                    : const Color(0xFFF3FAF8),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: item.delayMinutes > 0
                      ? const Color(0xFFFED7AA)
                      : item.delayMinutes < 0
                      ? const Color(0xFFE3F7EF)
                      : const Color(0xFFD5ECE5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00A878),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Queue #${item.queuePosition} of ${item.queueTotal}',
                          style: const TextStyle(
                            fontSize: 11.2,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.patientsAhead == 0
                              ? 'You are next!'
                              : '${item.patientsAhead} patient${item.patientsAhead == 1 ? '' : 's'} ahead',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0B1315),
                          ),
                        ),
                      ),
                      if (item.currentlyServing.isNotEmpty)
                        Text(
                          'Now: ${item.currentlyServing}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF00A878),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        item.delayMinutes > 0
                            ? Icons.schedule_rounded
                            : item.delayMinutes < 0
                            ? Icons.fast_forward_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 15,
                        color: item.delayMinutes > 0
                            ? const Color(0xFFC2410C)
                            : const Color(0xFF00A878),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _queueEstimateLabel(context, item),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: item.delayMinutes > 0
                                ? const Color(0xFFC2410C)
                                : const Color(0xFF00A878),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: OutlinedButton(
                    onPressed: onViewDetails,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFE4EFEC)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      'View Details',
                      style: TextStyle(
                        fontSize: 12.8,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF00A878),
                      ),
                    ),
                  ),
                ),
              ),
              if (item.status == 'Upcoming') ...[
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: OutlinedButton(
                      onPressed: onCancel,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFE4EFEC)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 12.8,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PatientAppointment {
  _PatientAppointment({
    required this.id,
    required this.code,
    required this.appointmentDate,
    required this.month,
    required this.dayNum,
    required this.weekday,
    required this.doctorName,
    required this.specialty,
    required this.qualifications,
    required this.rating,
    required this.timeSlot,
    required this.status,
    this.rawStatus = 'Scheduled',
    this.queueApprovalStatus = 'Approved',
    required this.initials,
    this.avatarUrl = '',
    required this.avatarBg,
    required this.avatarFg,
    this.queuePosition = 0,
    this.queueTotal = 0,
    this.patientsAhead = 0,
    this.currentlyServing = '',
    this.delayMinutes = 0,
    this.delayReason = '',
    this.estimatedWaitMinutes = 0,
  });

  final String id;
  final String code;
  final String appointmentDate;
  final String month;
  final String dayNum;
  final String weekday;
  final String doctorName;
  final String specialty;
  final String qualifications;
  final String rating;
  final String timeSlot;
  String status;
  final String rawStatus;
  final String queueApprovalStatus;
  final String initials;
  final String avatarUrl;
  final Color avatarBg;
  final Color avatarFg;
  final int queuePosition;
  final int queueTotal;
  final int patientsAhead;
  final String currentlyServing;
  final int delayMinutes;
  final String delayReason;
  final int estimatedWaitMinutes;

  DateTime? get expectedTurnAt {
    if (rawStatus == 'Checked In') return null;
    final appointmentStart = _parseAppointmentStart(appointmentDate, timeSlot);
    if (appointmentStart == null) return null;
    return appointmentStart.add(Duration(minutes: estimatedWaitMinutes));
  }
}
