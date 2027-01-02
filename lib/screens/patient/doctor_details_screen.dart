import 'package:flutter/material.dart';
import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../../services/patient_service.dart';

class DoctorDetailsArgs {
  const DoctorDetailsArgs({
    required this.name,
    required this.specialty,
    required this.department,
    required this.qualifications,
    required this.rating,
    required this.initials,
    required this.avatarBg,
    required this.avatarFg,
    this.avatarUrl = '',
    this.room = '101',
    this.schedule = 'Mon-Sat, 10-2 PM',
    this.fee = 500,
    this.experience = '8+ Years Exp.',
    this.reviews = '2.5k Reviews',
    this.about =
        'Experienced specialist with expertise in preventive and curative care, dedicated to patient-first clinical excellence.',
  });

  final String name;
  final String specialty;
  final String department;
  final String qualifications;
  final String rating;
  final String initials;
  final Color avatarBg;
  final Color avatarFg;
  final String avatarUrl;
  final String room;
  final String schedule;
  final int fee;
  final String experience;
  final String reviews;
  final String about;
}

class DoctorDetailsScreen extends StatelessWidget {
  const DoctorDetailsScreen({
    super.key,
    required this.doctor,
  });

  final DoctorDetailsArgs doctor;

  String _formatDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  String _formatTimeOfDay(TimeOfDay t) {
    final hour12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final h = hour12.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $period';
  }

  DateTime? _parseSlotDateTime(String dateStr, String slotStr) {
    final date = DateTime.tryParse(dateStr.trim());
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$',
      caseSensitive: false,
    ).firstMatch(slotStr.trim());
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

  bool _isSlotBookable(String dateStr, String slotStr) {
    final slotStart = _parseSlotDateTime(dateStr, slotStr);
    if (slotStart == null) return false;
    return slotStart.isAfter(DateTime.now().add(const Duration(minutes: 15)));
  }

  String _firstBookableSlot(String dateStr, List<String> slots) {
    for (final s in slots) {
      if (_isSlotBookable(dateStr, s)) return s;
    }
    final suggested = DateTime.now().add(const Duration(minutes: 20));
    return _formatTimeOfDay(TimeOfDay.fromDateTime(suggested));
  }

