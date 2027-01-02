import 'package:flutter/material.dart';
import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../../services/patient_service.dart';
import 'doctor_details_screen.dart';

enum _BookingSearchMode { hospital, doctors, diseases }

class OurDoctorsScreen extends StatefulWidget {
  const OurDoctorsScreen({
    super.key,
    this.onBack,
    this.initialModeIndex = 1,
    this.initialSearchQuery = '',
  });

  final VoidCallback? onBack;
  final int initialModeIndex;
  final String initialSearchQuery;

  @override
  State<OurDoctorsScreen> createState() => _OurDoctorsScreenState();
}

class _OurDoctorsScreenState extends State<OurDoctorsScreen> {
  late _BookingSearchMode _mode;
  String _selectedSpecialityDepartment = 'All';
  String _searchQuery = '';
  final _searchController = TextEditingController();

  bool _isLoadingDoctors = true;
  String? _doctorsError;
  List<PublicDoctorItem> _apiDoctors = const [];
  List<PublicDoctorItem> _specialityDoctors = const [];

  bool _isLoadingHospitals = false;
  String? _hospitalsError;
  List<PublicHospitalItem> _hospitals = const [];
  PublicHospitalItem? _selectedHospital;

  bool _isLoadingDiseases = false;
  String? _diseasesError;
  List<DiseaseOptionItem> _diseases = const [];
  DiseaseOptionItem? _selectedDisease;
  bool _initialSearchApplied = false;

  @override
  void initState() {
    super.initState();
    final clamped = widget.initialModeIndex.clamp(0, _BookingSearchMode.values.length - 1);
    _mode = _BookingSearchMode.values[clamped];
    _searchQuery = widget.initialSearchQuery;
    _searchController.text = widget.initialSearchQuery;
    if (_mode == _BookingSearchMode.hospital) {
      _loadHospitals();
    } else if (_mode == _BookingSearchMode.diseases) {
      _loadDiseases();
      if (widget.initialSearchQuery.trim().isEmpty) _loadDoctors();
    } else {
      _loadDoctors();
    }
  }

  Future<void> _loadDoctors({String? hospitalId, String? disease}) async {
    if (!mounted) return;
    setState(() {
      _isLoadingDoctors = true;
      _doctorsError = null;
    });
    try {
      final list = await PatientService.instance.fetchDoctors(
        hospitalId: hospitalId,
        disease: disease,
      );
      if (!mounted) return;
      setState(() {
        _apiDoctors = list;
        if (_mode == _BookingSearchMode.diseases && disease == null) {
          _specialityDoctors = list;
        }
        _isLoadingDoctors = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _doctorsError = e.message;
        _isLoadingDoctors = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _doctorsError = 'Failed to load doctors.';
        _isLoadingDoctors = false;
      });
    }
  }

