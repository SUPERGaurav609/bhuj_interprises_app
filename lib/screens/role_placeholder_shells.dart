import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'lab/lab_home_screen.dart';
import 'lab/lab_profile_screen.dart';
import 'lab/lab_results_screen.dart';
import 'lab/lab_test_orders_screen.dart';
import 'login_screen.dart';
import 'patient/consultation_records_screen.dart';
import 'patient/my_appointments_screen.dart';
import 'patient/patient_home_screen.dart';
import 'patient/patient_profile_screen.dart';

class PatientShellScreen extends StatefulWidget {
  const PatientShellScreen({super.key});

  @override
  State<PatientShellScreen> createState() => _PatientShellScreenState();
}

class _PatientShellScreenState extends State<PatientShellScreen> {
  int _currentIndex = 0;

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  Future<void> _logout() async {
    await AuthService.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    const items = [
      (
        label: 'Home',
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
      ),
      (
        label: 'Appointments',
        icon: Icons.calendar_month_outlined,
        activeIcon: Icons.calendar_month_rounded,
      ),
      (
        label: 'Records',
        icon: Icons.description_outlined,
        activeIcon: Icons.description_rounded,
      ),
      (
        label: 'Profile',
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F5),
      body: _currentIndex == 0
          ? PatientHomeScreen(
              onSwitchTab: _switchTab,
              onLogout: _logout,
            )
          : _currentIndex == 1
              ? MyAppointmentsScreen(onBack: () => _switchTab(0))
              : _currentIndex == 2
                  ? ConsultationRecordsScreen(onBack: () => _switchTab(0))
                  : PatientProfileScreen(
                      onBack: () => _switchTab(0),
                      onSwitchTab: _switchTab,
                    ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE4EFEC)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0B1315).withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final selected = _currentIndex == index;
              const activeColor = Color(0xFF00A878);
              const inactiveColor = Color(0xFF5C6D70);

              return Expanded(
                child: InkWell(
                  onTap: () => _switchTab(index),
                  borderRadius: BorderRadius.circular(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 2),
                      Icon(
                        selected ? item.activeIcon : item.icon,
                        color: selected ? activeColor : inactiveColor,
                        size: 23,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.2,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? activeColor : inactiveColor,
                        ),
                      ),
                      const SizedBox(height: 5),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 3,
                        width: selected ? 36 : 0,
                        decoration: BoxDecoration(
                          color: activeColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class LabShellScreen extends StatefulWidget {
  const LabShellScreen({super.key});

  @override
  State<LabShellScreen> createState() => _LabShellScreenState();
}

class _LabShellScreenState extends State<LabShellScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _currentIndex = 0;

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  Future<void> _logout() async {
    await AuthService.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF0F7F5),
      drawer: Drawer(
        backgroundColor: Colors.white,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF00A878), Color(0xFF14533D)],
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.science_rounded,
                      color: Color(0xFF00A878),
                      size: 28,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'BHUJ ENTERPRISES',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Diagnostic & Pathology Lab',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFFE3F7EF)),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home_rounded, color: Color(0xFF00A878)),
              title: const Text('Dashboard'),
              onTap: () {
                Navigator.of(context).pop();
                _switchTab(0);
              },
            ),
            ListTile(
              leading: const Icon(Icons.description_rounded,
                  color: Color(0xFF475569)),
              title: const Text('Test Orders'),
              onTap: () {
                Navigator.of(context).pop();
                _switchTab(1);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.history_rounded, color: Color(0xFF475569)),
              title: const Text('Results'),
              onTap: () {
                Navigator.of(context).pop();
                _switchTab(2);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.person_rounded, color: Color(0xFF475569)),
              title: const Text('Profile'),
              onTap: () {
                Navigator.of(context).pop();
                _switchTab(3);
              },
            ),
            const Spacer(),
            ListTile(
              leading:
                  const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
              title: const Text(
                'Logout',
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: _logout,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
      body: _currentIndex == 0
          ? LabHomeScreen(
              onSwitchTab: _switchTab,
              onOpenMenu: () => _scaffoldKey.currentState?.openDrawer(),
            )
          : _currentIndex == 1
          ? LabTestOrdersScreen(
              onBack: () => _switchTab(0),
              onGoToResults: () => _switchTab(2),
            )
          : _currentIndex == 2
          ? LabResultsScreen(onBack: () => _switchTab(0))
          : LabProfileScreen(
              onBack: () => _switchTab(0),
              onLogout: _logout,
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _switchTab,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF00A878),
        unselectedItemColor: const Color(0xFF64748B),
        selectedLabelStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.description_outlined),
            label: 'Test Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history_rounded),
            label: 'Results',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
