import 'package:flutter/material.dart';
import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../services/doctor_service.dart';
import 'patient_details_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({
    super.key,
    required this.onBackToDashboard,
  });

  final VoidCallback onBackToDashboard;

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  int _selectedTab = 0; // 0: Today, 1: Upcoming, 2: History
  bool _isLoading = true;
  String? _errorMessage;
  List<AppointmentRecord> _allAppointments = const [];

  @override
  void initState() {
    super.initState();
    _loadAppointments();
  }

  Future<void> _loadAppointments() async {
    if (!mounted) return;
    setState(() {
      _isLoading = _allAppointments.isEmpty;
      _errorMessage = null;
    });

    try {
      final list = await DoctorService.instance.fetchAppointments();
      if (!mounted) return;
      setState(() {
        _allAppointments = list;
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

  String _todayIso() => DateTime.now().toIso8601String().substring(0, 10);

  String _initialsOf(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'PT';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  _AppointmentItem _mapRecord(AppointmentRecord record, int index) {
    const palettes = [
      (bg: Color(0xFFE3F7EF), fg: Color(0xFF00A878)),
      (bg: Color(0xFFE0F2FE), fg: Color(0xFF0369A1)),
      (bg: Color(0xFFFCE7F3), fg: Color(0xFFBE185D)),
      (bg: Color(0xFFFEF3C7), fg: Color(0xFFB45309)),
      (bg: Color(0xFFE0E7FF), fg: Color(0xFF4338CA)),
    ];
    final palette = palettes[index % palettes.length];
    final uiStatus = switch (record.status) {
      'Checked In' => 'In Progress',
      'Scheduled' => 'Pending',
      _ => record.status,
    };

    return _AppointmentItem(
      id: record.id,
      time: '${record.date} · ${record.time}',
      token: record.code,
      patientName: record.patientName,
      reason: record.type,
      status: uiStatus,
      queueApprovalStatus: record.queueApprovalStatus,
      initials: _initialsOf(record.patientName),
      avatarUrl: record.patientAvatarUrl,
      avatarBg: palette.bg,
      avatarFg: palette.fg,
      patientId: record.patientUhid.isNotEmpty ? record.patientUhid : record.code,
      age: record.patientAge > 0 ? record.patientAge : 0,
      gender: record.patientGender.isNotEmpty ? record.patientGender : 'Patient',
      phone: record.phone.isNotEmpty ? record.phone : 'Not set',
      department: record.department,
    );
  }

  List<AppointmentRecord> _itemsForTab(int tab) {
    final today = _todayIso();
    return _allAppointments.where((a) {
      if (tab == 0) {
        return a.date == today &&
            a.status != 'Cancelled';
      }
      if (tab == 1) {
        return a.date.compareTo(today) > 0 &&
            a.status != 'Completed' &&
            a.status != 'Cancelled';
      }
      return a.status == 'Completed' || a.status == 'Cancelled';
    }).toList()
      ..sort((a, b) {
        final aCompleted = a.status == 'Completed' ? 1 : 0;
        final bCompleted = b.status == 'Completed' ? 1 : 0;
        final statusOrder = aCompleted.compareTo(bCompleted);
        if (statusOrder != 0) return statusOrder;
        final dateOrder = a.date.compareTo(b.date);
        if (dateOrder != 0) return dateOrder;
        return _timeSortKey(a.time).compareTo(_timeSortKey(b.time));
      });
  }

  int _timeSortKey(String value) {
    final match = RegExp(
      r'(\d{1,2}):(\d{2})\s*(AM|PM)?',
      caseSensitive: false,
    ).firstMatch(value);
    if (match == null) return 24 * 60;
    var hour = int.tryParse(match.group(1)!) ?? 0;
    final minute = int.tryParse(match.group(2)!) ?? 0;
    final meridiem = match.group(3)?.toUpperCase();
    if (meridiem == 'PM' && hour < 12) hour += 12;
    if (meridiem == 'AM' && hour == 12) hour = 0;
    return hour * 60 + minute;
  }

  List<_AppointmentItem> get _filteredItems {
    final filtered = _itemsForTab(_selectedTab);
    return List.generate(
      filtered.length,
      (index) => _mapRecord(filtered[index], index),
    );
  }

  Future<void> _openQueueStatusSheet() async {
    int mode = 1; // 0: On Time, 1: Late (+), -1: Early (-)
    int selectedMinutes = 15;
    final reasonCtrl = TextEditingController();
    final currentDelay = _allAppointments.isNotEmpty
        ? _allAppointments.first.delayMinutes
        : 0;
    if (currentDelay > 0) {
      mode = 1;
      selectedMinutes = currentDelay;
    } else if (currentDelay < 0) {
      mode = -1;
      selectedMinutes = currentDelay.abs();
    } else {
      mode = 0;
    }
    if (_allAppointments.isNotEmpty &&
        _allAppointments.first.delayReason.isNotEmpty) {
      reasonCtrl.text = _allAppointments.first.delayReason;
    }

    const lateReasons = [
      'Emergency case in OPD',
      'Previous checkup took longer',
      'OT / Ward round',
    ];
    const earlyReasons = [
      'Doctor available early',
      'Appointments cancelled ahead',
    ];
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final chips = mode == -1 ? earlyReasons : lateReasons;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.viewInsetsOf(ctx).bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Live Queue Timing',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0B1315),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Notify waiting patients if OPD is running late or early.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('On Time')),
                        selected: mode == 0,
                        selectedColor: const Color(0xFF00A878),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: mode == 0
                              ? Colors.white
                              : const Color(0xFF1E293B),
                        ),
                        onSelected: (_) => setModalState(() => mode = 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Late (+)')),
                        selected: mode == 1,
                        selectedColor: const Color(0xFFEA580C),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: mode == 1
                              ? Colors.white
                              : const Color(0xFF1E293B),
                        ),
                        onSelected: (_) => setModalState(() => mode = 1),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Early (-)')),
                        selected: mode == -1,
                        selectedColor: const Color(0xFF0284C7),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: mode == -1
                              ? Colors.white
                              : const Color(0xFF1E293B),
                        ),
                        onSelected: (_) => setModalState(() => mode = -1),
                      ),
                    ),
                  ],
                ),
                if (mode != 0) ...[
                  const SizedBox(height: 14),
                  Text(
                    mode == 1 ? 'Late by (minutes)' : 'Early by (minutes)',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [10, 15, 20, 30, 45, 60].map((m) {
                      final selected = selectedMinutes == m;
                      return ChoiceChip(
                        label: Text('$m min'),
                        selected: selected,
                        selectedColor: const Color(0xFF00A878),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? Colors.white
                              : const Color(0xFF1E293B),
                        ),
                        onSelected: (_) =>
                            setModalState(() => selectedMinutes = m),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Reason for Patients',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: chips
                        .map(
                          (r) => ActionChip(
                            label: Text(
                              r,
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () =>
                                setModalState(() => reasonCtrl.text = r),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: reasonCtrl,
                    decoration: InputDecoration(
                      labelText: 'Custom reason',
                      filled: true,
                      fillColor: const Color(0xFFF0F7F5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            setModalState(() => saving = true);
                            final delay = mode == 0
                                ? 0
                                : (mode == 1
                                    ? selectedMinutes
                                    : -selectedMinutes);
                            try {
                              await DoctorService.instance.updateQueueStatus(
                                delayMinutes: delay,
                                reason: mode == 0 ? '' : reasonCtrl.text.trim(),
                                date: _todayIso(),
                              );
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              await _loadAppointments();
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Queue timing updated'),
                                  backgroundColor: Color(0xFF00A878),
                                ),
                              );
                            } catch (e) {
                              setModalState(() => saving = false);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    e
                                        .toString()
                                        .replaceFirst('Exception: ', ''),
                                  ),
                                  backgroundColor: const Color(0xFFDC2626),
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00A878),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      saving ? 'Updating...' : 'Save Queue Status',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredItems;
    final todayCount = _itemsForTab(0).length;
    final upcomingCount = _itemsForTab(1).length;
    final historyCount = _itemsForTab(2).length;

    return ColoredBox(
      color: const Color(0xFFF0F7F5),
      child: Column(
        children: [
          // Top Header Bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(8, 10, 14, 10),
            child: Row(
              children: [
                IconButton(
                  onPressed: widget.onBackToDashboard,
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 20,
                    color: Color(0xFF0B1315),
                  ),
                ),
                const Expanded(
                  child: Text(
                    'Appointments',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _openQueueStatusSheet,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE3F7EF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.schedule_rounded,
                      size: 20,
                      color: Color(0xFF00A878),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Filter Pill Tabs
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Row(
              children: [
                Expanded(
                  child: _FilterPill(
                    label: 'Today ($todayCount)',
                    selected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _FilterPill(
                    label: 'Upcoming ($upcomingCount)',
                    selected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _FilterPill(
                    label: 'History ($historyCount)',
                    selected: _selectedTab == 2,
                    onTap: () => setState(() => _selectedTab = 2),
                  ),
                ),
              ],
            ),
          ),

          // Appointments List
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
                                onPressed: _loadAppointments,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00A878),
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Retry'),
                              ),
                            ),
                          ],
                        )
                      : items.isEmpty
                          ? ListView(
                              padding: const EdgeInsets.all(24),
                              children: const [
                                SizedBox(height: 60),
                                Icon(
                                  Icons.event_busy_rounded,
                                  size: 48,
                                  color: Color(0xFF94A3B8),
                                ),
                                SizedBox(height: 12),
                                Center(
                                  child: Text(
                                    'No appointments in this section',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF334155),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : ListView.separated(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 14, 16, 18),
                              itemCount: items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final appt = items[index];
                                return _AppointmentCard(
                                  item: appt,
                                  onApproveQueue: () async {
                                    try {
                                      await DoctorService.instance
                                          .approveAppointmentQueue(appt.id);
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Queue approved for ${appt.patientName} (${appt.token})',
                                          ),
                                          backgroundColor: const Color(0xFF00A878),
                                        ),
                                      );
                                      _loadAppointments();
                                    } catch (e) {
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(e.toString()),
                                          backgroundColor: const Color(0xFFDC2626),
                                        ),
                                      );
                                    }
                                  },
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => PatientDetailsScreen(
                                          patient: PatientDetailsArgs(
                                            appointmentId: appt.id,
                                            patientName: appt.patientName,
                                            patientId: appt.patientId,
                                            age: appt.age,
                                            gender: appt.gender,
                                            phone: appt.phone,
                                            department: appt.department,
                                            appointmentTime: appt.time,
                                            reason: appt.reason,
                                            initials: appt.initials,
                                            avatarUrl: appt.avatarUrl,
                                            avatarBg: appt.avatarBg,
                                            avatarFg: appt.avatarFg,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF00A878) : const Color(0xFFF2F7F6),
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
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            style: TextStyle(
              fontSize: 12.8,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({
    required this.item,
    required this.onTap,
    this.onApproveQueue,
  });

  final _AppointmentItem item;
  final VoidCallback onTap;
  final VoidCallback? onApproveQueue;

  Color _badgeBg(String status) {
    switch (status) {
      case 'In Progress':
      case 'Completed':
        return const Color(0xFFD7F5EA);
      case 'Pending':
        return const Color(0xFFFDECD2);
      case 'Upcoming':
      default:
        return const Color(0xFFDBEAFE);
    }
  }

  Color _badgeFg(String status) {
    switch (status) {
      case 'In Progress':
      case 'Completed':
        return const Color(0xFF00A878);
      case 'Pending':
        return const Color(0xFFB45309);
      case 'Upcoming':
      default:
        return const Color(0xFF1D4ED8);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Patient Avatar
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: item.avatarBg,
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFE4EFEC),
                width: 1.5,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: () {
              final resolved = ApiConfig.resolveMediaUrl(item.avatarUrl);
              if (resolved.isNotEmpty) {
                return Image.network(
                  resolved,
                  width: 54,
                  height: 54,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Text(
                    item.initials,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: item.avatarFg,
                    ),
                  ),
                );
              }
              return Text(
                item.initials,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: item.avatarFg,
                ),
              );
            }(),
          ),
          const SizedBox(width: 12),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.time,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0B1315),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _badgeBg(item.status),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        item.status,
                        style: TextStyle(
                          fontSize: 11.2,
                          fontWeight: FontWeight.w700,
                          color: _badgeFg(item.status),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.token,
                  style: const TextStyle(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.patientName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0B1315),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.reason,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF5C6D70),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: Color(0xFF00A878),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: item.queueApprovalStatus == 'Approved'
                            ? const Color(0xFFE3F7EF)
                            : item.queueApprovalStatus == 'Expired'
                                ? const Color(0xFFFEE2E2)
                                : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        item.queueApprovalStatus == 'Approved'
                            ? 'Queue Approved'
                            : item.queueApprovalStatus == 'Expired'
                                ? 'Expired'
                                : 'Pending Approval',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: item.queueApprovalStatus == 'Approved'
                              ? const Color(0xFF00A878)
                              : item.queueApprovalStatus == 'Expired'
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFFB45309),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (item.status == 'Pending' &&
                        item.queueApprovalStatus == 'Pending' &&
                        onApproveQueue != null)
                      SizedBox(
                        height: 30,
                        child: ElevatedButton(
                          onPressed: onApproveQueue,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00A878),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Approve Queue',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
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
      ),
    );
  }
}

class _AppointmentItem {
  const _AppointmentItem({
    required this.id,
    required this.time,
    required this.token,
    required this.patientName,
    required this.reason,
    required this.status,
    this.queueApprovalStatus = 'Approved',
    required this.initials,
    this.avatarUrl = '',
    required this.avatarBg,
    required this.avatarFg,
    required this.patientId,
    required this.age,
    required this.gender,
    required this.phone,
    required this.department,
  });

  final String id;
  final String time;
  final String token;
  final String patientName;
  final String reason;
  final String status;
  final String queueApprovalStatus;
  final String initials;
  final String avatarUrl;
  final Color avatarBg;
  final Color avatarFg;
  final String patientId;
  final int age;
  final String gender;
  final String phone;
  final String department;
}
