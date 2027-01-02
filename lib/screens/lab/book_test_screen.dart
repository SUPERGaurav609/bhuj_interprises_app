import 'package:flutter/material.dart';
import '../../services/lab_service.dart';
import 'lab_tests_screen.dart';

class BookTestScreen extends StatefulWidget {
  final LabTestItem test;

  const BookTestScreen({super.key, required this.test});

  @override
  State<BookTestScreen> createState() => _BookTestScreenState();
}

class _BookTestScreenState extends State<BookTestScreen> {
  final _patientCtrl = TextEditingController();
  final _doctorCtrl = TextEditingController();
  late DateTime _selectedDate;
  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 30);
  String _priority = 'Normal';
  List<String> _patientSuggestions = [];
  List<String> _doctorSuggestions = [];
  bool _submitting = false;

  static const List<String> _timeSlots = [
    '09:00 AM',
    '09:30 AM',
    '10:00 AM',
    '10:30 AM',
    '11:00 AM',
    '04:00 PM',
  ];

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    try {
      final results = await Future.wait([
        LabService.instance.fetchPatientNames(),
        LabService.instance.fetchDoctorNames(),
      ]);
      if (!mounted) return;
      setState(() {
        _patientSuggestions = results[0];
        _doctorSuggestions = results[1];
        if (_patientCtrl.text.isEmpty && _patientSuggestions.isNotEmpty) {
          _patientCtrl.text = _patientSuggestions.first;
        }
        if (_doctorCtrl.text.isEmpty && _doctorSuggestions.isNotEmpty) {
          _doctorCtrl.text = _doctorSuggestions.first;
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _patientCtrl.dispose();
    _doctorCtrl.dispose();
    super.dispose();
  }

  String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _formatTime(TimeOfDay t) {
    final h12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '${h12.toString().padLeft(2, '0')}:$m $p';
  }

  String _weekdayShort(DateTime d) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[d.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final test = widget.test;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F5),
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTestSummaryCard(test),
                  const SizedBox(height: 18),
                  const Text(
                    'Patient & Doctor Details',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _patientCtrl,
                    decoration: InputDecoration(
                      labelText: 'Patient Name *',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  if (_patientSuggestions.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 32,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _patientSuggestions.take(6).length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (_, idx) {
                          final name = _patientSuggestions[idx];
                          return ActionChip(
                            label: Text(name, style: const TextStyle(fontSize: 11.5)),
                            onPressed: () => setState(() => _patientCtrl.text = name),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: _doctorCtrl,
                    decoration: InputDecoration(
                      labelText: 'Referring Doctor *',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  if (_doctorSuggestions.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 32,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _doctorSuggestions.take(6).length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (_, idx) {
                          final name = _doctorSuggestions[idx];
                          return ActionChip(
                            label: Text(name, style: const TextStyle(fontSize: 11.5)),
                            onPressed: () => setState(() => _doctorCtrl.text = name),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: ['Normal', 'Urgent', 'Stat'].map((p) {
                      final sel = _priority == p;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: p == 'Stat' ? 0 : 8),
                          child: ChoiceChip(
                            label: Center(child: Text(p)),
                            selected: sel,
                            selectedColor: const Color(0xFF009B70),
                            labelStyle: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: sel ? Colors.white : const Color(0xFF0B1315),
                            ),
                            onSelected: (_) => setState(() => _priority = p),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Select Date',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0B1315),
                        ),
                      ),
                      Text(
                        _isoDate(_selectedDate),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF009B70),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildDateSelector(),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Select Time Slot',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0B1315),
                        ),
                      ),
                      Text(
                        _formatTime(_selectedTime),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF009B70),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildTimeSlotGrid(),
                  const SizedBox(height: 24),
                  _buildConfirmButton(context, test),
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
            right: -18,
            top: 4,
            child: Icon(
              Icons.hexagon_outlined,
              size: 88,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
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
                    'Book Test',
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

  Widget _buildTestSummaryCard(LabTestItem test) {
    return Container(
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
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: test.iconBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(test.icon, color: test.iconColor, size: 34),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${test.title}\n${test.subtitle}',
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0B1315),
                          height: 1.22,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        test.description,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF5C6D70),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F9F7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  test.price,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0B1315),
                  ),
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      size: 18,
                      color: Color(0xFF42625A),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      test.duration,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF5C6D70),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateSelector() {
    final now = DateTime.now();
    final quickDates = List.generate(4, (i) => DateTime(now.year, now.month, now.day + i));
    final selectedIso = _isoDate(_selectedDate);
    final isCustom = !quickDates.any((d) => _isoDate(d) == selectedIso);

    return Row(
      children: [
        ...quickDates.map((d) {
          final isSelected = _isoDate(d) == selectedIso;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _selectedDate = d),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF009B70) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF009B70)
                          : const Color(0xFFE4EFEC),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _weekdayShort(d),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? const Color(0xFFE2FFF6)
                              : const Color(0xFF66807A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d.day.toString().padLeft(2, '0'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF0B1315),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        Expanded(
          child: GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(now.year, now.month, now.day),
                lastDate: now.add(const Duration(days: 90)),
              );
              if (picked != null && mounted) {
                setState(() => _selectedDate = picked);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isCustom ? const Color(0xFF009B70) : const Color(0xFFE3F7EF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF009B70)),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    size: 16,
                    color: isCustom ? Colors.white : const Color(0xFF009B70),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isCustom
                        ? '${_selectedDate.day}/${_selectedDate.month}'
                        : 'Pick',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isCustom ? Colors.white : const Color(0xFF009B70),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeSlotGrid() {
    final currentFormatted = _formatTime(_selectedTime);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4EFEC)),
      ),
      child: Column(
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ..._timeSlots.map((slot) {
                final isSelected = currentFormatted == slot;
                return ChoiceChip(
                  label: Text(slot),
                  selected: isSelected,
                  selectedColor: const Color(0xFF009B70),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : const Color(0xFF0B1315),
                  ),
                  onSelected: (_) {
                    final parts = slot.split(RegExp(r'[:\s]'));
                    int h = int.parse(parts[0]);
                    final m = int.parse(parts[1]);
                    if (parts[2] == 'PM' && h != 12) h += 12;
                    if (parts[2] == 'AM' && h == 12) h = 0;
                    setState(() => _selectedTime = TimeOfDay(hour: h, minute: m));
                  },
                );
              }),
              ActionChip(
                avatar: const Icon(
                  Icons.access_time_rounded,
                  size: 16,
                  color: Color(0xFF009B70),
                ),
                label: const Text(
                  'Custom Time',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF009B70),
                  ),
                ),
                backgroundColor: const Color(0xFFE3F7EF),
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: _selectedTime,
                  );
                  if (picked != null && mounted) {
                    setState(() => _selectedTime = picked);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmButton(BuildContext context, LabTestItem test) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _submitting ? null : () => _submitBooking(context, test),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF009B70),
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: const Color(0x40009B72),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
        child: Text(
          _submitting ? 'Creating Order...' : 'Confirm Booking',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  Future<void> _submitBooking(BuildContext context, LabTestItem test) async {
    final patientName = _patientCtrl.text.trim();
    final doctorName = _doctorCtrl.text.trim();
    if (patientName.isEmpty || doctorName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter patient name and referring doctor'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final created = await LabService.instance.createTestOrder(
        patientName: patientName,
        testName: test.title,
        doctorName: doctorName,
        orderDate: _isoDate(_selectedDate),
        priority: _priority,
        status: 'Requested',
      );
      if (!context.mounted) return;
      setState(() => _submitting = false);
      _showBookingConfirmedDialog(context, test, created);
    } catch (e) {
      if (!context.mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  void _showBookingConfirmedDialog(
    BuildContext context,
    LabTestItem test,
    LabTestOrderModel created,
  ) {
    final selectedSlot = _formatTime(_selectedTime);

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: const BoxDecoration(
                color: Color(0xFFE3F7EF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF009B70),
                size: 38,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Test Order Created!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0B1315),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${test.title} ${test.subtitle}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF00A878),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F9F7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Order: ${created.orderCode}\nPatient: ${created.patientName}\n${created.orderDate} • $selectedSlot\nAmount: ${test.price}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF5C6D70),
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(dialogCtx).pop();
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF009B70),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Done',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
