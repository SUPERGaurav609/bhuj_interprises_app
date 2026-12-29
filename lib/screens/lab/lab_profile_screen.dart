import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/api_config.dart';
import '../../core/session/session_manager.dart';
import '../../services/lab_service.dart';
import 'lab_profile_subscreens.dart';

class LabProfileScreen extends StatefulWidget {
  const LabProfileScreen({
    super.key,
    required this.onBack,
    required this.onLogout,
  });

  final VoidCallback onBack;
  final VoidCallback onLogout;

  @override
  State<LabProfileScreen> createState() => _LabProfileScreenState();
}

class _LabProfileScreenState extends State<LabProfileScreen> {
  static const _mediaChannel = MethodChannel('com.example.aap/media');

  AuthUser? _user;
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _user = SessionManager.instance.currentUser;
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final fetched = await LabService.instance.fetchMyProfile();
      if (!mounted) return;
      setState(() => _user = fetched);
    } catch (_) {}
  }

  Future<void> _pickAndUploadAvatar() async {
    try {
      final path = await _mediaChannel.invokeMethod<String>('pickImage');
      if (path == null || path.isEmpty || !mounted) return;
      setState(() => _uploadingAvatar = true);
      final updated = await LabService.instance.updateMyProfile(
        avatarFile: File(path),
      );
      if (!mounted) return;
      setState(() {
        _user = updated;
        _uploadingAvatar = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile photo updated successfully'),
          backgroundColor: Color(0xFF0B3B2B),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _uploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Full app rebuild required for photo picker'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  void _showInfoSheet(
    BuildContext context, {
    required String title,
    required List<({String label, String value})> items,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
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
            Text(
              title,
              style: const TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F291E),
              ),
            ),
            const SizedBox(height: 14),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 112,
                      child: Text(
                        item.label,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF5D7670),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        item.value,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F2922),
                        ),
                      ),
                    ),
                  ],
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
    final user = _user ?? SessionManager.instance.currentUser;
    final displayName =
        (user?.fullName.isNotEmpty == true) ? user!.fullName : 'Lab Technician';
    final designation = (user?.designation.isNotEmpty == true)
        ? user!.designation
        : 'Lab Technician';
    final department =
        (user?.department.isNotEmpty == true) ? user!.department : 'Pathology';
    final status = (user?.status.isNotEmpty == true) ? user!.status : 'Active';
    final avatarUrl = ApiConfig.resolveMediaUrl(user?.avatarUrl ?? '');

    return ColoredBox(
      color: const Color(0xFFFAF4E6),
      child: RefreshIndicator(
        color: const Color(0xFF0B3B2B),
        onRefresh: _loadProfile,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  SizedBox(
                    height: 186,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/doctor_details_bg.jpg',
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.0, 0.58, 1.0],
                              colors: [
                                const Color(0xFF007A5B).withValues(alpha: 0.25),
                                Colors.transparent,
                                const Color(0xFFFAF4E6),
                              ],
                            ),
                          ),
                        ),
                        SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Row(
                                children: [
                                  IconButton(
                                    onPressed: widget.onBack,
                                    icon: const Icon(
                                      Icons.arrow_back_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  const Expanded(
                                    child: Text(
                                      'My Profile',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _showInfoSheet(
                                      context,
                                      title: 'Lab Settings',
                                      items: [
                                        (
                                          label: 'Department',
                                          value: department,
                                        ),
                                        (
                                          label: 'Email',
                                          value: user?.email ?? 'Not set',
                                        ),
                                        (
                                          label: 'Phone',
                                          value: user?.phone ?? 'Not set',
                                        ),
                                        (label: 'Status', value: status),
                                      ],
                                    ),
                                    icon: const Icon(
                                      Icons.settings_outlined,
                                      color: Colors.white,
                                      size: 23,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 72,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 102,
                          height: 102,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD9F3FC),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x220B2B23),
                                blurRadius: 16,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _uploadingAvatar
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Color(0xFF0B3B2B),
                                  ),
                                )
                              : avatarUrl.isNotEmpty
                                  ? Image.network(
                                      avatarUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.person_rounded,
                                        size: 56,
                                        color: Color(0xFF0284C7),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.person_rounded,
                                      size: 56,
                                      color: Color(0xFF0284C7),
                                    ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: GestureDetector(
                            onTap: _uploadingAvatar
                                ? null
                                : _pickAndUploadAvatar,
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: const Color(0xFF0B3B2B),
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(
                                Icons.edit_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                displayName,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F291E),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$designation · $department',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF47635D),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCF6EE),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircleAvatar(
                      radius: 4,
                      backgroundColor: Color(0xFF0B3B2B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      status,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0B3B2B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFEDE4D3)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0D0B2B23),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _ProfileMenuRow(
                        icon: Icons.person_outline_rounded,
                        title: 'Personal Details',
                        onTap: () => Navigator.of(context)
                            .push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const LabPersonalDetailsScreen(),
                              ),
                            )
                            .then((_) => _loadProfile()),
                      ),
                      const _MenuDivider(),
                      _ProfileMenuRow(
                        icon: Icons.biotech_outlined,
                        title: 'Department',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const LabDepartmentScreen(),
                          ),
                        ),
                      ),
                      const _MenuDivider(),
                      _ProfileMenuRow(
                        icon: Icons.lock_outline_rounded,
                        title: 'Change Password',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const LabChangePasswordScreen(),
                          ),
                        ),
                      ),
                      const _MenuDivider(),
                      _ProfileMenuRow(
                        icon: Icons.info_outline_rounded,
                        title: 'About App',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const LabAboutAppScreen(),
                          ),
                        ),
                      ),
                      const _MenuDivider(),
                      _ProfileMenuRow(
                        icon: Icons.support_agent_rounded,
                        title: 'Contact Support',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const LabContactSupportScreen(),
                          ),
                        ),
                      ),
                      const _MenuDivider(),
                      _ProfileMenuRow(
                        icon: Icons.logout_rounded,
                        title: 'Logout',
                        isDestructive: true,
                        onTap: widget.onLogout,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Divider(height: 1, color: Color(0xFFEDF4F2)),
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive
        ? const Color(0xFFDC2626)
        : const Color(0xFF0F2922);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: isDestructive
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF28463F),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: isDestructive
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF6B857E),
            ),
          ],
        ),
      ),
    );
  }
}
