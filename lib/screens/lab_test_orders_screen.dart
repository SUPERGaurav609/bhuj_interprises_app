import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/session/session_manager.dart';
import '../services/doctor_service.dart';
import 'lab_reports_screen.dart';
import 'patient_details_screen.dart';

class LabTestOrdersScreen extends StatefulWidget {
  const LabTestOrdersScreen({
    super.key,
    required this.patient,
  });

  final PatientDetailsArgs patient;

  @override
  State<LabTestOrdersScreen> createState() => _LabTestOrdersScreenState();
}

class _LabTestOrdersScreenState extends State<LabTestOrdersScreen> {
  List<_LabTestOption> _tests = [];
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  int? _expandedIndex;
  String _priority = 'Normal';
  List<({String id, String name, String department, String hospitalName})> _labs = [];
  String _selectedLabId = '';

  static const _priorities = ['Normal', 'Urgent', 'Stat'];

  @override
  void initState() {
    super.initState();
    _loadCatalog();
    _loadLabs();
  }

  Future<void> _loadLabs() async {
    try {
      final list = await DoctorService.instance.fetchAvailableLabs();
      if (!mounted) return;
      setState(() => _labs = list);
    } catch (_) {}
  }

  Future<void> _loadCatalog() async {
    if (!mounted) return;
    setState(() {
      _isLoading = _tests.isEmpty;
      _errorMessage = null;
    });
    try {
      final catalog = await DoctorService.instance.fetchLabCatalog();
      if (!mounted) return;
      setState(() {
        _tests = catalog
            .map(
              (t) => _LabTestOption(
                name: t.name,
                price: t.price.round(),
                sampleInfo: '${t.category} · ${t.turnaroundTime}',
                selected: false,
              ),
            )
            .toList();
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
        _errorMessage = 'Failed to load lab test catalog.';
        _isLoading = false;
      });
    }
  }

  Future<void> _submitOrder(List<_LabTestOption> selectedTests, int totalAmount) async {
    if (selectedTests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one lab test'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final doctorName =
        SessionManager.instance.currentUser?.fullName ?? 'Doctor';

    final chosenLab = _labs.where((l) => l.id == _selectedLabId).toList();
    final labId = chosenLab.isNotEmpty ? chosenLab.first.id : null;
    final labName = chosenLab.isNotEmpty ? chosenLab.first.name : null;

    try {
      for (final test in selectedTests) {
        await DoctorService.instance.createTestOrder(
          patientName: widget.patient.patientName,
          testName: test.name,
          doctorName: doctorName,
          priority: _priority,
          labId: labId,
          labName: labName,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ordered ${selectedTests.length} test(s) (₹$totalAmount) · $_priority priority',
          ),
          backgroundColor: const Color(0xFF00A878),
        ),
      );
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;
    final selectedTests = _tests.where((t) => t.selected).toList();
    final totalAmount =
        selectedTests.fold<int>(0, (sum, item) => sum + item.price);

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
                    color: Color(0xFF0B1315),
                  ),
                ),
                const Expanded(
                  child: Text(
                    'Lab Test Orders',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),

          // Scrollable Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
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
                      color: const Color(0xFFF0F7F5),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE4EFEC)),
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
                              color: const Color(0xFFE3F7EF),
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
                                  color: Color(0xFF0B1315),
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
                  const SizedBox(height: 18),

                  // Available Tests Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Available Tests',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0B1315),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LabReportsScreen(),
                            ),
                          );
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text(
                              'View All',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF00A878),
                                decoration: TextDecoration.underline,
                                decorationColor: Color(0xFF00A878),
                              ),
                            ),
                            SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: Color(0xFF00A878),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Tests List
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF00A878),
                        ),
                      ),
                    )
                  else if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Column(
                        children: [
                          Text(
                            _errorMessage!,
                            style: const TextStyle(color: Color(0xFFDC2626)),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _loadCatalog,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  else if (_tests.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'No lab tests configured in catalog.',
                          style: TextStyle(color: Color(0xFF5C6D70)),
                        ),
                      ),
                    )
                  else
                    for (var i = 0; i < _tests.length; i++) ...[
                      _TestItemCard(
                        item: _tests[i],
                        expanded: _expandedIndex == i,
                        onToggleSelect: () {
                          setState(() {
                            _tests[i].selected = !_tests[i].selected;
                          });
                        },
                        onToggleExpand: () {
                          setState(() {
                            _expandedIndex = _expandedIndex == i ? null : i;
                          });
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                  const SizedBox(height: 8),

                  // Refer to Lab Section
                  if (_labs.isNotEmpty) ...[
                    const Text(
                      'Refer to Lab',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0B1315),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _selectedLabId,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: Color(0xFFE4EFEC)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: Color(0xFFE4EFEC)),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Any Available Lab'),
                        ),
                        ..._labs.map(
                          (l) => DropdownMenuItem(
                            value: l.id,
                            child: Text(
                              '${l.name} (${l.hospitalName.isNotEmpty ? l.hospitalName : l.department})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedLabId = v);
                      },
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Priority Section
                  const Text(
                    'Priority',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (var i = 0; i < _priorities.length; i++) ...[
                        Expanded(
                          child: _PriorityPill(
                            label: _priorities[i],
                            selected: _priority == _priorities[i],
                            onTap: () {
                              setState(() => _priority = _priorities[i]);
                            },
                          ),
                        ),
                        if (i != _priorities.length - 1)
                          const SizedBox(width: 10),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Create Test Order CTA
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSubmitting
                    ? null
                    : () => _submitOrder(selectedTests, totalAmount),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00A878),
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shadowColor: const Color(0xFF00A878).withValues(alpha: 0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSubmitting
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
                        'Create Test Order',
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

class _TestItemCard extends StatelessWidget {
  const _TestItemCard({
    required this.item,
    required this.expanded,
    required this.onToggleSelect,
    required this.onToggleExpand,
  });

  final _LabTestOption item;
  final bool expanded;
  final VoidCallback onToggleSelect;
  final VoidCallback onToggleExpand;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.selected
              ? const Color(0xFFBEE7DA)
              : const Color(0xFFE4EFEC),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00A878).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggleSelect,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: item.selected
                          ? const Color(0xFF00A878)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: item.selected
                            ? const Color(0xFF00A878)
                            : const Color(0xFFCBD5E1),
                        width: 1.5,
                      ),
                    ),
                    child: item.selected
                        ? const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: Colors.white,
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0B1315),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '₹${item.price}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onToggleExpand,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    icon: Icon(
                      expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 22,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(50, 0, 14, 12),
              child: Text(
                item.sampleInfo,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF5C6D70),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PriorityPill extends StatelessWidget {
  const _PriorityPill({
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
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE3F7EF) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected
                ? const Color(0xFF00A878)
                : const Color(0xFFE4EFEC),
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: selected
                ? const Color(0xFF00A878)
                : const Color(0xFF1E293B),
          ),
        ),
      ),
    );
  }
}

class _LabTestOption {
  _LabTestOption({
    required this.name,
    required this.price,
    required this.sampleInfo,
    required this.selected,
  });

  final String name;
  final int price;
  final String sampleInfo;
  bool selected;
}