  void _openBookAppointmentSheet(BuildContext context) {
    final now = DateTime.now();
    final quickDates = List.generate(3, (i) {
      final d = now.add(Duration(days: i));
      return _formatDate(d);
    });
    final defaultSlots = <String>[
      '09:30 AM',
      '10:00 AM',
      '10:30 AM',
      '11:00 AM',
      '04:00 PM',
      '05:00 PM',
    ];
    DateTime pickedDateTime = now;
    String selectedDate = quickDates.first;
    String selectedSlot = _firstBookableSlot(selectedDate, defaultSlots);
    final minAllowedTime = now.add(const Duration(minutes: 20));
    TimeOfDay pickedTime = TimeOfDay.fromDateTime(minAllowedTime);
    String? slotError;
    bool isBooking = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final isCustomDate = !quickDates.contains(selectedDate);
            final isCustomTime = !defaultSlots.contains(selectedSlot);
            final isSelectedSlotValid =
                _isSlotBookable(selectedDate, selectedSlot);

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE4EFEC),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Book Appointment · ${doctor.name}',
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${doctor.department} · Room ${doctor.room} · Fee ₹${doctor.fee}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF5C6D70),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Select Date',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B1315),
                        ),
                      ),
                      Text(
                        selectedDate,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF00A878),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (int idx = 0; idx < quickDates.length; idx++) ...[
                          ChoiceChip(
                            label: Text(
                              idx == 0
                                  ? 'Today (${quickDates[idx]})'
                                  : idx == 1
                                      ? 'Tomorrow'
                                      : quickDates[idx],
                            ),
                            selected: selectedDate == quickDates[idx],
                            selectedColor: const Color(0xFF00A878),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selectedDate == quickDates[idx]
                                  ? Colors.white
                                  : const Color(0xFF1E293B),
                            ),
                            onSelected: (_) => setModalState(() {
                              selectedDate = quickDates[idx];
                              pickedDateTime = now.add(Duration(days: idx));
                              slotError = null;
                              if (!_isSlotBookable(selectedDate, selectedSlot)) {
                                selectedSlot = _firstBookableSlot(
                                  selectedDate,
                                  defaultSlots,
                                );
                              }
                            }),
                          ),
                          const SizedBox(width: 8),
                        ],
                        ActionChip(
                          avatar: Icon(
                            Icons.calendar_month_rounded,
                            size: 16,
                            color: isCustomDate
                                ? Colors.white
                                : const Color(0xFF00A878),
                          ),
                          label: Text(
                            isCustomDate ? selectedDate : 'Calendar',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isCustomDate
                                  ? Colors.white
                                  : const Color(0xFF00A878),
                            ),
                          ),
                          backgroundColor: isCustomDate
                              ? const Color(0xFF00A878)
                              : const Color(0xFFE3F7EF),
                          side: const BorderSide(color: Color(0xFF00A878)),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: pickedDateTime,
                              firstDate: DateTime(now.year, now.month, now.day),
                              lastDate: now.add(const Duration(days: 90)),
                              builder: (pickerCtx, child) => Theme(
                                data: Theme.of(pickerCtx).copyWith(
                                  colorScheme: const ColorScheme.light(
                                    primary: Color(0xFF00A878),
                                    onPrimary: Colors.white,
                                    onSurface: Color(0xFF0B1315),
                                  ),
                                ),
                                child: child!,
                              ),
                            );
                            if (picked != null) {
                              setModalState(() {
                                pickedDateTime = picked;
                                selectedDate = _formatDate(picked);
                                slotError = null;
                                if (!_isSlotBookable(selectedDate, selectedSlot)) {
                                  selectedSlot = _firstBookableSlot(
                                    selectedDate,
                                    defaultSlots,
                                  );
                                }
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Select Time',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B1315),
                        ),
                      ),
                      Text(
                        selectedSlot,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isSelectedSlotValid
                              ? const Color(0xFF00A878)
                              : const Color(0xFFDC2626),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...defaultSlots.map((slot) {
                        final bookable = _isSlotBookable(selectedDate, slot);
                        final selected = selectedSlot == slot && bookable;
                        return ChoiceChip(
                          label: Text(slot),
                          selected: selected,
                          selectedColor: const Color(0xFF00A878),
                          disabledColor: const Color(0xFFF1F5F9),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: !bookable
                                ? const Color(0xFF94A3B8)
                                : selected
                                    ? Colors.white
                                    : const Color(0xFF1E293B),
                          ),
                          onSelected: bookable
                              ? (_) => setModalState(() {
                                  selectedSlot = slot;
                                  slotError = null;
                                })
                              : null,
                        );
                      }),
                      ActionChip(
                        avatar: Icon(
                          Icons.access_time_rounded,
                          size: 16,
                          color: isCustomTime
                              ? Colors.white
                              : const Color(0xFF00A878),
                        ),
                        label: Text(
                          isCustomTime ? selectedSlot : 'Pick Time',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isCustomTime
                                ? Colors.white
                                : const Color(0xFF00A878),
                          ),
                        ),
                        backgroundColor: isCustomTime
                            ? (isSelectedSlotValid
                                ? const Color(0xFF00A878)
                                : const Color(0xFFDC2626))
                            : const Color(0xFFE3F7EF),
                        side: BorderSide(
                          color: isCustomTime && !isSelectedSlotValid
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF00A878),
                        ),
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: ctx,
                            initialTime: pickedTime,
                            builder: (pickerCtx, child) => Theme(
                              data: Theme.of(pickerCtx).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: Color(0xFF00A878),
                                  onPrimary: Colors.white,
                                  onSurface: Color(0xFF0B1315),
                                ),
                              ),
                              child: child!,
                            ),
                          );
                          if (picked != null) {
                            final candidate = _formatTimeOfDay(picked);
                            final valid = _isSlotBookable(
                              selectedDate,
                              candidate,
                            );
                            setModalState(() {
                              pickedTime = picked;
                              selectedSlot = candidate;
                              slotError = valid
                                  ? null
                                  : 'Selected time ($candidate) is too soon. Pick a time at least 15 minutes from now.';
                            });
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelectedSlotValid
                          ? const Color(0xFFE3F7EF)
                          : const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelectedSlotValid
                            ? const Color(0xFF00A878).withValues(alpha: 0.25)
                            : const Color(0xFFDC2626).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSelectedSlotValid
                              ? Icons.check_circle_rounded
                              : Icons.error_rounded,
                          size: 16,
                          color: isSelectedSlotValid
                              ? const Color(0xFF00A878)
                              : const Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            slotError ??
                                (isSelectedSlotValid
                                    ? 'Valid slot ($selectedSlot) — reach reception 15 min early for approval.'
                                    : 'Selected time ($selectedSlot) is too soon. Pick a time at least 15 minutes from now.'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isSelectedSlotValid
                                  ? const Color(0xFF00A878)
                                  : const Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: isBooking || !isSelectedSlotValid
                          ? null
                          : () async {
                              if (!_isSlotBookable(selectedDate, selectedSlot)) {
                                setModalState(() {
                                  slotError =
                                      'Selected time ($selectedSlot) is too soon. Pick a time at least 15 minutes from now.';
                                });
                                return;
                              }
                              setModalState(() {
                                isBooking = true;
                                slotError = null;
                              });
                              try {
                                final appt = await PatientService.instance
                                    .bookAppointment(
                                  doctorName: doctor.name,
                                  department: doctor.department,
                                  date: selectedDate,
                                  time: selectedSlot,
                                );
                                if (!sheetCtx.mounted) return;
                                Navigator.of(sheetCtx).pop();
                                if (!context.mounted) return;
                                final slotStart = _parseSlotDateTime(
                                  selectedDate,
                                  selectedSlot,
                                );
                                final arrivalTime = slotStart != null
                                    ? _formatTimeOfDay(
                                        TimeOfDay.fromDateTime(
                                          slotStart.subtract(
                                            const Duration(minutes: 15),
                                          ),
                                        ),
                                      )
                                    : '15 min before $selectedSlot';
                                await showDialog<void>(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (dialogCtx) => Dialog(
                                    backgroundColor: const Color(0xFFFFFFFF),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        22,
                                        24,
                                        22,
                                        20,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 68,
                                            height: 68,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE3F7EF),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: const Color(0xFF00A878),
                                                width: 2.5,
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.event_available_rounded,
                                              size: 34,
                                              color: Color(0xFF00A878),
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          const Text(
                                            'Appointment Booked!',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFF0B1315),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            '${doctor.name} · ${appt.code}',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF00A878),
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(14),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF0F7F5),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                color: const Color(0xFFE4EFEC),
                                              ),
                                            ),
                                            child: Column(
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    const Text(
                                                      'Reach Reception By',
                                                      style: TextStyle(
                                                        fontSize: 12.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: Color(
                                                          0xFF5C6D70,
                                                        ),
                                                      ),
                                                    ),
                                                    Text(
                                                      arrivalTime,
                                                      style: const TextStyle(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: Color(
                                                          0xFFC8261D,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    const Text(
                                                      'Doctor Meeting Time',
                                                      style: TextStyle(
                                                        fontSize: 12.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: Color(
                                                          0xFF5C6D70,
                                                        ),
                                                      ),
                                                    ),
                                                    Text(
                                                      '$selectedDate · $selectedSlot',
                                                      style: const TextStyle(
                                                        fontSize: 13.5,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: Color(
                                                          0xFF00A878,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          const Text(
                                            'Please reach reception at least 15 minutes early, complete payment, and get your queue approved—otherwise your queue will end automatically.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF5C6D70),
                                              height: 1.4,
                                            ),
                                          ),
                                          const SizedBox(height: 18),
                                          SizedBox(
                                            width: double.infinity,
                                            height: 46,
                                            child: ElevatedButton(
                                              onPressed: () => Navigator.of(
                                                dialogCtx,
                                              ).pop(),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(
                                                  0xFF00A878,
                                                ),
                                                foregroundColor: Colors.white,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                ),
                                              ),
                                              child: const Text(
                                                'OK, Got It',
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                                if (!context.mounted) return;
                                Navigator.of(context).popUntil(
                                  (route) => route.isFirst,
                                );
                              } on ApiException catch (e) {
                                setModalState(() => isBooking = false);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(e.message),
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
                      child: isBooking
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.3,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text(
                              'Confirm Appointment',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F5),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Top Wave Background + Overlapping Doctor Avatar
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.bottomCenter,
                    children: [
                      SizedBox(
                        height: 205,
                        width: double.infinity,
                        child: Image.asset(
                          'assets/images/doctor_details_bg.jpg',
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 8,
                        child: IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 21,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -10,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 118,
                              height: 118,
                              decoration: BoxDecoration(
                                color: doctor.avatarBg,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF00A878)
                                        .withValues(alpha: 0.14),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              alignment: Alignment.center,
                              child: Builder(
                                builder: (context) {
                                  final resolvedAvatar =
                                      ApiConfig.resolveMediaUrl(
                                        doctor.avatarUrl,
                                      );
                                  if (resolvedAvatar.isEmpty) {
                                    return Text(
                                      doctor.initials,
                                      style: TextStyle(
                                        fontSize: 34,
                                        fontWeight: FontWeight.w800,
                                        color: doctor.avatarFg,
                                      ),
                                    );
                                  }
                                  return ClipOval(
                                    child: Image.network(
                                      resolvedAvatar,
                                      width: 110,
                                      height: 110,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) => Text(
                                            doctor.initials,
                                            style: TextStyle(
                                              fontSize: 34,
                                              fontWeight: FontWeight.w800,
                                              color: doctor.avatarFg,
                                            ),
                                          ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            Positioned(
                              right: 2,
                              bottom: 4,
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF00A878),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2.5,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Doctor Name + Verified Badge
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                doctor.name,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0B1315),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.verified_rounded,
                              size: 20,
                              color: Color(0xFF2563EB),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          doctor.specialty,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF334155),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          doctor.qualifications,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF5C6D70),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Rating & Experience Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 18,
                              color: Color(0xFFF59E0B),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              doctor.rating,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0B1315),
                              ),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '(${doctor.reviews})',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF475569),
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Icon(
                              Icons.workspace_premium_rounded,
                              size: 18,
                              color: Color(0xFF00A878),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              doctor.experience,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0B1315),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // 3-Column Stats Row
                        Row(
                          children: const [
                            Expanded(
                              child: _DoctorStatCard(
                                value: '500+',
                                label: 'Patients',
                              ),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: _DoctorStatCard(
                                value: '98%',
                                label: 'Success Rate',
                              ),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: _DoctorStatCard(
                                value: '10+',
                                label: 'Awards',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // About Doctor Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE4EFEC)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: const [
                                  Text(
                                    'About Doctor',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0B1315),
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                    color: Color(0xFF64748B),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                doctor.about,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Consultation Fee Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 15,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE4EFEC)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Consultation Fee',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0B1315),
                                ),
                              ),
                              Text(
                                '₹${doctor.fee}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0B1315),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Book Appointment CTA
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () => _openBookAppointmentSheet(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00A878),
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shadowColor: const Color(0xFF00A878).withValues(alpha: 0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                child: const Text(
                  'Book Appointment',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoctorStatCard extends StatelessWidget {
  const _DoctorStatCard({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4EFEC)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00A878).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0A5C52),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}
