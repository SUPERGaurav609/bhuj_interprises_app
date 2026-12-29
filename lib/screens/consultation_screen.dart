import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/session/session_manager.dart';
import '../services/doctor_service.dart';
import 'patient_details_screen.dart';
import 'prescription_screen.dart';

class ConsultationScreen extends StatefulWidget {
  const ConsultationScreen({
    super.key,
    required this.patient,
  });

  final PatientDetailsArgs patient;

  @override
  State<ConsultationScreen> createState() => _ConsultationScreenState();
}

class _ConsultationScreenState extends State<ConsultationScreen> {
  late final TextEditingController _complaintController;
  final _symptomsController = TextEditingController();
  final _diagnosisController = TextEditingController();
  final _adviceController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _complaintController = TextEditingController(
      text: widget.patient.reason.isNotEmpty
          ? '${widget.patient.reason} for 3 days'
          : 'Fever and cough for 3 days',
    );
  }

  @override
  void dispose() {
    _complaintController.dispose();
    _symptomsController.dispose();
    _diagnosisController.dispose();
    _adviceController.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 14,
        color: Color(0xFF809593),
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD9E4E2), width: 1.1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF0B3B2B), width: 1.5),
      ),
    );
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
            padding: const EdgeInsets.fromLTRB(8, 10, 16, 8),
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
                    'Consultation',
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

          // Form Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Patient Summary Card
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF4E6),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFEDE4D3)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: p.avatarBg,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFD0ECE4),
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            p.initials,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: p.avatarFg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.patientName,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F291E),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                p.patientId,
                                style: const TextStyle(
                                  fontSize: 13.5,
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
                  const SizedBox(height: 20),

                  const _FieldLabel('Chief Complaint'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _complaintController,
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: Color(0xFF1E293B),
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _fieldDecoration('Enter chief complaint'),
                  ),
                  const SizedBox(height: 18),

                  const _FieldLabel('Symptoms'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _symptomsController,
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: Color(0xFF1E293B),
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _fieldDecoration('Enter symptoms'),
                  ),
                  const SizedBox(height: 18),

                  const _FieldLabel('Diagnosis'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _diagnosisController,
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: Color(0xFF1E293B),
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _fieldDecoration('Enter diagnosis'),
                  ),
                  const SizedBox(height: 18),

                  const _FieldLabel('Advice / Treatment'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _adviceController,
                    maxLines: 3,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.4,
                      color: Color(0xFF1E293B),
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _fieldDecoration('Enter advice or treatment plan'),
                  ),
                ],
              ),
            ),
          ),

          // Save Consultation Button
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSaving
                    ? null
                    : () async {
                        final diagnosis = _diagnosisController.text.trim();
                        if (diagnosis.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please enter diagnosis'),
                              backgroundColor: Color(0xFFEF4444),
                            ),
                          );
                          return;
                        }
                        setState(() => _isSaving = true);
                        final user = SessionManager.instance.currentUser;
                        final doctorName =
                            (user?.fullName.trim().isNotEmpty == true)
                                ? user!.fullName.trim()
                                : 'Doctor';
                        final department = p.department.trim().isNotEmpty
                            ? p.department.trim()
                            : ((user?.department.trim().isNotEmpty == true)
                                ? user!.department.trim()
                                : 'General');
                        final notes = [
                          if (_complaintController.text.trim().isNotEmpty)
                            'Complaint: ${_complaintController.text.trim()}',
                          if (_symptomsController.text.trim().isNotEmpty)
                            'Symptoms: ${_symptomsController.text.trim()}',
                          if (_adviceController.text.trim().isNotEmpty)
                            'Advice: ${_adviceController.text.trim()}',
                        ].join(' | ');
                        try {
                          await DoctorService.instance.createConsultation(
                            patientName: p.patientName.trim(),
                            doctorName: doctorName,
                            department: department,
                            diagnosis: diagnosis,
                            vitals: 'Recorded in OPD',
                            notes: notes,
                          );
                          if (p.appointmentId != null &&
                              p.appointmentId!.isNotEmpty) {
                            await DoctorService.instance.updateAppointment(
                              p.appointmentId!,
                              {
                                'patientName': p.patientName.trim(),
                                'doctorName': doctorName,
                                'department': department,
                                'status': 'Completed',
                              },
                            );
                          }
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Consultation saved successfully'),
                              backgroundColor: Color(0xFF0B3B2B),
                            ),
                          );
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PrescriptionScreen(patient: p),
                            ),
                          );
                        } on ApiException catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(e.message),
                              backgroundColor: const Color(0xFFEF4444),
                            ),
                          );
                        } finally {
                          if (mounted) setState(() => _isSaving = false);
                        }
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
                child: _isSaving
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
                        'Save Consultation',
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: Color(0xFF0F291E),
      ),
    );
  }
}
