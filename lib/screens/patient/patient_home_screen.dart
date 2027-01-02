import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session_manager.dart';
import '../../services/doctor_service.dart';
import '../../services/patient_service.dart';
import '../lab/lab_tests_screen.dart';
import 'consult_doctor_screen.dart';
import 'our_doctors_screen.dart';
import 'doctor_details_screen.dart';
import 'patient_prescription_screen.dart';

const Color _kCreamBg = Color(0xFFF0F7F5);
const Color _kCardBg = Color(0xFFFFFFFF);
const Color _kCardBorder = Color(0xFFE4EFEC);
const Color _kForestGreen = Color(0xFF00A878);
const Color _kForestGreenDark = Color(0xFF00B085);
const Color _kCrimsonRed = Color(0xFFC8261D);
const Color _kMutedText = Color(0xFF5C6D70);
const Color _kInkText = Color(0xFF0B1315);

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
  final _homeSearchController = TextEditingController();
  final _homeSearchFocus = FocusNode();
  List<PublicDoctorItem> _homeSearchDoctors = const [];
  List<PublicHospitalItem> _homeSearchHospitals = const [];
  List<DiseaseOptionItem> _homeSearchSpecialities = const [];
  bool _homeSearchLoaded = false;
  bool _homeSearchLoading = false;
  PatientProfileData? _profile;
  List<AppointmentRecord> _appointments = [];
  bool _isLoadingAppointments = true;
  bool _hasLoadedAppointments = false;
  bool _isFetchingAppointments = false;
  String? _appointmentsError;
  Timer? _queueRefreshTimer;
  Timer? _uiTickTimer;
  static final Set<String> _notifiedTurnAppointmentIds = {};
  static final Map<String, String> _previousApprovalStatusById = {};
  static final Set<String> _notifiedApprovalIds = {};
  static final Set<String> _notifiedEarlyReminderIds = {};
  static final Set<String> _notifiedExpiredIds = {};
  static final Map<String, String> _previousStatusById = {};
  static final Set<String> _justCheckedInIds = {};

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadAppointments();
    _queueRefreshTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _loadAppointments(),
    );
    _uiTickTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (!mounted || _nextAppointment == null) return;
        setState(() {});
        _checkAndNotifyEarlyReminder();
        _checkAndAlertTurn();
      },
    );
  }

  @override
  void dispose() {
    _queueRefreshTimer?.cancel();
    _uiTickTimer?.cancel();
    _homeSearchController.dispose();
    _homeSearchFocus.dispose();
    super.dispose();
  }

  Future<void> _loadHomeSearchData() async {
    if (_homeSearchLoaded || _homeSearchLoading) return;
    setState(() => _homeSearchLoading = true);
    try {
      final results = await Future.wait<dynamic>([
        PatientService.instance.fetchDoctors(),
        PatientService.instance.fetchHospitals(),
        PatientService.instance.fetchDiseases(),
      ]);
      if (!mounted) return;
      setState(() {
        _homeSearchDoctors = results[0] as List<PublicDoctorItem>;
        _homeSearchHospitals = results[1] as List<PublicHospitalItem>;
        _homeSearchSpecialities = results[2] as List<DiseaseOptionItem>;
        _homeSearchLoaded = true;
        _homeSearchLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _homeSearchLoading = false);
    }
  }

  List<_HomeSearchResult> get _homeSearchResults {
    final query = _homeSearchController.text.trim().toLowerCase();
    if (query.isEmpty) return const [];
    final results = <_HomeSearchResult>[];
    for (final doctor in _homeSearchDoctors) {
      if ('${doctor.name} ${doctor.specialization} ${doctor.department} ${doctor.hospitalName}'
          .toLowerCase()
          .contains(query)) {
        results.add(_HomeSearchResult(
          kind: _HomeSearchKind.doctor,
          title: doctor.name,
          subtitle: '${doctor.specialization} · ${doctor.hospitalName}',
          value: doctor,
        ));
      }
    }
    for (final hospital in _homeSearchHospitals) {
      if ('${hospital.name} ${hospital.city} ${hospital.address}'
          .toLowerCase()
          .contains(query)) {
        results.add(_HomeSearchResult(
          kind: _HomeSearchKind.hospital,
          title: hospital.name,
          subtitle: hospital.city,
          value: hospital,
        ));
      }
    }
    for (final speciality in _homeSearchSpecialities) {
      if ('${speciality.name} ${speciality.category} ${speciality.departments.join(' ')}'
          .toLowerCase()
          .contains(query)) {
        results.add(_HomeSearchResult(
          kind: _HomeSearchKind.speciality,
          title: speciality.name,
          subtitle: speciality.category,
          value: speciality,
        ));
      }
    }
    return results.take(8).toList();
  }

  Widget _buildHomeSearchBox(String firstName) {
    final query = _homeSearchController.text.trim();
    final showSuggestions = _homeSearchFocus.hasFocus && query.isNotEmpty;
    final suggestions = _homeSearchResults;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _homeSearchController,
          focusNode: _homeSearchFocus,
          textInputAction: TextInputAction.search,
          onTap: _loadHomeSearchData,
          onChanged: (_) {
            setState(() {});
            _loadHomeSearchData();
          },
          decoration: InputDecoration(
            hintText: 'Hello $firstName, how can we help you today?',
            hintStyle: const TextStyle(
              fontSize: 13,
              color: _kMutedText,
              fontWeight: FontWeight.w500,
            ),
            prefixIcon: const Icon(Icons.search_rounded, color: _kForestGreen),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _homeSearchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
            filled: true,
            fillColor: _kCardBg,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        if (showSuggestions) ...[
          const SizedBox(height: 6),
          Container(
            constraints: const BoxConstraints(maxHeight: 280),
            decoration: BoxDecoration(
              color: _kCardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _kCardBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: _homeSearchLoading && !_homeSearchLoaded
                ? const Padding(
                    padding: EdgeInsets.all(18),
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _kForestGreen,
                      ),
                    ),
                  )
                : suggestions.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'No matching doctors, hospitals, or specialities.',
                          style: TextStyle(color: _kMutedText, fontSize: 12.5),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: suggestions.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final result = suggestions[index];
                          final icon = switch (result.kind) {
                            _HomeSearchKind.doctor => Icons.medical_services_outlined,
                            _HomeSearchKind.hospital => Icons.local_hospital_outlined,
                            _HomeSearchKind.speciality => Icons.healing_outlined,
                          };
                          final type = switch (result.kind) {
                            _HomeSearchKind.doctor => 'Doctor',
                            _HomeSearchKind.hospital => 'Hospital',
                            _HomeSearchKind.speciality => 'Speciality',
                          };
                          return ListTile(
                            dense: true,
                            leading: Icon(icon, color: _kForestGreen, size: 21),
                            title: Text(
                              result.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _kInkText,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              result.subtitle.isEmpty
                                  ? type
                                  : '$type · ${result.subtitle}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _kMutedText,
                                fontSize: 11.5,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.north_west_rounded,
                              size: 16,
                              color: _kMutedText,
                            ),
                            onTap: () => _openHomeSearchResult(result),
                          );
                        },
                      ),
          ),
        ],
      ],
    );
  }

  void _openHomeSearchResult(_HomeSearchResult result) {
    _homeSearchFocus.unfocus();
    _homeSearchController.clear();
    setState(() {});
    switch (result.kind) {
      case _HomeSearchKind.doctor:
        final doctor = result.value as PublicDoctorItem;
        const palette = (bg: Color(0xFFE3F7EF), fg: Color(0xFF00A878));
        Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => DoctorDetailsScreen(
            doctor: DoctorDetailsArgs(
              name: doctor.name,
              specialty: doctor.specialization,
              department: doctor.department,
              qualifications: doctor.qualifications,
              rating: '4.8',
              initials: doctor.name.trim().isEmpty
                  ? 'DR'
                  : doctor.name.trim().split(RegExp(r'\s+')).take(2).map((part) => part[0]).join().toUpperCase(),
              avatarBg: palette.bg,
              avatarFg: palette.fg,
              avatarUrl: doctor.avatarUrl,
              room: doctor.room,
              schedule: doctor.schedule,
              fee: doctor.fee,
            ),
          ),
        ));
        break;
      case _HomeSearchKind.hospital:
        final hospital = result.value as PublicHospitalItem;
        Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: OurDoctorsScreen(
              initialModeIndex: 0,
              initialSearchQuery: hospital.name,
            ),
          ),
        ));
        break;
      case _HomeSearchKind.speciality:
        final speciality = result.value as DiseaseOptionItem;
        Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: OurDoctorsScreen(
              initialModeIndex: 2,
              initialSearchQuery: speciality.name,
            ),
          ),
        ));
        break;
    }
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
    if (!mounted || _isFetchingAppointments) return;
    _isFetchingAppointments = true;
    setState(() {
      _isLoadingAppointments = !_hasLoadedAppointments;
      _appointmentsError = null;
    });

    try {
      final appointments = await PatientService.instance.fetchMyAppointments();
      if (!mounted) return;
      setState(() => _appointments = appointments);
      _checkAndNotifyApproval(appointments);
      _checkAndNotifyEarlyReminder();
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
      _isFetchingAppointments = false;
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
    if (appointment.status.toLowerCase() == 'checked in') return null;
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

  Future<void> _playExpiredSound() async {
    await HapticFeedback.heavyImpact();
    try {
      await _mediaChannel.invokeMethod<bool>('playExpiredAlert');
    } catch (_) {
      await SystemSound.play(SystemSoundType.alert);
    }
  }

  void _checkAndNotifyApproval(List<AppointmentRecord> appointments) {
    AppointmentRecord? newlyApproved;
    AppointmentRecord? newlyExpired;
    for (final appt in appointments) {
      final prev = _previousApprovalStatusById[appt.id];
      if (prev == 'Pending' &&
          appt.queueApprovalStatus == 'Approved' &&
          !_notifiedApprovalIds.contains(appt.id)) {
        newlyApproved = appt;
        _notifiedApprovalIds.add(appt.id);
      }
      if (prev == 'Pending' &&
          appt.queueApprovalStatus == 'Expired' &&
          !_notifiedExpiredIds.contains(appt.id)) {
        newlyExpired = appt;
        _notifiedExpiredIds.add(appt.id);
      }
      final prevStatus = _previousStatusById[appt.id];
      if (prevStatus != null &&
          prevStatus.toLowerCase() != 'checked in' &&
          appt.status.toLowerCase() == 'checked in') {
        _justCheckedInIds.add(appt.id);
      }
      _previousStatusById[appt.id] = appt.status;
      _previousApprovalStatusById[appt.id] = appt.queueApprovalStatus;
    }

    if (newlyApproved != null) {
      final approvedAppt = newlyApproved;
      _playTurnSound();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showQueueApprovedModal(approvedAppt);
        }
      });
    } else if (newlyExpired != null) {
      final expiredAppt = newlyExpired;
      _playExpiredSound();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showQueueExpiredModal(expiredAppt);
        }
      });
    }
  }

  void _showQueueExpiredModal(AppointmentRecord appointment) {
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
                  color: const Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                  border: Border.all(color: _kCrimsonRed, width: 2.5),
                ),
                child: const Icon(
                  Icons.sentiment_very_dissatisfied_rounded,
                  size: 38,
                  color: _kCrimsonRed,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Queue Expired!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: _kCrimsonRed,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                appointment.queueExpiredReason.isNotEmpty
                    ? appointment.queueExpiredReason
                    : 'Your queue ended automatically because it was not approved at reception 15 minutes before your slot.',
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
                    const SizedBox(height: 4),
                    Text(
                      '${appointment.department} · ${appointment.time} · ${appointment.code}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _kCrimsonRed,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _kInkText,
                        side: const BorderSide(color: _kCardBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _openAppointmentBooking();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kForestGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        'Book Again',
                        style: TextStyle(fontWeight: FontWeight.w700),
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

  void _showQueueApprovedModal(AppointmentRecord appointment) {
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
                  color: const Color(0xFFE3F7EF),
                  shape: BoxShape.circle,
                  border: Border.all(color: _kForestGreen, width: 2.5),
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  size: 38,
                  color: _kForestGreen,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Appointment Approved!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: _kInkText,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your queue has been approved at reception and payment is confirmed. You are now in the live queue.',
                textAlign: TextAlign.center,
                style: TextStyle(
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
                    const SizedBox(height: 4),
                    Text(
                      '${appointment.department} · Token ${appointment.code}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _kForestGreen,
                      ),
                    ),
                    if (appointment.queuePosition > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Queue Position: #${appointment.queuePosition}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: _kInkText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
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
                    'OK',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _checkAndNotifyEarlyReminder() {
    final next = _nextAppointment;
    if (next == null) return;
    if (next.queueApprovalStatus != 'Pending' ||
        next.status.toLowerCase() != 'scheduled') {
      return;
    }
    final slotStart = _appointmentStart(next);
    if (slotStart == null) return;
    final deadline = slotStart.subtract(const Duration(minutes: 15));
    final reminderAt = slotStart.subtract(const Duration(minutes: 20));
    final now = DateTime.now();
    if (!now.isBefore(reminderAt) &&
        now.isBefore(deadline) &&
        !_notifiedEarlyReminderIds.contains(next.id)) {
      _notifiedEarlyReminderIds.add(next.id);
      _playTurnSound();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showEarlyArrivalModal(next);
        }
      });
    }
  }

  void _showEarlyArrivalModal(AppointmentRecord appointment) {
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
                  color: const Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFD97706),
                    width: 2.5,
                  ),
                ),
                child: const Icon(
                  Icons.access_alarm_rounded,
                  size: 36,
                  color: Color(0xFFB45309),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Queue Expiring Soon!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: _kInkText,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your 15-minute early reception deadline is in less than 5 minutes! Reach reception now, complete payment, and approve your queue before it expires automatically.',
                textAlign: TextAlign.center,
                style: TextStyle(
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
                    const SizedBox(height: 4),
                    Text(
                      '${appointment.department} · ${appointment.time} · ${appointment.code}',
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
              SizedBox(
                width: double.infinity,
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
                    'OK, On My Way',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _checkAndAlertTurn() {
    final next = _nextAppointment;
    if (next == null) return;
    if (next.queueApprovalStatus == 'Pending' ||
        next.queueApprovalStatus == 'Expired') {
      return;
    }
    if (_notifiedTurnAppointmentIds.contains(next.id)) return;

    final now = DateTime.now();
    final justCheckedIn = _justCheckedInIds.remove(next.id);
    final expectedTurn = _expectedTurn(next);
    final timeJustReached = expectedTurn != null &&
        !now.isBefore(expectedTurn) &&
        now.difference(expectedTurn).inMinutes <= 2;
    final nextInLineFresh = next.queuePosition > 0 &&
        next.patientsAhead == 0 &&
        expectedTurn != null &&
        now.difference(expectedTurn).inMinutes <= 2 &&
        !now.isBefore(expectedTurn.subtract(const Duration(minutes: 2)));

    final isTurnNow = justCheckedIn || timeJustReached || nextInLineFresh;
    if (!isTurnNow) return;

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
                  color: const Color(0xFFE3F7EF),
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

  void _openAppointmentBooking({int modeIndex = 1}) {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: OurDoctorsScreen(initialModeIndex: modeIndex),
            ),
          ),
        )
        .then((_) => _refreshDashboard());
  }

  void _openBookLabTest() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LabTestsScreen(),
      ),
    );
  }

  void _openOrderMedicine() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PatientPrescriptionScreen(),
      ),
    );
  }

  void _showBloodBankSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _kCardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD6CEC0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Color(0xFFFDECEC),
                  child: Icon(Icons.water_drop_rounded, color: _kCrimsonRed),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '24×7 Blood Bank',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: _kInkText,
                        ),
                      ),
                      Text(
                        'Bhuj Enterprises Central Blood Center',
                        style: TextStyle(fontSize: 12.5, color: _kMutedText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _kCreamBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _kCardBorder),
              ),
              child: const Text(
                'Emergency blood availability & donor support:\nHelpline: +91 1800-123-4567\nTiming: Open 24 Hours (Emergency & OPD)',
                style: TextStyle(
                  fontSize: 13,
                  color: _kInkText,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _callAmbulance();
                },
                icon: const Icon(Icons.call_rounded, size: 18),
                label: const Text(
                  'Call Emergency Desk',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kCrimsonRed,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
    final upcomingList = _upcomingAppointments;
    final nextAppointment = _nextAppointment;
    final expectedTurn =
        nextAppointment == null ? null : _expectedTurn(nextAppointment);
    final displayName = profile?.name.trim().isNotEmpty == true
        ? profile!.name.trim()
        : SessionManager.instance.currentUser?.fullName ?? 'Patient';
    final firstName = displayName.split(RegExp(r'\s+')).first;
    final locationLabel =
        SessionManager.instance.currentUser?.hospitalName.trim().isNotEmpty == true
            ? SessionManager.instance.currentUser!.hospitalName.trim()
            : 'Bhuj, Gujarat';

    return ColoredBox(
      color: _kCreamBg,
      child: RefreshIndicator(
        color: _kForestGreen,
        onRefresh: _refreshDashboard,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            // Curved Forest-Green Header
            Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF008F6B), _kForestGreenDark],
                ),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: _kForestGreen.withValues(alpha: 0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Current location',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFFD0E3DA),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              locationLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            tooltip: 'Queue & notifications',
                            onPressed: _showQueueBottomSheet,
                            icon: const Icon(
                              Icons.notifications_none_rounded,
                              color: Colors.white,
                              size: 23,
                            ),
                          ),
                          if (upcomingList.isNotEmpty)
                            Positioned(
                              right: 10,
                              top: 10,
                              child: Container(
                                width: 8.5,
                                height: 8.5,
                                decoration: BoxDecoration(
                                  color: _kCrimsonRed,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _kForestGreenDark,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 4),
                      Material(
                        color: _kCardBg,
                        borderRadius: BorderRadius.circular(24),
                        child: InkWell(
                          onTap: _openConsultDoctor,
                          borderRadius: BorderRadius.circular(24),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.phone_in_talk_outlined,
                                  size: 16,
                                  color: _kForestGreen,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Consult',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: _kForestGreen,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Medi Queue',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.3,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildHomeSearchBox(firstName),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (nextAppointment != null) ...[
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
                    const SizedBox(height: 14),
                  ],

                  // Book Appointment By Card
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    decoration: BoxDecoration(
                      color: _kCardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _kCardBorder),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0B1315).withValues(alpha: 0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Book Appointment By',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _kInkText,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _BookingByTile(
                                icon: Icons.local_hospital_outlined,
                                label: 'Hospital',
                                onTap: () => _openAppointmentBooking(modeIndex: 0),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _BookingByTile(
                                icon: Icons.medical_services_outlined,
                                label: 'Doctor',
                                onTap: () => _openAppointmentBooking(modeIndex: 1),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _BookingByTile(
                                icon: Icons.healing_outlined,
                                label: 'Specialties',
                                onTap: () => _openAppointmentBooking(modeIndex: 2),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Your Appointments Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _kCardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _kCardBorder),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0B1315).withValues(alpha: 0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Your Appointments',
                                style: TextStyle(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w800,
                                  color: _kInkText,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => widget.onSwitchTab(1),
                              borderRadius: BorderRadius.circular(10),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                child: Text(
                                  'View All →',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: _kForestGreen,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Material(
                          color: const Color(0xFFE3F7EF),
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: nextAppointment != null
                                ? _showQueueBottomSheet
                                : () => _openAppointmentBooking(modeIndex: 1),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: _isLoadingAppointments &&
                                      nextAppointment == null
                                  ? const Row(
                                      children: [
                                        SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: _kForestGreen,
                                          ),
                                        ),
                                        SizedBox(width: 10),
                                        Text(
                                          'Checking your appointments...',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: _kMutedText,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    )
                                  : nextAppointment != null
                                      ? Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Text(
                                                  'UPCOMING',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 0.6,
                                                    color: _kForestGreen,
                                                  ),
                                                ),
                                                const Spacer(),
                                                if (nextAppointment.queuePosition >
                                                    0)
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: _kForestGreen,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        10,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      'Queue #${nextAppointment.queuePosition}',
                                                      style: const TextStyle(
                                                        fontSize: 10.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              '${nextAppointment.doctorName} · ${nextAppointment.department}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color: _kInkText,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '${nextAppointment.date} at ${nextAppointment.time} · Token ${nextAppointment.code}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: _kMutedText,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            if (expectedTurn != null) ...[
                                              const SizedBox(height: 6),
                                              Text(
                                                '${_remainingTime(expectedTurn)} (${_expectedTurnLabel(context, expectedTurn)})',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: _kForestGreen,
                                                ),
                                              ),
                                            ],
                                          ],
                                        )
                                      : const Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'NO UPCOMING VISITS',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.6,
                                                color: _kForestGreen,
                                              ),
                                            ),
                                            SizedBox(height: 4),
                                            Text(
                                              'No appointments scheduled yet',
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w800,
                                                color: _kInkText,
                                              ),
                                            ),
                                            SizedBox(height: 2),
                                            Text(
                                              'Tap here to book your next doctor visit',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: _kMutedText,
                                              ),
                                            ),
                                          ],
                                        ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 3 Quick Service Cards
                  Row(
                    children: [
                      Expanded(
                        child: _ServiceQuickTile(
                          icon: Icons.science_outlined,
                          label: 'Book Lab Test',
                          onTap: _openBookLabTest,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ServiceQuickTile(
                          icon: Icons.medication_outlined,
                          label: 'Order Medicine',
                          onTap: _openOrderMedicine,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ServiceQuickTile(
                          icon: Icons.water_drop_outlined,
                          label: 'Blood Bank',
                          onTap: _showBloodBankSheet,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Call Ambulance Compact Banner
                  Material(
                    color: _kCrimsonRed,
                    borderRadius: BorderRadius.circular(18),
                    elevation: 2,
                    shadowColor: _kCrimsonRed.withValues(alpha: 0.25),
                    child: InkWell(
                      onTap: _callAmbulance,
                      borderRadius: BorderRadius.circular(18),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.local_shipping_rounded,
                                color: _kCrimsonRed,
                                size: 23,
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Call Ambulance',
                                    style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Emergency help · 24×7',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFFFFE4E2),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.call_rounded,
                              color: Colors.white,
                              size: 22,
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
    );
  }
}

class _BookingByTile extends StatelessWidget {
  const _BookingByTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFE3F7EF),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 82,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: _kForestGreen),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _kInkText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceQuickTile extends StatelessWidget {
  const _ServiceQuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _kCardBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 92,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kCardBorder),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0B1315).withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 26, color: _kForestGreen),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _kInkText,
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
            color: const Color(0xFF0B1315).withValues(alpha: 0.06),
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
                        color: Color(0xFFE3F7EF),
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
            color: const Color(0xFF0B1315).withValues(alpha: 0.06),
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

enum _HomeSearchKind { doctor, hospital, speciality }

class _HomeSearchResult {
  const _HomeSearchResult({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final _HomeSearchKind kind;
  final String title;
  final String subtitle;
  final Object value;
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

  bool get _isPendingApproval =>
      appointment.queueApprovalStatus == 'Pending' &&
      appointment.status.toLowerCase() != 'checked in';

  bool get _isTimeReached =>
      !_isPendingApproval &&
      expectedTurn != null &&
      !DateTime.now().isBefore(expectedTurn!);

  int get _currentStep {
    if (_isPendingApproval) return 0; // Booked, waiting for reception approval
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
    if (_isPendingApproval) {
      return 'Pending Reception Approval';
    }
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
            color: const Color(0xFF0B1315).withValues(alpha: 0.07),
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
                          color: const Color(0xFFE3F7EF),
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

                if (_isPendingApproval) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFCD34D)),
                    ),
                    child: Text(
                      'Reach reception 15 min early & complete payment (₹${appointment.amount > 0 ? appointment.amount : 'OPD fee'}) so reception approves your queue. Unapproved queues end automatically 15 min before slot.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF92400E),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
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
