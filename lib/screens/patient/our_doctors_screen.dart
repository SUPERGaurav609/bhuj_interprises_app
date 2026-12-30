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
  });

  final VoidCallback? onBack;
  final int initialModeIndex;

  @override
  State<OurDoctorsScreen> createState() => _OurDoctorsScreenState();
}

class _OurDoctorsScreenState extends State<OurDoctorsScreen> {
  late _BookingSearchMode _mode;
  String _selectedCategory = 'All';
  bool _showSearch = false;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  bool _isLoadingDoctors = true;
  String? _doctorsError;
  List<PublicDoctorItem> _apiDoctors = const [];

  bool _isLoadingHospitals = false;
  String? _hospitalsError;
  List<PublicHospitalItem> _hospitals = const [];
  PublicHospitalItem? _selectedHospital;

  bool _isLoadingDiseases = false;
  String? _diseasesError;
  List<DiseaseOptionItem> _diseases = const [];
  DiseaseOptionItem? _selectedDisease;

  @override
  void initState() {
    super.initState();
    final clamped = widget.initialModeIndex.clamp(0, _BookingSearchMode.values.length - 1);
    _mode = _BookingSearchMode.values[clamped];
    if (_mode == _BookingSearchMode.hospital) {
      _loadHospitals();
    } else if (_mode == _BookingSearchMode.diseases) {
      _loadDiseases();
    } else {
      _loadDoctors();
    }
  }

