import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session_manager.dart';
import '../../services/doctor_service.dart';
import '../../services/patient_service.dart';
import 'consult_doctor_screen.dart';
import 'our_doctors_screen.dart';

const Color _kCreamBg = Color(0xFFFAF4E6);
const Color _kCardBg = Color(0xFFFFFDF8);
const Color _kCardBorder = Color(0xFFEDE4D3);
const Color _kForestGreen = Color(0xFF0B3B2B);
const Color _kForestGreenDark = Color(0xFF06251B);
const Color _kCrimsonRed = Color(0xFFC8261D);
const Color _kMutedText = Color(0xFF56665E);
const Color _kInkText = Color(0xFF0F291E);

DateTime? _appointmentStart(AppointmentRecord appointment) {
  final date = DateTime.tryParse(appointment.date.trim());
  final match = RegExp(
    r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$',
    caseSensitive: false,
  ).firstMatch(appointment.time.trim());
  if (date == null || match == null) return null;

  var hour = int.tryParse(match.group(1)!) ?? -1;
  final minute = int.tryParse(match.group(2)!) ?? -1;
  final period = match.group(3)?.toUpperCase();
  if (hour < 0 || minute < 0 || minute > 59) return null;
  if (period != null) {
    if (hour < 1 || hour > 12) return null;
    hour %= 12;
    if (period == 'PM') hour += 12;
  } else if (hour > 23) {
    return null;
  }

  return DateTime(date.year, date.month, date.day, hour, minute);
}

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({
    super.key,
    required this.onSwitchTab,
    required this.onLogout,
  });

  final ValueChanged<int> onSwitchTab;
  final VoidCallback onLogout;

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  PatientProfileData? _profile;
  List<AppointmentRecord> _appointments = [];
  bool _isLoadingAppointments = true;
  bool _hasLoadedAppointments = false;
  String? _appointmentsError;
  Timer? _queueRefreshTimer;
  Timer? _uiTickTimer;
  final Set<String> _notifiedTurnAppointmentIds = {};

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadAppointments();
    _queueRefreshTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _loadAppointments(),
    );
    _uiTickTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (!mounted || _nextAppointment == null) return;
        setState(() {});
        _checkAndAlertTurn();
      },
    );
  }

  @override
  void dispose() {
    _queueRefreshTimer?.cancel();
    _uiTickTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await PatientService.instance.fetchMyProfile();
      if (!mounted) return;
      setState(() => _profile = profile);
    } catch (_) {
      // Fall back to session user name if profile fetch fails.
    }
  }

  Future<void> _loadAppointments() async {
    if (!mounted) return;
    setState(() {
      _isLoadingAppointments = !_hasLoadedAppointments;
      _appointmentsError = null;
    });

    try {
      final appointments = await PatientService.instance.fetchMyAppointments();
      if (!mounted) return;
      setState(() => _appointments = appointments);
      _checkAndAlertTurn();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _appointmentsError = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _appointmentsError = 'Could not load queue status. Please retry.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingAppointments = false;
          _hasLoadedAppointments = true;
        });
      }
    }
  }

  Future<void> _refreshDashboard() async {
    await Future.wait([
      _loadProfile(),
      _loadAppointments(),
    ]);
  }

  List<AppointmentRecord> get _upcomingAppointments {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final active = _appointments.where((appointment) {
      final status = appointment.status.toLowerCase();
      if (status != 'scheduled' && status != 'checked in') return false;
      final start = _appointmentStart(appointment);
      if (start == null) return true;
      return !DateTime(start.year, start.month, start.day).isBefore(todayDate);
    }).toList();

    active.sort((a, b) {
      final aStart = _appointmentStart(a);
      final bStart = _appointmentStart(b);
      if (aStart == null && bStart == null) return a.code.compareTo(b.code);
      if (aStart == null) return 1;
      if (bStart == null) return -1;
      final cmp = aStart.compareTo(bStart);
      return cmp != 0 ? cmp : a.code.compareTo(b.code);
    });
    return active;
  }

  AppointmentRecord? get _nextAppointment {
    final upcoming = _upcomingAppointments;
    return upcoming.isEmpty ? null : upcoming.first;
  }

  DateTime? _expectedTurn(AppointmentRecord appointment) {
    final appointmentTime = _appointmentStart(appointment);
    if (appointmentTime == null) return null;
    return appointmentTime.add(
      Duration(minutes: appointment.estimatedWaitMinutes),
    );
  }

  String _remainingTime(DateTime expectedTurn) {
    final remaining = expectedTurn.difference(DateTime.now());
    if (remaining <= Duration.zero) return 'Your turn should be now';

    final totalSeconds = remaining.inSeconds;
    if (totalSeconds < 60) return 'About $totalSeconds sec left';
    final totalMinutes = (totalSeconds / 60).ceil();
    final days = totalMinutes ~/ (24 * 60);
    final remainingAfterDays = totalMinutes % (24 * 60);
    final hours = remainingAfterDays ~/ 60;
    final minutes = remainingAfterDays % 60;
    if (days > 0 && hours > 0) return 'About $days d $hours h left';
    if (days > 0) return 'About $days d left';
    if (hours > 0 && minutes > 0) return 'About $hours h $minutes min left';
    if (hours > 0) return 'About $hours h left';
    return 'About $minutes min left';
  }

  String _expectedTurnLabel(BuildContext context, DateTime expectedTurn) {
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(expectedTurn));
    final now = DateTime.now();
    final isToday = expectedTurn.year == now.year &&
        expectedTurn.month == now.month &&
        expectedTurn.day == now.day;
    if (isToday) return time;
    return '$time · ${expectedTurn.day}/${expectedTurn.month}';
  }

  static const _mediaChannel = MethodChannel('com.example.aap/media');

  Future<void> _playTurnSound() async {
    await HapticFeedback.heavyImpact();
    try {
      await _mediaChannel.invokeMethod<bool>('playTurnAlert');
    } catch (_) {
      await SystemSound.play(SystemSoundType.alert);
    }
  }

  void _checkAndAlertTurn() {
    final next = _nextAppointment;
    if (next == null) return;
    final expectedTurn = _expectedTurn(next);
    final timeReached =
        expectedTurn != null && !DateTime.now().isBefore(expectedTurn);
    final isTurnNow =
        next.status.toLowerCase() == 'checked in' ||
        (next.queuePosition > 0 && next.patientsAhead == 0) ||
        timeReached;
    if (!isTurnNow || _notifiedTurnAppointmentIds.contains(next.id)) return;

    _notifiedTurnAppointmentIds.add(next.id);
    _playTurnSound();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _showYourTurnModal(next);
      }
    });
  }

  void _showYourTurnModal(AppointmentRecord appointment) {
    final isCheckedIn = appointment.status.toLowerCase() == 'checked in';
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: _kCardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFECEFE4),
                  shape: BoxShape.circle,
                  border: Border.all(color: _kForestGreen, width: 2.5),
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  size: 36,
                  color: _kForestGreen,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isCheckedIn ? 'Consultation Started!' : "It's Your Turn!",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: _kInkText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isCheckedIn
                    ? 'Please proceed to the doctor cabin now.'
                    : 'You are next in line. Please be ready near the doctor cabin.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: _kMutedText,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _kCreamBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _kCardBorder),
                ),
                child: Column(
                  children: [
                    Text(
                      appointment.doctorName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _kInkText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${appointment.department} · Token ${appointment.code}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _kForestGreen,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _playTurnSound,
                    icon: const Icon(Icons.volume_up_rounded, size: 18),
                    label: const Text('Sound'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _kForestGreen,
                      side: const BorderSide(color: _kForestGreen),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kForestGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Got It',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _callAmbulance() async {
    try {
      final opened = await launchUrl(
        Uri(scheme: 'tel', path: '108'),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        _showMessage('Could not open the dialer. Please call 108 directly.');
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Could not open the dialer. Please call 108 directly.');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openAppointmentBooking() {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: OurDoctorsScreen()),
          ),
        )
        .then((_) => _refreshDashboard());
  }

  void _openConsultDoctor() {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => const ConsultDoctorScreen(),
          ),
        )
        .then((_) => _refreshDashboard());
  }

  void _showQueueBottomSheet() {
    final nextAppointment = _nextAppointment;
    final expectedTurn =
        nextAppointment == null ? null : _expectedTurn(nextAppointment);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _kCardBg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD6CEC0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            _QueueStatusCard(
              appointment: nextAppointment,
              isLoading: _isLoadingAppointments,
              errorMessage: _appointmentsError,
              onRetry: () {
                Navigator.pop(ctx);
                _loadAppointments();
              },
              onBookAppointment: () {
                Navigator.pop(ctx);
                _openAppointmentBooking();
              },
              expectedTurn: expectedTurn,
              expectedTurnLabel: expectedTurn == null
                  ? null
                  : _expectedTurnLabel(context, expectedTurn),
              remainingTime:
                  expectedTurn == null ? null : _remainingTime(expectedTurn),
            ),
          ],
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'PT';
    final names = parts.toList();
    if (names.length == 1) return names.first[0].toUpperCase();
    return '${names.first[0]}${names[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final avatarUrl = ApiConfig.resolveMediaUrl(profile?.avatarUrl ?? '');
    final upcomingList = _upcomingAppointments;
    final nextAppointment = _nextAppointment;
    final expectedTurn =
        nextAppointment == null ? null : _expectedTurn(nextAppointment);
    final displayName = profile?.name.trim().isNotEmpty == true
        ? profile!.name.trim()
        : SessionManager.instance.currentUser?.fullName ?? 'Patient';
    final firstName = displayName.split(RegExp(r'\s+')).first;

    return ColoredBox(
      color: _kCreamBg,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            right: 0,
            child: CustomPaint(
              size: const Size(210, 128),
              painter: _TopRightCornerPainter(),
            ),
          ),
          RefreshIndicator(
            color: _kForestGreen,
            onRefresh: _refreshDashboard,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              children: [
                // Top Header Bar
                Row(
                  children: [
                    Image.asset(
                      'assets/images/bhuj_logo_horizontal.png',
                      height: 36,
                      fit: BoxFit.contain,
                    ),
                    const Spacer(),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          tooltip: 'Queue & notifications',
                          onPressed: _showQueueBottomSheet,
                          icon: const Icon(
                            Icons.notifications_none_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        if (upcomingList.isNotEmpty)
                          Positioned(
                            right: 11,
                            top: 10,
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: _kCrimsonRed,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _kForestGreen,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => widget.onSwitchTab(3),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF0E4432),
                          border: Border.all(
                            color: const Color(0xFF6B9685),
                            width: 1.5,
                          ),
                          image: avatarUrl.isNotEmpty
                              ? DecorationImage(
                                  image: NetworkImage(avatarUrl),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: avatarUrl.isEmpty
                            ? Text(
                                _initials(displayName),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Hero Greeting Card
                Container(
                  height: 174,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0E4532), _kForestGreenDark],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: _kForestGreen.withValues(alpha: 0.22),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: _HeroBannerArtPainter()),
                      Positioned(
                        right: -4,
                        top: 4,
                        bottom: 4,
                        child: IgnorePointer(
                          child: Image.asset(
                            'assets/images/stethoscope.png',
                            width: 152,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 128, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Hello,',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFFEAF3EE),
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              firstName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Your health, our priority',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFFD0E3DA),
                              ),
                            ),
                            const Spacer(),
                            Material(
                              color: _kCreamBg,
                              borderRadius: BorderRadius.circular(24),
                              child: InkWell(
                                onTap: _openConsultDoctor,
                                borderRadius: BorderRadius.circular(24),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Consult Doctor',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: _kForestGreen,
                                        ),
                                      ),
                                      SizedBox(width: 6),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 15,
                                        color: _kForestGreen,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Single Book Appointment Card
                _BookAppointmentCard(onTap: _openAppointmentBooking),
                const SizedBox(height: 22),

                // Health Overview Header
                Row(
                  children: [
                    const Text(
                      'Health Overview',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _kInkText,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () => widget.onSwitchTab(1),
                      borderRadius: BorderRadius.circular(12),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View All',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: _kCrimsonRed,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: _kCrimsonRed,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Health Overview Card
                _HealthOverviewCard(
                  upcomingCount: upcomingList.length,
                  nextAppointment: nextAppointment,
                  expectedTurnLabel: expectedTurn == null
                      ? null
                      : _expectedTurnLabel(context, expectedTurn),
                  remainingTime: expectedTurn == null
                      ? null
                      : _remainingTime(expectedTurn),
                  isLoading: _isLoadingAppointments,
                  onTap: nextAppointment != null
                      ? _showQueueBottomSheet
                      : _openAppointmentBooking,
                ),
                if (nextAppointment != null) ...[
                  const SizedBox(height: 14),
                  _LiveQueueTrackerCard(
                    appointment: nextAppointment,
                    expectedTurn: expectedTurn,
                    expectedTurnLabel: expectedTurn == null
                        ? null
                        : _expectedTurnLabel(context, expectedTurn),
                    remainingTime: expectedTurn == null
                        ? null
                        : _remainingTime(expectedTurn),
                    onRefresh: _loadAppointments,
                    onViewAll: () => widget.onSwitchTab(1),
                  ),
                ],
                const SizedBox(height: 18),

                // Call Ambulance Banner
                Container(
                  height: 178,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0C3E2D), Color(0xFF051E15)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: _kForestGreen.withValues(alpha: 0.2),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: _AmbulanceBannerArtPainter()),
                      Positioned(
                        right: 12,
                        top: 8,
                        child: IgnorePointer(
                          child: Image.asset(
                            'assets/images/ambulance.png',
                            width: 144,
                            height: 102,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Call Ambulance',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Emergency Assistance\n24×7',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFFD0E3DA),
                                height: 1.35,
                              ),
                            ),
                            const Spacer(),
                            Align(
                              alignment: Alignment.bottomRight,
                              child: Material(
                                color: _kCrimsonRed,
                                borderRadius: BorderRadius.circular(24),
                                elevation: 2,
                                child: InkWell(
                                  onTap: _callAmbulance,
                                  borderRadius: BorderRadius.circular(24),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.call_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Call Now',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _BookAppointmentCard extends StatelessWidget {
  const _BookAppointmentCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kCardBorder),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A3B23).withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              const Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 4,
                child: ColoredBox(color: _kForestGreen),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: Color(0xFFECEFE4),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.calendar_month_rounded,
                        color: _kForestGreen,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Book an Appointment',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _kInkText,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Find a doctor and choose a suitable time',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _kMutedText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF33413A),
                      size: 22,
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

class _HealthOverviewCard extends StatelessWidget {
  const _HealthOverviewCard({
    required this.upcomingCount,
    required this.nextAppointment,
    required this.expectedTurnLabel,
    required this.remainingTime,
    required this.isLoading,
    required this.onTap,
  });

  final int upcomingCount;
  final AppointmentRecord? nextAppointment;
  final String? expectedTurnLabel;
  final String? remainingTime;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final current = nextAppointment;
    final titleText = upcomingCount > 0
        ? '$upcomingCount Upcoming Visit${upcomingCount == 1 ? '' : 's'}'
        : 'No Upcoming Visits';

    String subtitleText;
    if (isLoading && current == null) {
      subtitleText = 'Checking your upcoming schedule...';
    } else if (current != null) {
      subtitleText = 'Next visit on ${current.date}, ${current.time}';
      if (current.queuePosition > 0 && remainingTime != null) {
        subtitleText =
            'Queue #${current.queuePosition} · $remainingTime ($expectedTurnLabel)';
      }
    } else {
      subtitleText = 'Tap to book your next doctor visit';
    }

    return Container(
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kCardBorder),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A3B23).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: CustomPaint(
                    size: const Size(140, 58),
                    painter: _HealthSparklinePainter(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: _kForestGreen,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.monitor_heart_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titleText,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _kInkText,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitleText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: _kMutedText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 44),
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

class _QueueStatusCard extends StatelessWidget {
  const _QueueStatusCard({
    required this.appointment,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.onBookAppointment,
    required this.expectedTurn,
    required this.expectedTurnLabel,
    required this.remainingTime,
  });

  final AppointmentRecord? appointment;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onBookAppointment;
  final DateTime? expectedTurn;
  final String? expectedTurnLabel;
  final String? remainingTime;

  @override
  Widget build(BuildContext context) {
    final currentAppointment = appointment;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCreamBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.query_builder_rounded,
                size: 20,
                color: _kForestGreen,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Your Queue Status',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _kInkText,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh queue status',
                visualDensity: VisualDensity.compact,
                onPressed: onRetry,
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 20,
                  color: _kForestGreen,
                ),
              ),
            ],
          ),
          if (isLoading && currentAppointment == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: CircularProgressIndicator(color: _kForestGreen),
              ),
            )
          else if (errorMessage != null && currentAppointment == null)
            _QueueMessage(
              message: errorMessage!,
              actionLabel: 'Retry',
              onAction: onRetry,
            )
          else if (currentAppointment == null)
            _QueueMessage(
              message:
                  'No upcoming appointment. Book a visit to see your queue number and estimated turn time here.',
              actionLabel: 'Book appointment',
              onAction: onBookAppointment,
            )
          else ...[
            if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Could not refresh queue status. Showing the last loaded estimate.',
                  style: TextStyle(fontSize: 12, color: Colors.orange.shade900),
                ),
              ),
            Text(
              '${currentAppointment.doctorName} · ${currentAppointment.department}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _kMutedText,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Appointment: ${currentAppointment.date} · ${currentAppointment.time}',
              style: const TextStyle(fontSize: 12, color: _kMutedText),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: _kForestGreen,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    currentAppointment.queuePosition > 0
                        ? '#${currentAppointment.queuePosition}'
                        : '--',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentAppointment.queuePosition > 0
                            ? 'Your queue number'
                            : 'Queue number not assigned yet',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _kInkText,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Token: ${currentAppointment.code}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: _kMutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _kCardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _kCardBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    color: _kForestGreen,
                    size: 21,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          remainingTime ?? 'Turn time unavailable',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _kInkText,
                          ),
                        ),
                        if (expectedTurnLabel != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Estimated turn: $expectedTurnLabel',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _kMutedText,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  currentAppointment.patientsAhead == 0
                      ? Icons.check_circle_outline_rounded
                      : Icons.people_alt_outlined,
                  size: 17,
                  color: _kForestGreen,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    currentAppointment.queuePosition <= 0
                        ? 'Queue position is not available yet'
                        : currentAppointment.patientsAhead == 0
                        ? 'You are next in line'
                        : '${currentAppointment.patientsAhead} patient${currentAppointment.patientsAhead == 1 ? '' : 's'} ahead of you',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _kForestGreen,
                    ),
                  ),
                ),
              ],
            ),
            if (currentAppointment.delayReason.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                currentAppointment.delayReason,
                style: const TextStyle(fontSize: 12, color: _kMutedText),
              ),
            ],
            if (expectedTurn != null) ...[
              const SizedBox(height: 8),
              const Text(
                "Approximate only: 2 min per patient ahead, adjusted for the doctor's delay. Actual turn time may change.",
                style: TextStyle(fontSize: 11, color: _kMutedText),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _QueueMessage extends StatelessWidget {
  const _QueueMessage({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: const TextStyle(
            fontSize: 13,
            color: _kMutedText,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            foregroundColor: _kForestGreen,
            padding: EdgeInsets.zero,
          ),
          child: Text(actionLabel),
        ),
      ],
    );
  }
}

