import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/patient_service.dart';

class PatientPrescriptionScreen extends StatefulWidget {
  const PatientPrescriptionScreen({
    super.key,
    this.initialPrescription,
    this.filterDoctorName,
    this.filterDate,
  });

  final PatientPrescriptionItem? initialPrescription;
  final String? filterDoctorName;
  final String? filterDate;

  @override
  State<PatientPrescriptionScreen> createState() =>
      _PatientPrescriptionScreenState();
}

class _PatientPrescriptionScreenState extends State<PatientPrescriptionScreen> {
  List<PatientPrescriptionItem> _prescriptions = [];
  int _selectedIndex = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialPrescription != null) {
      _prescriptions = [widget.initialPrescription!];
      _loading = false;
    } else {
      _loadPrescriptions();
    }
  }

  Future<void> _loadPrescriptions() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await PatientService.instance.fetchMyPrescriptions();
      int initialIndex = 0;
      if (widget.filterDoctorName != null && list.isNotEmpty) {
        final docTarget = widget.filterDoctorName!.trim().toLowerCase();
        final matchIdx = list.indexWhere(
          (p) => p.doctorName.trim().toLowerCase() == docTarget,
        );
        if (matchIdx != -1) initialIndex = matchIdx;
      }
      if (!mounted) return;
      setState(() {
        _prescriptions = list;
        _selectedIndex = initialIndex;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _showSummarySheet(BuildContext context, PatientPrescriptionItem rx) {
    final buffer = StringBuffer()
      ..writeln('Prescription ${rx.code}')
      ..writeln('Doctor: ${rx.doctorName}')
      ..writeln('Date: ${rx.date}')
      ..writeln('Status: ${rx.status}')
      ..writeln('')
      ..writeln('Medicines:');
    for (int i = 0; i < rx.medicines.length; i++) {
      final m = rx.medicines[i];
      final dur = m.duration.isNotEmpty ? ' (${m.duration})' : '';
      buffer.writeln('${i + 1}. ${m.name} - ${m.dosage}$dur');
    }

    final text = buffer.toString();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Prescription Summary (${rx.code})',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F291E),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF4E6),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2EDE9)),
              ),
              child: SelectableText(
                text,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: text));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Prescription copied to clipboard'),
                    backgroundColor: Color(0xFF0B3B2B),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text(
                'Copy Prescription',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0B3B2B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = _prescriptions.isNotEmpty &&
            _selectedIndex < _prescriptions.length
        ? _prescriptions[_selectedIndex]
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF4E6),
      body: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.of(context).padding.top + 10,
              16,
              12,
            ),
            color: const Color(0xFFFAF4E6),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.maybePop(context),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFEDE4D3)),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: Color(0xFF0F291E),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Column(
                      children: [
                        Text(
                          current != null ? current.doctorName : 'Prescriptions',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F291E),
                          ),
                        ),
                        if (current != null)
                          const Text(
                            'Digital Prescription',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF5C6D70),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),

          if (_prescriptions.length > 1)
            SizedBox(
              height: 42,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _prescriptions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final rx = _prescriptions[index];
                  final selected = index == _selectedIndex;
                  return ChoiceChip(
                    label: Text('${rx.code} • ${rx.date}'),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedIndex = index),
                    selectedColor: const Color(0xFF0B3B2B),
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : const Color(0xFF334155),
                    ),
                    side: BorderSide(
                      color: selected
                          ? const Color(0xFF0B3B2B)
                          : const Color(0xFFE2EDE9),
                    ),
                  );
                },
              ),
            ),

          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF0B3B2B)),
                  )
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 42,
                                color: Color(0xFFEF4444),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton(
                                onPressed: _loadPrescriptions,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0B3B2B),
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : current == null
                        ? RefreshIndicator(
                            color: const Color(0xFF0B3B2B),
                            onRefresh: _loadPrescriptions,
                            child: ListView(
                              children: const [
                                SizedBox(height: 120),
                                Icon(
                                  Icons.receipt_long_rounded,
                                  size: 52,
                                  color: Color(0xFF94A3B8),
                                ),
                                SizedBox(height: 12),
                                Center(
                                  child: Text(
                                    'No prescriptions yet',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF334155),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 6),
                                Center(
                                  child: Text(
                                    'Prescriptions issued by your doctor will appear here.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            color: const Color(0xFF0B3B2B),
                            onRefresh: _loadPrescriptions,
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding:
                                  const EdgeInsets.fromLTRB(16, 12, 16, 18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Prescription Header Card
                                  Container(
                                    padding: const EdgeInsets.all(15),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: const Color(0xFFEDE4D3),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF0B3B2B)
                                              .withValues(alpha: 0.04),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Prescription ${current.code}',
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFF0F291E),
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: current.status ==
                                                        'Dispensed'
                                                    ? const Color(0xFFDCFCE7)
                                                    : const Color(0xFFFEF3C7),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                current.status,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: current.status ==
                                                          'Dispensed'
                                                      ? const Color(0xFF15803D)
                                                      : const Color(0xFFB45309),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.calendar_today_rounded,
                                                  size: 15,
                                                  color: Color(0xFF5C6D70),
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  current.date,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                    color: Color(0xFF475569),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            GestureDetector(
                                              onTap: () => _showSummarySheet(
                                                context,
                                                current,
                                              ),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 7,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xFF0B3B2B),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: const Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.copy_all_rounded,
                                                      size: 16,
                                                      color: Colors.white,
                                                    ),
                                                    SizedBox(width: 5),
                                                    Text(
                                                      'Share / Copy',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),

                                  const Text(
                                    'Medicines',
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F291E),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  if (current.medicines.isEmpty)
                                    Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: const Color(0xFFEDE4D3),
                                        ),
                                      ),
                                      child: const Text(
                                        'No medicines listed in this prescription.',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    )
                                  else
                                    for (final med in current.medicines) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 14,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: const Color(0xFFEDE4D3),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 38,
                                              height: 38,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFECEFE4),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: const Icon(
                                                Icons.medication_rounded,
                                                size: 22,
                                                color: Color(0xFF0B3B2B),
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    med.name,
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Color(0xFF0F291E),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    med.duration.isNotEmpty
                                                        ? '${med.dosage} • ${med.duration}'
                                                        : med.dosage,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      color: Color(0xFF5C6D70),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                  const SizedBox(height: 4),

                                  // Advice Banner
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 13,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDCF5EE),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Text(
                                      "Take medicines as per doctor's advice.",
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF0B3B2B),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
          ),

          if (current != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => _showSummarySheet(context, current),
                  icon: const Icon(Icons.description_rounded, size: 20),
                  label: const Text(
                    'View & Copy Prescription',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B3B2B),
                    foregroundColor: Colors.white,
                    elevation: 3,
                    shadowColor: const Color(0xFF0B3B2B).withValues(alpha: 0.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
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