  Future<void> _loadDoctors({String? hospitalId, String? disease}) async {
    if (!mounted) return;
    setState(() {
      _isLoadingDoctors = true;
      _doctorsError = null;
      _selectedCategory = 'All';
    });
    try {
      final list = await PatientService.instance.fetchDoctors(
        hospitalId: hospitalId,
        disease: disease,
      );
      if (!mounted) return;
      setState(() {
        _apiDoctors = list;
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
      setState(() {
        _hospitals = list;
        _isLoadingHospitals = false;
      });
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
      setState(() {
        _diseases = list;
        _isLoadingDiseases = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _diseasesError = e.message;
        _isLoadingDiseases = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _diseasesError = 'Failed to load diseases.';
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
      _selectedCategory = 'All';
      _searchQuery = '';
      _searchController.clear();
      _showSearch = false;
    });
    if (nextMode == _BookingSearchMode.hospital) {
      _loadHospitals();
    } else if (nextMode == _BookingSearchMode.doctors) {
      _loadDoctors();
    } else {
      _loadDiseases();
    }
  }

  void _selectHospital(PublicHospitalItem hospital) {
    setState(() {
      _selectedHospital = hospital;
      _searchQuery = '';
      _searchController.clear();
      _showSearch = false;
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
      _showSearch = false;
    });
    _loadDoctors(disease: disease.name);
  }

  void _clearDisease() {
    setState(() {
      _selectedDisease = null;
      _apiDoctors = const [];
    });
    _loadDiseases();
  }

  List<String> get _categories {
    final set = <String>{'All'};
    for (final d in _apiDoctors) {
      if (d.department.trim().isNotEmpty) {
        set.add(d.department.trim());
      }
    }
    return set.toList();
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

  List<_DoctorProfile> get _doctors {
    const palettes = [
      (bg: Color(0xFFECEFE4), fg: Color(0xFF0B3B2B)),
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

  String get _searchHint {
    if (_mode == _BookingSearchMode.hospital && _selectedHospital == null) {
      return 'Search hospital name or city...';
    }
    if (_mode == _BookingSearchMode.diseases && _selectedDisease == null) {
      return 'Search disease or symptom...';
    }
    return 'Search doctor name or specialty...';
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchQuery.trim().toLowerCase();
    final filteredDoctors = _doctors.where((d) {
      final matchesCat =
          _selectedCategory == 'All' || d.category == _selectedCategory;
      final matchesSearch =
          q.isEmpty ||
          d.name.toLowerCase().contains(q) ||
          d.specialty.toLowerCase().contains(q) ||
          d.category.toLowerCase().contains(q);
      return matchesCat && matchesSearch;
    }).toList();

    final filteredHospitals = _hospitals.where((h) {
      if (q.isEmpty) return true;
      return h.name.toLowerCase().contains(q) ||
          h.city.toLowerCase().contains(q) ||
          h.address.toLowerCase().contains(q);
    }).toList();

    final filteredDiseases = _diseases.where((d) {
      if (q.isEmpty) return true;
      return d.name.toLowerCase().contains(q) ||
          d.category.toLowerCase().contains(q) ||
          d.departments.any((dept) => dept.toLowerCase().contains(q));
    }).toList();

    final showingHospitalPicker =
        _mode == _BookingSearchMode.hospital && _selectedHospital == null;
    final showingDiseasePicker =
        _mode == _BookingSearchMode.diseases && _selectedDisease == null;

    return ColoredBox(
      color: const Color(0xFFFAF4E6),
      child: Column(
        children: [
          // Top Header Bar
          Container(
            color: const Color(0xFFFFFDF8),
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
                    color: Color(0xFF0F291E),
                  ),
                ),
                const Expanded(
                  child: Text(
                    'Book Appointment',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F291E),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      _showSearch = !_showSearch;
                      if (!_showSearch) {
                        _searchQuery = '';
                        _searchController.clear();
                      }
                    });
                  },
                  icon: Icon(
                    _showSearch ? Icons.close_rounded : Icons.search_rounded,
                    size: 24,
                    color: const Color(0xFF0F291E),
                  ),
                ),
              ],
            ),
          ),

          // 3-Option Booking Mode Switcher: Hospital | Doctors | Diseases
          Container(
            color: const Color(0xFFFFFDF8),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF4E6),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEDE4D3)),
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
                    label: 'Diseases',
                    icon: Icons.healing_rounded,
                    selected: _mode == _BookingSearchMode.diseases,
                    onTap: () => _switchMode(_BookingSearchMode.diseases),
                  ),
                ],
              ),
            ),
          ),

          if (_showSearch)
            Container(
              color: const Color(0xFFFFFDF8),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: _searchHint,
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: Color(0xFF56665E),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFFAF4E6),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFEDE4D3)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFEDE4D3)),
                  ),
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
                        label: 'Disease',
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

  Widget _buildHospitalsList(List<PublicHospitalItem> hospitals) {
    if (_isLoadingHospitals) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF0B3B2B)),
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
    if (hospitals.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            'No hospitals available right now.',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF56665E)),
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
            color: Color(0xFF0F291E),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Choose a hospital to view its doctors and specialties.',
          style: TextStyle(fontSize: 12.5, color: Color(0xFF56665E)),
        ),
        const SizedBox(height: 12),
        for (final hospital in hospitals) ...[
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
          child: CircularProgressIndicator(color: Color(0xFF0B3B2B)),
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
            'No matching diseases found.',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF56665E)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select a Disease or Symptom',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F291E),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'We will filter doctors who specialize in treating it.',
          style: TextStyle(fontSize: 12.5, color: Color(0xFF56665E)),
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
        // Category Filter Pills
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final cat = _categories[idx];
              final selected = _selectedCategory == cat;
              return GestureDetector(
                onTap: () => setState(() => _selectedCategory = cat),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFF0B3B2B) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF0B3B2B)
                          : const Color(0xFFEDE4D3),
                    ),
                  ),
                  child: Text(
                    cat,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? Colors.white
                          : const Color(0xFF0F291E),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),

        if (_isLoadingDoctors)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF0B3B2B)),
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
                style: TextStyle(fontSize: 13.5, color: Color(0xFF56665E)),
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
            color: selected ? const Color(0xFF0B3B2B) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : const Color(0xFF56665E),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : const Color(0xFF0F291E),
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
        color: const Color(0xFFECEFE4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDADFD0)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Color(0xFF0B3B2B),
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
                    color: Color(0xFF0F291E),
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
                      color: Color(0xFF56665E),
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
      color: const Color(0xFFFFFDF8),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFEDE4D3)),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFFECEFE4),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.local_hospital_rounded,
                  color: Color(0xFF0B3B2B),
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
                        color: Color(0xFF0F291E),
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
                          color: Color(0xFF56665E),
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      '${hospital.doctorsCount} Doctor${hospital.doctorsCount == 1 ? '' : 's'} available',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0B3B2B),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF0B3B2B),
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
      color: const Color(0xFFFFFDF8),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFEDE4D3)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFECEFE4),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.healing_rounded,
                  color: Color(0xFF0B3B2B),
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
                        color: Color(0xFF0F291E),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF56665E),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF0B3B2B),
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
          border: Border.all(color: const Color(0xFFEDE4D3)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0B3B2B).withValues(alpha: 0.04),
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
                      color: const Color(0xFFD0ECE4),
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
                      color: Color(0xFF0F291E),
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
                        color: Color(0xFF0B3B2B),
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
                              ? const Color(0xFF0B3B2B)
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
                              ? const Color(0xFF0B3B2B)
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
              color: Color(0xFF0B3B2B),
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
