import 'package:flutter/material.dart';
import '../core/config/api_config.dart';
import '../services/doctor_service.dart';
import 'consultation_screen.dart';

class PatientDetailsArgs {
  const PatientDetailsArgs({
    this.appointmentId,
    required this.patientName,
    required this.patientId,
    required this.age,
    required this.gender,
    required this.phone,
    required this.department,
    required this.appointmentTime,
    required this.reason,
    required this.initials,
    this.avatarUrl = '',
    required this.avatarBg,
    required this.avatarFg,
  });

  final String? appointmentId;
  final String patientName;
  final String patientId;
  final int age;
  final String gender;
  final String phone;
  final String department;
  final String appointmentTime;
  final String reason;
  final String initials;
  final String avatarUrl;
  final Color avatarBg;
  final Color avatarFg;
}

class PatientDetailsScreen extends StatefulWidget {
  const PatientDetailsScreen({
    super.key,
    required this.patient,
  });

  final PatientDetailsArgs patient;

  @override
  State<PatientDetailsScreen> createState() => _PatientDetailsScreenState();
}

class _PatientDetailsScreenState extends State<PatientDetailsScreen> {
  int _selectedTab = 0; // 0: Details, 1: History
  bool _loadingHistory = true;
  List<_VisitRecord> _visitHistory = const [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final list = await DoctorService.instance.fetchConsultations(
        patientName: widget.patient.patientName,
      );
      if (!mounted) return;
      setState(() {
        _visitHistory = list
            .map(
              (c) => _VisitRecord(
                date: c.date,
                department: c.department,
                diagnosis: c.diagnosis,
                notes: c.notes.isNotEmpty ? c.notes : c.status,
              ),
            )
            .toList();
        _loadingHistory = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingHistory = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Top Header
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 16, 6),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 20,
                    color: Color(0xFF0F291E),
                  ),
                ),
                const Expanded(
                  child: Text(
                    'Patient Details',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F291E),
                    ),
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),

          // Scrollable Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Avatar with Edit Pencil Badge
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          color: p.avatarBg,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFCDE7E0),
                            width: 3,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        alignment: Alignment.center,
                        child: () {
                          final resolved =
                              ApiConfig.resolveMediaUrl(p.avatarUrl);
                          if (resolved.isNotEmpty) {
                            return Image.network(
                              resolved,
                              width: 108,
                              height: 108,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Text(
                                p.initials,
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  color: p.avatarFg,
                                ),
                              ),
                            );
                          }
                          return Text(
                            p.initials,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: p.avatarFg,
                            ),
                          );
                        }(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Patient Name & Demographic
                  Text(
                    p.patientName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F291E),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Age: ${p.age}  |  ${p.gender}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.phone_in_talk_rounded,
                        size: 16,
                        color: Color(0xFF0B3B2B),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        p.phone,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Details / History Tabs
                  Row(
                    children: [
                      Expanded(
                        child: _SegmentTab(
                          label: 'Details',
                          selected: _selectedTab == 0,
                          onTap: () => setState(() => _selectedTab = 0),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SegmentTab(
                          label: 'History',
                          selected: _selectedTab == 1,
                          onTap: () => setState(() => _selectedTab = 1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Tab Body
                  if (_selectedTab == 0) ...[
                    _InfoRow(
                      icon: Icons.person_rounded,
                      label: 'Patient ID',
                      value: p.patientId,
                    ),
                    const SizedBox(height: 18),
                    _InfoRow(
                      icon: Icons.medical_services_rounded,
                      label: 'Department',
                      value: p.department,
                    ),
                    const SizedBox(height: 18),
                    _InfoRow(
                      icon: Icons.event_available_rounded,
                      label: 'Appointment',
                      value: p.appointmentTime,
                    ),
                    const SizedBox(height: 18),
                    _InfoRow(
                      icon: Icons.assignment_outlined,
                      label: 'Reason / Symptoms',
                      value: p.reason,
                    ),
                  ] else ...[
                    if (_loadingHistory)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF0B3B2B),
                          ),
                        ),
                      )
                    else if (_visitHistory.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            'No previous consultation history found.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF5C6D70),
                            ),
                          ),
                        ),
                      )
                    else
                      for (var i = 0; i < _visitHistory.length; i++) ...[
                        _HistoryCard(record: _visitHistory[i]),
                        if (i != _visitHistory.length - 1)
                          const SizedBox(height: 12),
                      ],
                  ],
                ],
              ),
            ),
          ),

          // Bottom Start Consultation Button
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ConsultationScreen(patient: p),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0B3B2B),
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shadowColor: const Color(0xFF0B3B2B).withValues(alpha: 0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Start Consultation',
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

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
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
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: selected ? Colors.white : const Color(0xFFF1F6F5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? const Color(0xFFD6E5E1)
                : const Color(0xFFE7F0EE),
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF0B3B2B).withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: selected
                    ? const Color(0xFF0B3B2B)
                    : const Color(0xFF1E293B),
              ),
            ),
            if (selected)
              Positioned(
                bottom: 0,
                left: 20,
                right: 20,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B3B2B),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFEBF7F3),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            icon,
            size: 21,
            color: const Color(0xFF0B3B2B),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F291E),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.record});

  final _VisitRecord record;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEDE4D3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                record.diagnosis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F291E),
                ),
              ),
              Text(
                record.date,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0B3B2B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            record.department,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            record.notes,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF5C6D70),
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitRecord {
  const _VisitRecord({
    required this.date,
    required this.department,
    required this.diagnosis,
    required this.notes,
  });

  final String date;
  final String department;
  final String diagnosis;
  final String notes;
}
