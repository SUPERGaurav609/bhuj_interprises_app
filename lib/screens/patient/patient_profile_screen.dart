import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session_manager.dart';
import '../../services/auth_service.dart';
import '../../services/patient_service.dart';
import '../login_screen.dart';
import 'our_doctors_screen.dart';

class PatientProfileScreen extends StatefulWidget {
  const PatientProfileScreen({
    super.key,
    this.onBack,
    this.onSwitchTab,
  });

  final VoidCallback? onBack;
  final ValueChanged<int>? onSwitchTab;

  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  static const _mediaChannel = MethodChannel('com.example.aap/media');

  PatientProfileData? _profile;
  bool _loading = true;
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await PatientService.instance.fetchMyProfile();
      if (!mounted) return;
      setState(() {
        _profile = data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      final user = SessionManager.instance.currentUser;
      setState(() {
        _profile ??= PatientProfileData(
          uhid: '',
          name: user?.fullName ?? 'Patient',
          email: user?.email ?? '',
          phone: user?.phone ?? '',
          age: 0,
          gender: 'Male',
          bloodGroup: 'O+',
          avatarUrl: user?.avatarUrl ?? '',
          status: 'Active',
        );
        _loading = false;
      });
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) return 'PT';
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _pickAndUploadAvatar() async {
    try {
      final path = await _mediaChannel.invokeMethod<String>('pickImage');
      if (path == null || path.isEmpty || !mounted) return;
      setState(() => _uploadingAvatar = true);
      final updated = await PatientService.instance.updateMyProfile(
        avatarFile: File(path),
      );
      if (!mounted) return;
      setState(() {
        _profile = updated;
        _uploadingAvatar = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile photo updated successfully'),
          backgroundColor: Color(0xFF0B3B2B),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _uploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _uploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Photo picker requires a full app rebuild (stop & run again)',
          ),
          backgroundColor: Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() => _uploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? 'Could not pick image (${e.code})'),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openEditProfileSheet() async {
    final current = _profile;
    final nameCtrl = TextEditingController(text: current?.name ?? '');
    final emailCtrl = TextEditingController(text: current?.email ?? '');
    final phoneCtrl = TextEditingController(text: current?.phone ?? '');
    final ageCtrl = TextEditingController(
      text: (current != null && current.age > 0) ? '${current.age}' : '',
    );
    String gender =
        (current?.gender.isNotEmpty == true) ? current!.gender : 'Male';
    String bloodGroup =
        (current?.bloodGroup.isNotEmpty == true) ? current!.bloodGroup : 'O+';

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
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
                        'Edit Patient Profile',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F291E),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _SheetField(controller: nameCtrl, label: 'Full Name'),
                  const SizedBox(height: 10),
                  _SheetField(
                    controller: emailCtrl,
                    label: 'Email Address',
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 10),
                  _SheetField(
                    controller: phoneCtrl,
                    label: 'Phone Number',
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _SheetField(
                          controller: ageCtrl,
                          label: 'Age',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue:
                              ['Male', 'Female', 'Other'].contains(gender)
                                  ? gender
                                  : 'Male',
                          decoration: InputDecoration(
                            labelText: 'Gender',
                            filled: true,
                            fillColor: const Color(0xFFFAF4E6),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: Color(0xFFDCEAE6)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: Color(0xFFDCEAE6)),
                            ),
                          ),
                          items: const ['Male', 'Female', 'Other']
                              .map(
                                (g) =>
                                    DropdownMenuItem(value: g, child: Text(g)),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => gender = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: [
                      'O+',
                      'O-',
                      'A+',
                      'A-',
                      'B+',
                      'B-',
                      'AB+',
                      'AB-',
                    ].contains(bloodGroup)
                        ? bloodGroup
                        : 'O+',
                    decoration: InputDecoration(
                      labelText: 'Blood Group',
                      filled: true,
                      fillColor: const Color(0xFFFAF4E6),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: Color(0xFFDCEAE6)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: Color(0xFFDCEAE6)),
                      ),
                    ),
                    items: const [
                      'O+',
                      'O-',
                      'A+',
                      'A-',
                      'B+',
                      'B-',
                      'AB+',
                      'AB-',
                    ]
                        .map(
                          (b) => DropdownMenuItem(value: b, child: Text(b)),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setModalState(() => bloodGroup = v);
                      }
                    },
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0B3B2B),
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
          ),
        );
      },
    );

    if (saved == true && mounted) {
      try {
        final updated = await PatientService.instance.updateMyProfile(
          name: nameCtrl.text.trim().isNotEmpty ? nameCtrl.text.trim() : null,
          email:
              emailCtrl.text.trim().isNotEmpty ? emailCtrl.text.trim() : null,
          phone: phoneCtrl.text.trim(),
          age: ageCtrl.text.trim().isNotEmpty ? ageCtrl.text.trim() : null,
          gender: gender,
          bloodGroup: bloodGroup,
        );
        if (!mounted) return;
        setState(() => _profile = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Color(0xFF0B3B2B),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showInfoSheet(String title, String body) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F291E),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                body,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Color(0xFF475569),
                ),
              ),
            ],
          ),
        );
      },
    );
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

    if (confirm == true) {
      await AuthService.instance.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _openChangePasswordSheet() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errorText;
    bool saving = false;

    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Change Password',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F291E),
                ),
              ),
              const SizedBox(height: 12),
              if (errorText != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    errorText!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                ),
              _SheetField(
                controller: currentCtrl,
                label: 'Current Password',
              ),
              const SizedBox(height: 10),
              _SheetField(
                controller: newCtrl,
                label: 'New Password (min 6 chars)',
              ),
              const SizedBox(height: 10),
              _SheetField(
                controller: confirmCtrl,
                label: 'Confirm New Password',
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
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
                          setModalState(() => saving = true);
                          try {
                            await PatientService.instance.changePassword(
                              currentPassword: currentCtrl.text.trim(),
                              newPassword: newCtrl.text.trim(),
                            );
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop(true);
                          } on ApiException catch (e) {
                            setModalState(() {
                              saving = false;
                              errorText = e.message;
                            });
                          } catch (_) {
                            setModalState(() {
                              saving = false;
                              errorText = 'Failed to update password.';
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B3B2B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    saving ? 'Updating...' : 'Update Password',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password changed successfully'),
          backgroundColor: Color(0xFF0B3B2B),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _avatarFallback(String displayName) {
    return Center(
      child: Text(
        _initials(displayName),
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: Color(0xFF0B3B2B),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    final user = SessionManager.instance.currentUser;
    final displayName = p?.name.isNotEmpty == true
        ? p!.name
        : (user?.fullName.isNotEmpty == true ? user!.fullName : 'Patient');
    final uhidText = p?.uhid.isNotEmpty == true ? p!.uhid : 'Registered Patient';
    final emailText = p?.email.isNotEmpty == true
        ? p!.email
        : (user?.email.isNotEmpty == true ? user!.email : 'Not set');
    final phoneText = p?.phone.isNotEmpty == true ? p!.phone : 'Not set';
    final ageText = (p != null && p.age > 0) ? '${p.age} Yrs' : '—';
    final genderText = p?.gender.isNotEmpty == true ? p!.gender : '—';
    final bloodText = p?.bloodGroup.isNotEmpty == true ? p!.bloodGroup : '—';
    final avatarUrl = ApiConfig.resolveMediaUrl(
      p?.avatarUrl.isNotEmpty == true ? p!.avatarUrl : (user?.avatarUrl ?? ''),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFFAF4E6),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF0B3B2B)),
            )
          : RefreshIndicator(
              color: const Color(0xFF0B3B2B),
              onRefresh: _loadProfile,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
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
                                Color(0xFF0B3B2B),
                                Color(0xFF0D9488),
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
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.08),
                                ),
                              ),
                              Positioned(
                                bottom: 10,
                                left: -24,
                                child: CircleAvatar(
                                  radius: 40,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.08),
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(8, 10, 12, 0),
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
                              border:
                                  Border.all(color: const Color(0xFFEDE4D3)),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0B3B2B)
                                      .withValues(alpha: 0.08),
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
                                        color: const Color(0xFFC5EFE7),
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
                                                color: Color(0xFF0B3B2B),
                                              ),
                                            )
                                          : avatarUrl.isNotEmpty
                                              ? Image.network(
                                                  avatarUrl,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      _avatarFallback(
                                                    displayName,
                                                  ),
                                                )
                                              : _avatarFallback(displayName),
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
                                  displayName,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 20.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F291E),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  uhidText,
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
                                    color: const Color(0xFFECEFE4),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const CircleAvatar(
                                        radius: 3.5,
                                        backgroundColor: Color(0xFF0B3B2B),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${p?.status ?? 'Active'} · Registered Patient',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF0B3B2B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Divider(
                                  color: Color(0xFFEBF3F0),
                                  height: 1,
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _MiniStat(
                                        label: 'Age',
                                        value: ageText,
                                      ),
                                    ),
                                    const _StatDivider(),
                                    Expanded(
                                      child: _MiniStat(
                                        label: 'Gender',
                                        value: genderText,
                                      ),
                                    ),
                                    const _StatDivider(),
                                    Expanded(
                                      child: _MiniStat(
                                        label: 'Blood Group',
                                        value: bloodText,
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

                    // Personal Details Card
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFEDE4D3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Personal Details',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F291E),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: _openEditProfileSheet,
                                  child: const Text(
                                    'Edit',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0B3B2B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            _ProfileInfoRow(
                              icon: Icons.person_rounded,
                              label: 'Full Name',
                              value: displayName,
                            ),
                            const SizedBox(height: 12),
                            _ProfileInfoRow(
                              icon: Icons.badge_rounded,
                              label: 'Patient ID (UHID)',
                              value: uhidText,
                            ),
                            const SizedBox(height: 12),
                            _ProfileInfoRow(
                              icon: Icons.phone_in_talk_rounded,
                              label: 'Phone',
                              value: phoneText,
                            ),
                            const SizedBox(height: 12),
                            _ProfileInfoRow(
                              icon: Icons.email_rounded,
                              label: 'Email',
                              value: emailText,
                            ),
                            const SizedBox(height: 12),
                            _ProfileInfoRow(
                              icon: Icons.cake_rounded,
                              label: 'Age & Gender',
                              value: '$ageText · $genderText',
                            ),
                            const SizedBox(height: 12),
                            _ProfileInfoRow(
                              icon: Icons.bloodtype_rounded,
                              label: 'Blood Group',
                              value: bloodText,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Quick Actions & Account Card
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFEDE4D3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(left: 4, bottom: 8),
                              child: Text(
                                'Account & Services',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F291E),
                                ),
                              ),
                            ),
                            _ProfileMenuRow(
                              icon: Icons.edit_rounded,
                              label: 'Edit Profile Details',
                              onTap: _openEditProfileSheet,
                            ),
                            const _RowDivider(),
                            _ProfileMenuRow(
                              icon: Icons.photo_camera_rounded,
                              label: 'Change Profile Photo',
                              onTap: _pickAndUploadAvatar,
                            ),
                            const _RowDivider(),
                            _ProfileMenuRow(
                              icon: Icons.lock_outline_rounded,
                              label: 'Change Password',
                              onTap: _openChangePasswordSheet,
                            ),
                            const _RowDivider(),
                            _ProfileMenuRow(
                              icon: Icons.medical_information_rounded,
                              label: 'Medical History & Records',
                              onTap: () => widget.onSwitchTab?.call(2),
                            ),
                            const _RowDivider(),
                            _ProfileMenuRow(
                              icon: Icons.calendar_month_rounded,
                              label: 'Book Appointment',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const Scaffold(
                                      body: OurDoctorsScreen(),
                                    ),
                                  ),
                                );
                              },
                            ),
                            const _RowDivider(),
                            _ProfileMenuRow(
                              icon: Icons.support_agent_rounded,
                              label: '24x7 Support',
                              onTap: () => _showInfoSheet(
                                '24x7 Patient Support',
                                'Helpline: +91 1800-123-4567\nEmail: support@bhujenterprises.com\nOPD Desk: Mon – Sat, 08:00 AM – 08:00 PM',
                              ),
                            ),
                            const _RowDivider(),
                            _ProfileMenuRow(
                              icon: Icons.info_outline_rounded,
                              label: 'About Us',
                              onTap: () => _showInfoSheet(
                                'BHUJ ENTERPRISES Hospital',
                                'Delivering Better Healthcare & Brighter Tomorrow with modern diagnostics, specialist OPD consultations, and digital health records.',
                              ),
                            ),
                            const _RowDivider(),
                            _ProfileMenuRow(
                              icon: Icons.logout_rounded,
                              label: 'Logout',
                              isDanger: true,
                              onTap: _confirmLogout,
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
            color: Color(0xFF0F291E),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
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
      color: const Color(0xFFEDE4D3),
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
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFEBF7F3),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: const Color(0xFF0B3B2B)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13.8,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F291E),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDanger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final fg = isDanger ? const Color(0xFFDC2626) : const Color(0xFF0F291E);
    final bg = isDanger ? const Color(0xFFFEE2E2) : const Color(0xFFE8F7F2);
    final iconFg =
        isDanger ? const Color(0xFFDC2626) : const Color(0xFF0B3B2B);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 20, color: iconFg),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color:
                  isDanger ? const Color(0xFFEF4444) : const Color(0xFF64748B),
            ),
          ],
        ),
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 58,
      endIndent: 8,
      color: Color(0xFFF0F6F4),
    );
  }
}

class _SheetField extends StatelessWidget {
  const _SheetField({
    required this.controller,
    required this.label,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: const Color(0xFFFAF4E6),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDCEAE6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDCEAE6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF0B3B2B), width: 1.5),
        ),
      ),
    );
  }
}
