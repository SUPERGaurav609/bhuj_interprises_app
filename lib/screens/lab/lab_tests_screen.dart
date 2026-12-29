import 'package:flutter/material.dart';
import '../../services/lab_service.dart';
import 'book_test_screen.dart';

class LabTestItem {
  final String title;
  final String subtitle;
  final String category;
  final String description;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String price;
  final String duration;
  final String sampleType;
  final String reportTime;
  final String prepNote;

  const LabTestItem({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.description,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.price,
    required this.duration,
    required this.sampleType,
    required this.reportTime,
    required this.prepNote,
  });
}

class LabTestsScreen extends StatefulWidget {
  const LabTestsScreen({super.key});

  @override
  State<LabTestsScreen> createState() => _LabTestsScreenState();
}

class _LabTestsScreenState extends State<LabTestsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';
  String _searchQuery = '';
  List<LabTestItem> _allTests = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    setState(() {
      _loading = _allTests.isEmpty;
      _error = null;
    });
    try {
      final list = await LabService.instance.fetchLabCatalog();
      final mapped = list
          .where((t) => t.status.toLowerCase() == 'active')
          .map(_mapCatalogTest)
          .toList();
      if (!mounted) return;
      setState(() {
        _allTests = mapped;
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

  LabTestItem _mapCatalogTest(LabCatalogTestModel t) {
    final catLower = t.category.toLowerCase();
    final (IconData icon, Color fg, Color bg) = switch (catLower) {
      'pathology' || 'hematology' => (
          Icons.bloodtype_rounded,
          const Color(0xFFD63838),
          const Color(0xFFFDECEC),
        ),
      'biochemistry' => (
          Icons.science_rounded,
          const Color(0xFFE59A1A),
          const Color(0xFFFEF7E6),
        ),
      'radiology' || 'imaging' => (
          Icons.medical_services_rounded,
          const Color(0xFF1D72F3),
          const Color(0xFFE7F0FF),
        ),
      _ => (
          Icons.biotech_rounded,
          const Color(0xFF0B3B2B),
          const Color(0xFFECEFE4),
        ),
    };
    return LabTestItem(
      title: t.name,
      subtitle: t.code.isNotEmpty ? '(${t.code})' : '',
      category: t.category,
      description: 'Normal Range: ${t.normalRange}',
      icon: icon,
      iconColor: fg,
      iconBg: bg,
      price: '₹ ${t.price.toStringAsFixed(0)}',
      duration: t.turnaround,
      sampleType: t.sampleType,
      reportTime: t.turnaround,
      prepNote: 'Sample: ${t.sampleType} · Normal: ${t.normalRange}',
    );
  }

  List<String> get _categories {
    final cats = <String>{'All'};
    for (final t in _allTests) {
      if (t.category.isNotEmpty) cats.add(t.category);
    }
    return cats.toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<LabTestItem> get _filteredTests {
    return _allTests.where((test) {
      final matchesCategory =
          _selectedCategory == 'All' || test.category == _selectedCategory;
      final q = _searchQuery.trim().toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          test.title.toLowerCase().contains(q) ||
          test.subtitle.toLowerCase().contains(q) ||
          test.category.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredTests;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF4E6),
      body: Column(
        children: [
          _buildHeader(context),
          const SizedBox(height: 14),
          _buildCategoryPills(),
          const SizedBox(height: 12),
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
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _loadCatalog,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        color: const Color(0xFF0B3B2B),
                        onRefresh: _loadCatalog,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
                          children: [
                            if (filtered.isEmpty)
                              _buildEmptyState()
                            else
                              ...filtered.map(
                                (test) => Padding(
                                  padding: const EdgeInsets.only(bottom: 11),
                                  child: _LabTestCard(
                                    test: test,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            BookTestScreen(test: test),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 8),
                            _buildTrustBanner(),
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
          colors: [Color(0xFF007A5B), Color(0xFF00A87E), Color(0xFF08B88C)],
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
            top: 8,
            child: Icon(
              Icons.hexagon_outlined,
              size: 96,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Positioned(
            left: -22,
            bottom: 18,
            child: Icon(
              Icons.add_rounded,
              size: 74,
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: Column(
              children: [
                Row(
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
                      child: Column(
                        children: [
                          Text(
                            'BHUJ',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 1.2,
                              height: 1.0,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'ENTERPRISES',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFE6FFF7),
                              letterSpacing: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF0F2922),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search Tests...',
                      hintStyle: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF7B938D),
                        fontWeight: FontWeight.w500,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF5D7670),
                        size: 22,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: Color(0xFF7B938D),
                              ),
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPills() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategory == category;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = category),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF009B72) : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF009B72)
                      : const Color(0xFFE1EEEC),
                ),
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? const Color(0x28009B72)
                        : const Color(0x0A0B2B23),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                category,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : const Color(0xFF1A342E),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDE4D3)),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F7F2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.search_off_rounded,
              color: Color(0xFF0B3B2B),
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'No matching tests found',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2922),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Try clearing your search or switching filter tabs.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: Color(0xFF5D7670)),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD5F4EA), Color(0xFFE7FAF3)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBBEAD9)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF0B3B2B).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.verified_user_rounded,
              color: Color(0xFF0B3B2B),
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'Get Accurate Results\nwith Trusted Technology',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F2922),
                height: 1.28,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showTestDetailSheet(BuildContext context, LabTestItem test) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD3E2DF),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: test.iconBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(test.icon, color: test.iconColor, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${test.title} ${test.subtitle}',
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F2922),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7F7F2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            test.category,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0B3B2B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    test.price,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0B3B2B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _DetailInfoRow(
                icon: Icons.water_drop_outlined,
                label: 'Sample Type',
                value: test.sampleType,
              ),
              const SizedBox(height: 10),
              _DetailInfoRow(
                icon: Icons.schedule_rounded,
                label: 'Report Time',
                value: test.reportTime,
              ),
              const SizedBox(height: 10),
              _DetailInfoRow(
                icon: Icons.info_outline_rounded,
                label: 'Preparation',
                value: test.prepNote,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => BookTestScreen(test: test),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B3B2B),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Book This Test',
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
  }
}

class _LabTestCard extends StatelessWidget {
  final LabTestItem test;
  final VoidCallback onTap;

  const _LabTestCard({required this.test, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFEDE4D3)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0B0B2B23),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: test.iconBg,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(test.icon, color: test.iconColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      test.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F2922),
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      test.subtitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF3E5B54),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF009B72),
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF0B3B2B)),
        const SizedBox(width: 10),
        Text(
          '$label:',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF5D7670),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F2922),
            ),
          ),
        ),
      ],
    );
  }
}