class _TopRightCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.28, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.92)
      ..quadraticBezierTo(
        size.width * 0.48,
        size.height * 0.98,
        size.width * 0.22,
        size.height * 0.48,
      )
      ..quadraticBezierTo(
        size.width * 0.14,
        size.height * 0.18,
        size.width * 0.28,
        0,
      )
      ..close();

    canvas.drawPath(path, Paint()..color = _kForestGreen);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeroBannerArtPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Subtle translucent arc
    final arcPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.45),
      size.height * 0.56,
      arcPaint,
    );

    // Subtle medical cross watermark
    final crossPaint = Paint()..color = Colors.white.withValues(alpha: 0.09);
    final cx = size.width * 0.72;
    final cy = size.height * 0.30;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy), width: 34, height: 11),
        const Radius.circular(2),
      ),
      crossPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy), width: 11, height: 34),
        const Radius.circular(2),
      ),
      crossPaint,
    );

    // Bottom-right crimson curved sweep
    final redSweep = Path()
      ..moveTo(size.width * 0.54, size.height)
      ..quadraticBezierTo(
        size.width * 0.65,
        size.height * 0.50,
        size.width,
        size.height * 0.58,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      redSweep,
      Paint()..color = _kCrimsonRed.withValues(alpha: 0.90),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AmbulanceBannerArtPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rightSweep = Path()
      ..moveTo(size.width * 0.44, size.height)
      ..quadraticBezierTo(
        size.width * 0.56,
        size.height * 0.28,
        size.width * 0.74,
        0,
      )
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..close();

    final sweepPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0.85, -0.1),
        radius: 0.95,
        colors: [
          Color(0xFFA63D26),
          Color(0xFF4F2119),
          Color(0xFF191514),
        ],
        stops: [0.0, 0.52, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(rightSweep, sweepPaint);

    // Subtle warm speed/headlight streak
    final streakPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFFF6B3D).withValues(alpha: 0.0),
          const Color(0xFFFF6B3D).withValues(alpha: 0.22),
          const Color(0xFFFF9E6D).withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromLTWH(size.width * 0.45, size.height * 0.65, size.width * 0.55, 28),
      );
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.45, size.height * 0.68, size.width * 0.55, 18),
      streakPaint,
    );

    final crossPaint = Paint()..color = Colors.white.withValues(alpha: 0.05);
    final cx = size.width * 0.48;
    final cy = size.height * 0.62;
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx, cy), width: 34, height: 10),
      crossPaint,
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx, cy), width: 10, height: 34),
      crossPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HealthSparklinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePath = Path()
      ..moveTo(0, size.height * 0.88)
      ..cubicTo(
        size.width * 0.18,
        size.height * 0.86,
        size.width * 0.26,
        size.height * 0.62,
        size.width * 0.36,
        size.height * 0.64,
      )
      ..cubicTo(
        size.width * 0.46,
        size.height * 0.66,
        size.width * 0.56,
        size.height * 0.34,
        size.width * 0.66,
        size.height * 0.38,
      )
      ..cubicTo(
        size.width * 0.75,
        size.height * 0.42,
        size.width * 0.83,
        size.height * 0.18,
        size.width * 0.90,
        size.height * 0.24,
      )
      ..quadraticBezierTo(
        size.width * 0.96,
        size.height * 0.30,
        size.width,
        size.height * 0.42,
      );

    final fillPath = Path.from(linePath)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _kForestGreen.withValues(alpha: 0.18),
          _kForestGreen.withValues(alpha: 0.01),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = _kForestGreen.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);

    // Peak dot matching reference
    final dotCenter = Offset(size.width * 0.86, size.height * 0.22);
    canvas.drawCircle(dotCenter, 4.2, Paint()..color = Colors.white);
    canvas.drawCircle(dotCenter, 3.0, Paint()..color = _kCrimsonRed);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LiveQueueTrackerCard extends StatelessWidget {
  const _LiveQueueTrackerCard({
    required this.appointment,
    required this.expectedTurn,
    required this.expectedTurnLabel,
    required this.remainingTime,
    required this.onRefresh,
    required this.onViewAll,
  });

  final AppointmentRecord appointment;
  final DateTime? expectedTurn;
  final String? expectedTurnLabel;
  final String? remainingTime;
  final VoidCallback onRefresh;
  final VoidCallback onViewAll;

  bool get _isTimeReached =>
      expectedTurn != null && !DateTime.now().isBefore(expectedTurn!);

  int get _currentStep {
    final status = appointment.status.toLowerCase();
    if (status == 'checked in' ||
        (appointment.queuePosition > 0 && appointment.patientsAhead == 0) ||
        _isTimeReached) {
      return 3; // Your Turn / In Consultation
    }
    if (appointment.queuePosition > 0 && appointment.patientsAhead <= 1) {
      return 2; // Up Next
    }
    if (appointment.queuePosition > 0) {
      return 1; // In Queue
    }
    return 0; // Booked
  }

  String get _headlineText {
    final status = appointment.status.toLowerCase();
    if (status == 'checked in') return 'Your consultation is in progress';
    if (appointment.queuePosition > 0 && appointment.patientsAhead == 0) {
      return 'You are next in line!';
    }
    if (_isTimeReached) return 'Your turn should be now!';
    if (remainingTime != null) return 'Turn $remainingTime';
    return 'Appointment scheduled';
  }

  @override
  Widget build(BuildContext context) {
    final step = _currentStep;
    final servingText = appointment.currentlyServing.isNotEmpty
        ? appointment.currentlyServing
        : 'Waiting';
    final queueText = appointment.queuePosition > 0
        ? (appointment.queueTotal > 0
              ? '#${appointment.queuePosition} / ${appointment.queueTotal}'
              : '#${appointment.queuePosition}')
        : '--';
    final aheadText = appointment.queuePosition <= 0
        ? '--'
        : appointment.patientsAhead == 0
        ? 'Next'
        : '${appointment.patientsAhead}';

    const steps = ['Booked', 'In Queue', 'Up Next', 'Your Turn'];

    return Container(
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kCardBorder),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A3B23).withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Blinkit-style dark green live status header
          Container(
            color: _kForestGreen,
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF4ADE80),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                const Text(
                  'LIVE QUEUE TRACKER',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    appointment.code.isNotEmpty
                        ? appointment.code
                        : appointment.status,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: onRefresh,
                  borderRadius: BorderRadius.circular(16),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.refresh_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ETA Headline + Doctor
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _headlineText,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: _kInkText,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${appointment.doctorName} · ${appointment.department}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: _kMutedText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            expectedTurnLabel != null
                                ? 'Slot: ${appointment.date} · ${appointment.time}  |  Est: $expectedTurnLabel'
                                : 'Slot: ${appointment.date} · ${appointment.time}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: _kMutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (appointment.queuePosition > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECEFE4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFDADFD0)),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'TOKEN',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: _kMutedText,
                              ),
                            ),
                            Text(
                              '#${appointment.queuePosition}',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: _kForestGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // 3-Column Live Metrics: Now Serving | Your Queue | Ahead
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _kCreamBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _kCardBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _LiveMetricCell(
                          label: 'Now Serving',
                          value: servingText,
                          valueColor: appointment.currentlyServing.isNotEmpty
                              ? _kCrimsonRed
                              : _kInkText,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: _kCardBorder,
                      ),
                      Expanded(
                        child: _LiveMetricCell(
                          label: 'Your Queue',
                          value: queueText,
                          valueColor: _kForestGreen,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: _kCardBorder,
                      ),
                      Expanded(
                        child: _LiveMetricCell(
                          label: 'Ahead of You',
                          value: aheadText,
                          valueColor: _kInkText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Blinkit-style 4-Step Progress Stepper
                Row(
                  children: List.generate(steps.length * 2 - 1, (i) {
                    if (i.isOdd) {
                      final lineIdx = i ~/ 2;
                      final active = step > lineIdx;
                      return Expanded(
                        child: Container(
                          height: 3,
                          margin: const EdgeInsets.only(bottom: 18),
                          decoration: BoxDecoration(
                            color: active
                                ? _kForestGreen
                                : const Color(0xFFE5DEC9),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      );
                    }
                    final idx = i ~/ 2;
                    final done = step >= idx;
                    final isCurrent = step == idx;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: done ? _kForestGreen : _kCreamBg,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: done
                                  ? _kForestGreen
                                  : const Color(0xFFD6CEC0),
                              width: isCurrent ? 2.5 : 1.5,
                            ),
                          ),
                          child: Icon(
                            done ? Icons.check_rounded : Icons.circle,
                            size: done ? 14 : 7,
                            color: done
                                ? Colors.white
                                : const Color(0xFFBDB3A1),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          steps[idx],
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight:
                                isCurrent ? FontWeight.w800 : FontWeight.w600,
                            color: done ? _kInkText : _kMutedText,
                          ),
                        ),
                      ],
                    );
                  }),
                ),

                if (appointment.delayReason.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Note: ${appointment.delayReason}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveMetricCell extends StatelessWidget {
  const _LiveMetricCell({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: _kMutedText,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
