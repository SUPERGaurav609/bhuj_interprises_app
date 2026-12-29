import 'package:flutter/material.dart';
import '../core/config/api_config.dart';
import '../core/session/session_manager.dart';
import '../services/auth_service.dart';
import '../services/doctor_service.dart';
import 'appointments_screen.dart';
import 'consultation_screen.dart';
import 'dashboard_screen.dart';
import 'lab_reports_screen.dart';
import 'lab_test_orders_screen.dart';
import 'login_screen.dart';
import 'patient_details_screen.dart';
import 'prescription_screen.dart';
import 'profile_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  Future<void> _openWithActivePatient(
    Widget Function(PatientDetailsArgs patient) builder,
  ) async {
    Navigator.of(context).pop(); // Close drawer
    try {
      final data = await DoctorService.instance.fetchDashboard();
      if (!mounted) return;
      final next = data.nextPatient;
      if (next == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No active appointment found. Please select a patient from Appointments.',
            ),
            backgroundColor: Color(0xFF0B3B2B),
          ),
        );
        _switchTab(1);
        return;
      }
      final parts = next.patientName
          .trim()
          .split(RegExp(r'\s+'))
          .where((p) => p.isNotEmpty)
          .toList();
      final initials = parts.isEmpty
          ? 'PT'
          : parts.length == 1
              ? parts.first.substring(0, 1).toUpperCase()
              : '${parts.first[0]}${parts[1][0]}'.toUpperCase();

      final args = PatientDetailsArgs(
        patientName: next.patientName,
        patientId: next.patientCode,
        age: 30,
        gender: 'Patient',
        phone: next.phone.isNotEmpty ? next.phone : '+91 98765 00000',
        department: next.department,
        appointmentTime: next.appointmentTime,
        reason: next.type,
        initials: initials,
        avatarBg: const Color(0xFFECEFE4),
        avatarFg: const Color(0xFF0B3B2B),
      );
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => builder(args)),
      );
    } catch (_) {
      if (!mounted) return;
      _switchTab(1);
    }
  }

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  void _openScreen(Widget screen) {
    Navigator.of(context).pop(); // Close drawer
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  Future<void> _handleLogout() async {
    Navigator.of(context).pop(); // Close drawer
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Logout',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content:
            const Text('Are you sure you want to logout from your account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await AuthService.instance.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFFAF4E6),
      drawer: Drawer(
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Emerald Gradient Doctor Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0B3B2B), Color(0xFF0D9488)],
                ),
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(24),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: const Color(0xFFC5EFE7),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.2),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: () {
                          final avatarUrl = ApiConfig.resolveMediaUrl(
                            SessionManager.instance.currentUser?.avatarUrl ??
                                '',
                          );
                          if (avatarUrl.isNotEmpty) {
                            return Image.network(
                              avatarUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Image.asset(
                                'assets/images/doctor_login_bg.jpg',
                                fit: BoxFit.cover,
                                alignment: const Alignment(0.35, -0.85),
                              ),
                            );
                          }
                          return Transform.scale(
                            scale: 1.25,
                            alignment: const Alignment(0.35, -0.85),
                            child: Image.asset(
                              'assets/images/doctor_login_bg.jpg',
                              fit: BoxFit.cover,
                              alignment: const Alignment(0.35, -0.85),
                            ),
                          );
                        }(),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              SessionManager.instance.currentUser?.fullName ??
                                  'Doctor',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${SessionManager.instance.currentUser?.designation ?? 'Doctor'} · ${SessionManager.instance.currentUser?.department ?? 'OPD'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFFECEFE4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 3.5,
                          backgroundColor: Color(0xFF86EFAC),
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Active · Room 101',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Menu List
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                children: [
                  _DrawerItem(
                    icon: Icons.home_rounded,
                    label: 'Dashboard',
                    selected: _currentIndex == 0,
                    onTap: () {
                      Navigator.of(context).pop();
                      _switchTab(0);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.calendar_month_rounded,
                    label: 'Appointments',
                    selected: _currentIndex == 1,
                    onTap: () {
                      Navigator.of(context).pop();
                      _switchTab(1);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.medical_information_rounded,
                    label: 'Consultation',
                    onTap: () => _openWithActivePatient(
                      (p) => ConsultationScreen(patient: p),
                    ),
                  ),
                  _DrawerItem(
                    icon: Icons.medication_rounded,
                    label: 'Prescriptions',
                    onTap: () => _openWithActivePatient(
                      (p) => PrescriptionScreen(patient: p),
                    ),
                  ),
                  _DrawerItem(
                    icon: Icons.science_rounded,
                    label: 'Lab Test Orders',
                    onTap: () => _openWithActivePatient(
                      (p) => LabTestOrdersScreen(patient: p),
                    ),
                  ),
                  _DrawerItem(
                    icon: Icons.article_rounded,
                    label: 'Lab Reports',
                    selected: _currentIndex == 2,
                    onTap: () {
                      Navigator.of(context).pop();
                      _switchTab(2);
                    },
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(color: Color(0xFFE8F1EE), height: 1),
                  ),
                  _DrawerItem(
                    icon: Icons.person_rounded,
                    label: 'My Profile',
                    selected: _currentIndex == 3,
                    onTap: () {
                      Navigator.of(context).pop();
                      _switchTab(3);
                    },
                  ),
                ],
              ),
            ),

            // Logout & Brand Footer
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: Color(0xFFE8F1EE)),
                ),
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: _handleLogout,
                      icon: const Icon(
                        Icons.logout_rounded,
                        size: 19,
                        color: Color(0xFFDC2626),
                      ),
                      label: const Text(
                        'Logout',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFF1F2),
                        side: const BorderSide(color: Color(0xFFFECDD3)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Powered by BHUJ ENTERPRISES',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DashboardScreen(
            onSwitchTab: _switchTab,
            onOpenMenu: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          AppointmentsScreen(onBackToDashboard: () => _switchTab(0)),
          LabReportsScreen(onBack: () => _switchTab(0)),
          ProfileScreen(onBack: () => _switchTab(0)),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Color(0xFFE6F0ED), width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _switchTab,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedItemColor: const Color(0xFF0B3B2B),
          unselectedItemColor: const Color(0xFF64748B),
          selectedLabelStyle: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_rounded),
              label: 'Appointments',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.article_outlined),
              label: 'Records',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFEBF7F3) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: onTap,
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(
          icon,
          size: 21,
          color: selected ? const Color(0xFF0B3B2B) : const Color(0xFF475569),
        ),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? const Color(0xFF0B3B2B) : const Color(0xFF1E293B),
          ),
        ),
        trailing: badge != null
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B3B2B),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