  Future<void> _loadHospitals() async {
    if (!mounted) return;
    setState(() {
      _isLoadingHospitals = _hospitals.isEmpty;
      _hospitalsError = null;
    });
    try {
      final list = await PatientService.instance.fetchHospitals();
      if (!mounted) return;
      final initialQuery = _initialSearchApplied
          ? ''
          : widget.initialSearchQuery.trim().toLowerCase();
      final matchingHospitals = list.where(
        (hospital) => hospital.name.toLowerCase() ==
            initialQuery,
      );
      final initialMatch = initialQuery.isEmpty ||
              matchingHospitals.isEmpty
          ? null
          : matchingHospitals.first;
      setState(() {
        _initialSearchApplied = true;
        _hospitals = list;
        _selectedHospital = initialMatch;
        _isLoadingHospitals = false;
      });
      if (initialMatch != null) _loadDoctors(hospitalId: initialMatch.id);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _hospitalsError = e.message;
        _isLoadingHospitals = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hospitalsError = 'Failed to load hospitals.';
        _isLoadingHospitals = false;
      });
    }
  }

  Future<void> _loadDiseases() async {
    if (!mounted) return;
    setState(() {
      _isLoadingDiseases = _diseases.isEmpty;
      _diseasesError = null;
    });
    try {
      final list = await PatientService.instance.fetchDiseases();
      if (!mounted) return;
      final initialQuery = _initialSearchApplied
          ? ''
          : widget.initialSearchQuery.trim().toLowerCase();
      final hasInitialQuery = initialQuery.isNotEmpty;
      final matchingSpecialities = list.where(
        (speciality) => speciality.name.toLowerCase() ==
            initialQuery,
      );
      final initialMatch = initialQuery.isEmpty ||
              matchingSpecialities.isEmpty
          ? null
          : matchingSpecialities.first;
      setState(() {
        _initialSearchApplied = true;
        _diseases = list;
        _selectedDisease = initialMatch;
        _isLoadingDiseases = false;
      });
      if (initialMatch != null) _loadDoctors(disease: initialMatch.name);
      if (initialMatch == null && hasInitialQuery) _loadDoctors();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _diseasesError = e.message;
        _isLoadingDiseases = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _diseasesError = 'Failed to load specialities.';
        _isLoadingDiseases = false;
      });
    }
  }

  void _switchMode(_BookingSearchMode nextMode) {
    if (_mode == nextMode) return;
    setState(() {
      _mode = nextMode;
      _selectedHospital = null;
      _selectedDisease = null;
      _selectedSpecialityDepartment = 'All';
      _searchQuery = '';
      _searchController.clear();
    });
    if (nextMode == _BookingSearchMode.hospital) {
      _loadHospitals();
    } else if (nextMode == _BookingSearchMode.doctors) {
      _loadDoctors();
    } else {
      _loadDiseases();
      _loadDoctors();
    }
  }

  void _selectHospital(PublicHospitalItem hospital) {
    setState(() {
      _selectedHospital = hospital;
      _searchQuery = '';
      _searchController.clear();
    });
    _loadDoctors(hospitalId: hospital.id);
  }

  void _clearHospital() {
    setState(() {
      _selectedHospital = null;
      _apiDoctors = const [];
    });
    _loadHospitals();
  }

  void _selectDisease(DiseaseOptionItem disease) {
    setState(() {
      _selectedDisease = disease;
      _searchQuery = '';
      _searchController.clear();
    });
    _loadDoctors(disease: disease.name);
  }

  void _clearDisease() {
    setState(() {
      _selectedDisease = null;
      _searchQuery = '';
      _searchController.clear();
    });
    _loadDiseases();
    _loadDoctors();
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

  List<String> get _specialityDepartments {
    final departments = <String>{'All'};
    final availableDepartments = _diseases
        .expand((speciality) => speciality.departments)
        .map((department) => department.trim().toLowerCase())
        .toSet();
    for (final doctor in _specialityDoctors) {
      final department = doctor.department.trim();
      if (department.isNotEmpty &&
          availableDepartments.contains(department.toLowerCase())) {
        departments.add(department);
      }
    }
    return departments.toList();
  }

  List<_DoctorProfile> get _doctors {
    const palettes = [
      (bg: Color(0xFFE3F7EF), fg: Color(0xFF00A878)),
      (bg: Color(0xFFE0F2FE), fg: Color(0xFF0369A1)),
      (bg: Color(0xFFFEF3C7), fg: Color(0xFFB45309)),
      (bg: Color(0xFFFCE7F3), fg: Color(0xFFBE185D)),
    ];
    return List.generate(_apiDoctors.length, (idx) {
      final d = _apiDoctors[idx];
      final palette = palettes[idx % palettes.length];
      return _DoctorProfile(
        name: d.name,
        specialty: d.specialization,
        category: d.department,
        hospitalName: d.hospitalName,
        qualifications: d.qualifications,
        rating: '4.8',
        available: d.status == 'Active',
        initials: _initialsOf(d.name),
        avatarBg: palette.bg,
        avatarFg: palette.fg,
        fee: d.fee,
        room: d.room,
        schedule: d.schedule,
        avatarUrl: d.avatarUrl,
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchQuery.trim().toLowerCase();
    final filteredDoctors = _doctors.where((d) {
      final matchesSearch =
          q.isEmpty ||
          d.name.toLowerCase().contains(q) ||
          d.specialty.toLowerCase().contains(q) ||
          d.category.toLowerCase().contains(q);
      return matchesSearch;
    }).toList();

    final filteredHospitals = _hospitals.where((h) {
      if (q.isEmpty) return true;
      return h.name.toLowerCase().contains(q) ||
          h.city.toLowerCase().contains(q) ||
          h.address.toLowerCase().contains(q);
    }).toList();

    final filteredDiseases = _diseases.where((d) {
      final matchesDepartment =
          _selectedSpecialityDepartment == 'All' ||
          d.departments.any(
            (department) => department.toLowerCase() ==
                _selectedSpecialityDepartment.toLowerCase(),
          ) ||
          d.category.toLowerCase() == _selectedSpecialityDepartment.toLowerCase();
      final matchesSearch = q.isEmpty ||
          d.name.toLowerCase().contains(q) ||
          d.category.toLowerCase().contains(q) ||
          d.departments.any((dept) => dept.toLowerCase().contains(q));
      return matchesDepartment && matchesSearch;
    }).toList();

    final showingHospitalPicker =
        _mode == _BookingSearchMode.hospital && _selectedHospital == null;
    final showingDiseasePicker =
        _mode == _BookingSearchMode.diseases && _selectedDisease == null;

    return ColoredBox(
      color: const Color(0xFFF0F7F5),
      child: Column(
        children: [
          // Top Header Bar
          Container(
            color: const Color(0xFFFFFFFF),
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
                    'Book Appointment',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),

          // 3-Option Booking Mode Switcher: Hospital | Doctors | Specialities
          Container(
            color: const Color(0xFFFFFFFF),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F7F5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE4EFEC)),
              ),
              child: Row(
                children: [
                  _ModeTabButton(
                    label: 'Hospital',
                    icon: Icons.local_hospital_rounded,
                    selected: _mode == _BookingSearchMode.hospital,
                    onTap: () => _switchMode(_BookingSearchMode.hospital),
                  ),
                  _ModeTabButton(
                    label: 'Doctors',
                    icon: Icons.medical_services_rounded,
                    selected: _mode == _BookingSearchMode.doctors,
                    onTap: () => _switchMode(_BookingSearchMode.doctors),
                  ),
                  _ModeTabButton(
                    label: 'Specialities',
                    icon: Icons.healing_rounded,
                    selected: _mode == _BookingSearchMode.diseases,
                    onTap: () => _switchMode(_BookingSearchMode.diseases),
                  ),
                ],
              ),
            ),
          ),

          // Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showingHospitalPicker)
                    _buildHospitalsList(filteredHospitals)
                  else if (showingDiseasePicker)
                    _buildDiseasesList(filteredDiseases)
                  else ...[
                    if (_mode == _BookingSearchMode.hospital &&
                        _selectedHospital != null) ...[
                      _SelectedFilterBanner(
                        icon: Icons.local_hospital_rounded,
                        label: 'Hospital',
                        value: _selectedHospital!.name,
                        subtitle: _selectedHospital!.city.isNotEmpty
                            ? _selectedHospital!.city
                            : _selectedHospital!.address,
                        onChange: _clearHospital,
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (_mode == _BookingSearchMode.diseases &&
                        _selectedDisease != null) ...[
                      _SelectedFilterBanner(
                        icon: Icons.healing_rounded,
                        label: 'Specialities',
                        value: _selectedDisease!.name,
                        subtitle: _selectedDisease!.departments.isNotEmpty
                            ? 'Specialties: ${_selectedDisease!.departments.take(3).join(', ')}'
                            : _selectedDisease!.category,
                        onChange: _clearDisease,
                      ),
                      const SizedBox(height: 12),
                    ],
                    _buildDoctorsList(filteredDoctors),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField(String hint) {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: Color(0xFF5C6D70),
        ),
        filled: true,
        fillColor: const Color(0xFFF0F7F5),
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE4EFEC)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE4EFEC)),
        ),
      ),
    );
  }

  Widget _buildHospitalsList(List<PublicHospitalItem> hospitals) {
    final filtered = hospitals.where((h) {
      final q = _searchQuery.trim().toLowerCase();
      return q.isEmpty || h.name.toLowerCase().contains(q) ||
          h.city.toLowerCase().contains(q) || h.address.toLowerCase().contains(q);
    }).toList();
    if (_isLoadingHospitals) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF00A878)),
        ),
      );
    }
    if (_hospitalsError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Column(
          children: [
            Text(
              _hospitalsError!,
              style: const TextStyle(color: Color(0xFFC8261D)),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _loadHospitals,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (filtered.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            'No matching hospitals found.',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF5C6D70)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select a Hospital',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0B1315),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Choose a hospital to view its doctors and specialties.',
          style: TextStyle(fontSize: 12.5, color: Color(0xFF5C6D70)),
        ),
        const SizedBox(height: 12),
        _buildSearchField('Search hospital name or city...'),
        const SizedBox(height: 12),
        for (final hospital in filtered) ...[
          _HospitalListCard(
            hospital: hospital,
            onTap: () => _selectHospital(hospital),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildDiseasesList(List<DiseaseOptionItem> diseases) {
    if (_isLoadingDiseases) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF00A878)),
        ),
      );
    }
    if (_diseasesError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Column(
          children: [
            Text(
              _diseasesError!,
              style: const TextStyle(color: Color(0xFFC8261D)),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _loadDiseases,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (diseases.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            'No matching specialities found.',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF5C6D70)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select a Speciality',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0B1315),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'We will filter doctors who specialize in treating it.',
          style: TextStyle(fontSize: 12.5, color: Color(0xFF5C6D70)),
        ),
        const SizedBox(height: 12),
        _buildSearchField('Search specialities...'),
        const SizedBox(height: 12),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _specialityDepartments.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final department = _specialityDepartments[index];
              final selected = _selectedSpecialityDepartment == department;
              return GestureDetector(
                onTap: () => setState(
                  () => _selectedSpecialityDepartment = department,
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFF00A878) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF00A878)
                          : const Color(0xFFE4EFEC),
                    ),
                  ),
                  child: Text(
                    department,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? Colors.white
                          : const Color(0xFF0B1315),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        for (final disease in diseases) ...[
          _DiseaseListCard(
            disease: disease,
            onTap: () => _selectDisease(disease),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildDoctorsList(List<_DoctorProfile> filtered) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSearchField('Search doctor name or speciality...'),
        const SizedBox(height: 14),

        if (_isLoadingDoctors)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF00A878)),
            ),
          )
        else if (_doctorsError != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Column(
              children: [
                Text(
                  _doctorsError!,
                  style: const TextStyle(color: Color(0xFFC8261D)),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => _loadDoctors(
                    hospitalId: _mode == _BookingSearchMode.hospital
                        ? _selectedHospital?.id
                        : null,
                    disease: _mode == _BookingSearchMode.diseases
                        ? _selectedDisease?.name
                        : null,
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'No doctors found for this selection.',
                style: TextStyle(fontSize: 13.5, color: Color(0xFF5C6D70)),
              ),
            ),
          )
        else
          for (final doc in filtered) ...[
            _DoctorListCard(
              doctor: doc,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => DoctorDetailsScreen(
                      doctor: DoctorDetailsArgs(
                        name: doc.name,
                        specialty: doc.specialty,
                        department: doc.category,
                        qualifications: doc.qualifications,
                        rating: doc.rating,
                        initials: doc.initials,
                        avatarBg: doc.avatarBg,
                        avatarFg: doc.avatarFg,
                        fee: doc.fee,
                        room: doc.room,
                        schedule: doc.schedule,
                        avatarUrl: doc.avatarUrl,
                        about:
                            'Experienced ${doc.specialty} in ${doc.category} · ${doc.schedule}.',
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF00A878) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : const Color(0xFF5C6D70),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : const Color(0xFF0B1315),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectedFilterBanner extends StatelessWidget {
  const _SelectedFilterBanner({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.onChange,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F7EF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDADFD0)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Color(0xFF00A878),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$label: $value',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0B1315),
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF5C6D70),
                    ),
                  ),
                ],
              ],
            ),
          ),
          TextButton(
            onPressed: onChange,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFC8261D),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            child: const Text(
              'Change',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _HospitalListCard extends StatelessWidget {
  const _HospitalListCard({
    required this.hospital,
    required this.onTap,
  });

  final PublicHospitalItem hospital;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final location = [
      hospital.city,
      hospital.address,
    ].where((s) => s.trim().isNotEmpty).join(' · ');

    return Material(
      color: const Color(0xFFFFFFFF),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE4EFEC)),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F7EF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.local_hospital_rounded,
                  color: Color(0xFF00A878),
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hospital.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0B1315),
                      ),
                    ),
                    if (location.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF5C6D70),
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      '${hospital.doctorsCount} Doctor${hospital.doctorsCount == 1 ? '' : 's'} available',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF00A878),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF00A878),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiseaseListCard extends StatelessWidget {
  const _DiseaseListCard({
    required this.disease,
    required this.onTap,
  });

  final DiseaseOptionItem disease;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = disease.departments.isNotEmpty
        ? disease.departments.take(3).join(' · ')
        : disease.category;

    return Material(
      color: const Color(0xFFFFFFFF),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE4EFEC)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F7EF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.healing_rounded,
                  color: Color(0xFF00A878),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      disease.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0B1315),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF5C6D70),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF00A878),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DoctorListCard extends StatelessWidget {
  const _DoctorListCard({required this.doctor, required this.onTap});

  final _DoctorProfile doctor;
  final VoidCallback onTap;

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
            // Doctor Avatar
            Builder(
              builder: (context) {
                final resolvedAvatar =
                    ApiConfig.resolveMediaUrl(doctor.avatarUrl);
                return Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: doctor.avatarBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFE3F7EF),
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: resolvedAvatar.isNotEmpty
                      ? Image.network(
                          resolvedAvatar,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Text(
                            doctor.initials,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: doctor.avatarFg,
                            ),
                          ),
                        )
                      : Text(
                          doctor.initials,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: doctor.avatarFg,
                          ),
                        ),
                );
              },
            ),
            const SizedBox(width: 14),

            // Doctor Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctor.name,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${doctor.specialty} · ${doctor.category}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF475569),
                    ),
                  ),
                  if (doctor.hospitalName.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      doctor.hospitalName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF00A878),
                      ),
                    ),
                  ],
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: Color(0xFFF59E0B),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        doctor.rating,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: doctor.available
                              ? const Color(0xFF00A878)
                              : const Color(0xFF94A3B8),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        doctor.available ? 'Available' : 'Busy',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: doctor.available
                              ? const Color(0xFF00A878)
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Chevron
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF00A878),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}

class _DoctorProfile {
  const _DoctorProfile({
    required this.name,
    required this.specialty,
    required this.category,
    this.hospitalName = '',
    required this.qualifications,
    required this.rating,
    required this.available,
    required this.initials,
    required this.avatarBg,
    required this.avatarFg,
    required this.fee,
    required this.room,
    required this.schedule,
    this.avatarUrl = '',
  });

  final String name;
  final String specialty;
  final String category;
  final String hospitalName;
  final String qualifications;
  final String rating;
  final bool available;
  final String initials;
  final Color avatarBg;
  final Color avatarFg;
  final int fee;
  final String room;
  final String schedule;
  final String avatarUrl;
}
