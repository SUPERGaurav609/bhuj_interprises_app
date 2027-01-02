import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/session/session_manager.dart';
import '../services/auth_service.dart';
import '../services/doctor_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.onBack,
  });

  final VoidCallback? onBack;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _mediaChannel = MethodChannel('com.example.aap/media');

  late String _name;
  late String _qualifications;
  late String _specialization;
  late String _department;
  String _fee = '500';
  String _room = '101';
  String _workingHours = 'Mon - Sat, 09AM - 05PM';
  late String _phone;
  late String _email;
  late String _avatarUrl;
  int _todayAppointments = 0;
  int _completedToday = 0;
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    final user = SessionManager.instance.currentUser;
    _name = (user?.fullName.isNotEmpty ?? false) ? user!.fullName : 'Doctor';
    _qualifications = 'MBBS, MD';
    _specialization = (user?.designation.isNotEmpty ?? false)
        ? user!.designation
        : 'General Medicine';
    _department =
        (user?.department.isNotEmpty ?? false) ? user!.department : 'General';
    _phone =
        (user?.phone.isNotEmpty ?? false) ? user!.phone : '+91 98765 00000';
    _email = (user?.email.isNotEmpty ?? false) ? user!.email : '';
    _avatarUrl = user?.avatarUrl ?? '';
    _syncFromBackend();
  }

  Future<void> _syncFromBackend() async {
    try {
      final data = await DoctorService.instance.fetchDashboard();
      if (!mounted) return;
      setState(() {
        if (data.doctorName.isNotEmpty) _name = data.doctorName;
        if (data.department.isNotEmpty) _department = data.department;
        if (data.specialization.isNotEmpty) {
          _specialization = data.specialization;
        }
        if (data.qualifications.isNotEmpty) {
          _qualifications = data.qualifications;
        }
        _fee = '${data.fee}';
        if (data.room.isNotEmpty) _room = data.room;
        if (data.schedule.isNotEmpty) _workingHours = data.schedule;
        if (data.avatarUrl.isNotEmpty) _avatarUrl = data.avatarUrl;
        _todayAppointments = data.kpis.todayAppointments;
        _completedToday = data.kpis.completedToday;
      });
    } catch (_) {
      // Keep session values if offline.
    }
  }

  Future<void> _pickAndUploadAvatar() async {
    try {
      final pickedPath =
          await _mediaChannel.invokeMethod<String>('pickImage');
      if (pickedPath == null || pickedPath.isEmpty || !mounted) return;

      setState(() => _uploadingAvatar = true);
      final updatedUser = await DoctorService.instance.updateMyProfile(
        avatarFile: File(pickedPath),
      );
      if (!mounted) return;
      setState(() {
        _avatarUrl = updatedUser.avatarUrl;
        _uploadingAvatar = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile photo updated successfully'),
          backgroundColor: Color(0xFF00A878),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _uploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _uploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not pick or upload image'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
    }
  }

  Widget _fallbackAvatar() {
    return Transform.scale(
      scale: 1.25,
      alignment: const Alignment(0.35, -0.85),
      child: Image.asset(
        'assets/images/doctor_login_bg.jpg',
        fit: BoxFit.cover,
        alignment: const Alignment(0.35, -0.85),
      ),
    );
  }

  Future<void> _openEditProfileSheet() async {
    final nameCtrl = TextEditingController(text: _name);
    final qualCtrl = TextEditingController(text: _qualifications);
    final specCtrl = TextEditingController(text: _specialization);
    final deptCtrl = TextEditingController(text: _department);
    final feeCtrl = TextEditingController(text: _fee);
    final roomCtrl = TextEditingController(text: _room);
    final hoursCtrl = TextEditingController(text: _workingHours);
    final phoneCtrl = TextEditingController(text: _phone);
    final emailCtrl = TextEditingController(text: _email);

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Edit Doctor Profile',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0B1315),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SheetField(controller: nameCtrl, label: 'Full Name'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _SheetField(
                        controller: qualCtrl,
                        label: 'Qualifications',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SheetField(
                        controller: specCtrl,
                        label: 'Specialization',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _SheetField(
                        controller: deptCtrl,
                        label: 'Department',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SheetField(
                        controller: feeCtrl,
                        label: 'Fee (₹)',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _SheetField(
                        controller: roomCtrl,
                        label: 'Room Number',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SheetField(
                        controller: phoneCtrl,
                        label: 'Phone',
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _SheetField(controller: hoursCtrl, label: 'Working Hours'),
                const SizedBox(height: 10),
                _SheetField(
                  controller: emailCtrl,
                  label: 'Email',
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00A878),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Save Profile Changes',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (saved == true && mounted) {
      try {
        final updatedUser = await DoctorService.instance.updateMyProfile(
          name: nameCtrl.text.trim(),
          email: emailCtrl.text.trim(),
          phone: phoneCtrl.text.trim(),
          department: deptCtrl.text.trim(),
          specialization: specCtrl.text.trim(),
          qualifications: qualCtrl.text.trim(),
          fee: feeCtrl.text.trim(),
          room: roomCtrl.text.trim(),
          schedule: hoursCtrl.text.trim(),
        );
        if (!mounted) return;
        setState(() {
          _name = updatedUser.fullName;
          _phone = updatedUser.phone;
          _email = updatedUser.email;
          _department = updatedUser.department;
          _specialization = specCtrl.text.trim().isNotEmpty
              ? specCtrl.text.trim()
              : _specialization;
          _qualifications = qualCtrl.text.trim().isNotEmpty
              ? qualCtrl.text.trim()
              : _qualifications;
          if (feeCtrl.text.trim().isNotEmpty) _fee = feeCtrl.text.trim();
          if (roomCtrl.text.trim().isNotEmpty) _room = roomCtrl.text.trim();
          if (hoursCtrl.text.trim().isNotEmpty) {
            _workingHours = hoursCtrl.text.trim();
          }
          if (updatedUser.avatarUrl.isNotEmpty) {
            _avatarUrl = updatedUser.avatarUrl;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Color(0xFF00A878),
          ),
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  Future<void> _openChangePasswordSheet() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    var obscureCurrent = true;
    var obscureNew = true;
    var obscureConfirm = true;
    String? errorText;

    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                MediaQuery.viewInsetsOf(ctx).bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Change Password',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0B1315),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECDD3)),
                      ),
                      child: Text(
                        errorText!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  _SheetField(
                    controller: currentCtrl,
                    label: 'Current Password',
                    obscureText: obscureCurrent,
                    suffixIcon: IconButton(
                      onPressed: () => setModalState(
                        () => obscureCurrent = !obscureCurrent,
                      ),
                      icon: Icon(
                        obscureCurrent
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SheetField(
                    controller: newCtrl,
                    label: 'New Password',
                    obscureText: obscureNew,
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setModalState(() => obscureNew = !obscureNew),
                      icon: Icon(
                        obscureNew
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SheetField(
                    controller: confirmCtrl,
                    label: 'Confirm New Password',
                    obscureText: obscureConfirm,
                    suffixIcon: IconButton(
                      onPressed: () => setModalState(
                        () => obscureConfirm = !obscureConfirm,
                      ),
                      icon: Icon(
                        obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (currentCtrl.text.trim().isEmpty) {
                          setModalState(
                            () => errorText = 'Enter your current password.',
                          );
                          return;
                        }
                        if (newCtrl.text.trim().length < 6) {
                          setModalState(
                            () => errorText =
                                'New password must be at least 6 characters.',
                          );
                          return;
                        }
                        if (newCtrl.text.trim() != confirmCtrl.text.trim()) {
                          setModalState(
                            () => errorText = 'New passwords do not match.',
                          );
                          return;
                        }
                        try {
                          await DoctorService.instance.changePassword(
                            currentPassword: currentCtrl.text.trim(),
                            newPassword: newCtrl.text.trim(),
                          );
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop(true);
                        } on ApiException catch (e) {
                          setModalState(() => errorText = e.message);
                        } catch (_) {
                          setModalState(
                            () => errorText = 'Failed to update password.',
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00A878),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Update Password',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password changed successfully'),
          backgroundColor: Color(0xFF00A878),
        ),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Logout',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text('Are you sure you want to logout from your account?'),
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
      backgroundColor: const Color(0xFFF0F7F5),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Rich Emerald Gradient Header + Overlapping Profile Card
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: 155,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF00A878),
                        Color(0xFF0F766E),
                      ],
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(28),
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: -28,
                        right: -20,
                        child: CircleAvatar(
                          radius: 56,
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      Positioned(
                        bottom: 10,
                        left: -24,
                        child: CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 10, 12, 0),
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
                                color: Colors.white,
                              ),
                            ),
                            const Expanded(
                              child: Text(
                                'My Profile',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: _openEditProfileSheet,
                              tooltip: 'Edit Profile',
                              icon: const Icon(
                                Icons.edit_note_rounded,
                                size: 24,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Overlapping Profile Card
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 66, 18, 0),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFE4EFEC)),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF00A878).withValues(alpha: 0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE3F7EF),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFE0F4EF),
                                  width: 3,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: _uploadingAvatar
                                  ? const Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Color(0xFF00A878),
                                      ),
                                    )
                                  : () {
                                      final resolved =
                                          ApiConfig.resolveMediaUrl(_avatarUrl);
                                      if (resolved.isNotEmpty) {
                                        return Image.network(
                                          resolved,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              _fallbackAvatar(),
                                        );
                                      }
                                      return _fallbackAvatar();
                                    }(),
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
                                    color: const Color(0xFF00A878),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2.2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.edit_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0B1315),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$_qualifications · $_specialization',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF5C6D70),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE3F7EF),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                radius: 3.5,
                                backgroundColor: Color(0xFF00A878),
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Active · On Duty',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF00A878),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Divider(color: Color(0xFFE4EFEC), height: 1),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _MiniStat(
                                label: 'Today OPD',
                                value: '$_todayAppointments',
                              ),
                            ),
                            const _StatDivider(),
                            Expanded(
                              child: _MiniStat(
                                label: 'Completed',
                                value: '$_completedToday',
                              ),
                            ),
                            const _StatDivider(),
                            Expanded(
                              child: _MiniStat(
                                label: 'Consult Fee',
                                value: '₹$_fee',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Professional Information Card
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE4EFEC)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Professional Details',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0B1315),
                          ),
                        ),
                        GestureDetector(
                          onTap: _openEditProfileSheet,
                          child: const Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF00A878),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _ProfileInfoRow(
                      icon: Icons.local_hospital_rounded,
                      label: 'Department',
                      value: _department,
                    ),
                    const SizedBox(height: 12),
                    _ProfileInfoRow(
                      icon: Icons.currency_rupee_rounded,
                      label: 'Consultation Fee',
                      value: '₹$_fee',
                    ),
                    const SizedBox(height: 12),
                    _ProfileInfoRow(
                      icon: Icons.meeting_room_rounded,
                      label: 'Room Number',
                      value: _room,
                    ),
                    const SizedBox(height: 12),
                    _ProfileInfoRow(
                      icon: Icons.access_time_filled_rounded,
                      label: 'Working Hours',
                      value: _workingHours,
                    ),
                    const SizedBox(height: 12),
                    _ProfileInfoRow(
                      icon: Icons.phone_in_talk_rounded,
                      label: 'Phone',
                      value: _phone,
                    ),
                    const SizedBox(height: 12),
                    _ProfileInfoRow(
                      icon: Icons.email_rounded,
                      label: 'Email',
                      value: _email,
                    ),
                  ],
                ),
              ),
            ),

            // Account & Security Card (Edit Profile + Change Password)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE4EFEC)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        'Account & Security',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0B1315),
                        ),
                      ),
                    ),
                    _ActionTile(
                      icon: Icons.manage_accounts_rounded,
                      title: 'Edit Profile',
                      subtitle: 'Update name, fee, room & schedule',
                      onTap: _openEditProfileSheet,
                    ),
                    const Divider(color: Color(0xFFE4EFEC), height: 14),
                    _ActionTile(
                      icon: Icons.lock_reset_rounded,
                      title: 'Change Password',
                      subtitle: 'Update your account login password',
                      onTap: _openChangePasswordSheet,
                    ),
                  ],
                ),
              ),
            ),

            // Logout Button
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: _confirmLogout,
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 20,
                    color: Color(0xFFDC2626),
                  ),
                  label: const Text(
                    'Logout',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFF1F2),
                    side: const BorderSide(
                      color: Color(0xFFFECDD3),
                      width: 1.2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0B1315),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      color: const Color(0xFFE4EFEC),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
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
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFE3F7EF),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            size: 19,
            color: const Color(0xFF00A878),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0B1315),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFE3F7EF),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 20, color: const Color(0xFF00A878)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0B1315),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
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
    );
  }
}

class _SheetField extends StatelessWidget {
  const _SheetField({
    required this.controller,
    required this.label,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: const Color(0xFFF0F7F5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE4EFEC)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF00A878), width: 1.5),
        ),
      ),
    );
  }
}
