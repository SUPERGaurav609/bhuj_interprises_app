import 'package:flutter/material.dart';
import '../../core/session/session_manager.dart';
import '../../services/lab_service.dart';

class _SubscreenHeader extends StatelessWidget {
  const _SubscreenHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF008F6B), Color(0xFF00A878), Color(0xFF00A878)],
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
            right: -16,
            top: 4,
            child: Icon(
              Icons.hexagon_outlined,
              size: 86,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
            child: Row(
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
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 1. Personal Details Screen
class LabPersonalDetailsScreen extends StatefulWidget {
  const LabPersonalDetailsScreen({super.key});

  @override
  State<LabPersonalDetailsScreen> createState() =>
      _LabPersonalDetailsScreenState();
}

class _LabPersonalDetailsScreenState extends State<LabPersonalDetailsScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = SessionManager.instance.currentUser;
    _nameCtrl.text = user?.fullName ?? '';
    _phoneCtrl.text = user?.phone ?? '';
    _emailCtrl.text = user?.email ?? '';
    _addressCtrl.text = user?.department ?? '';
  }

  Future<void> _saveDetails() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await LabService.instance.updateMyProfile(
        fullName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        department: _addressCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF00A878),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: const Text(
            'Personal details saved successfully',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F5),
      body: Column(
        children: [
          const _SubscreenHeader(title: 'Personal Details'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE4EFEC)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0B0B2B23),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD9F3FC),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFBAE6FD),
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            size: 36,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                SessionManager.instance.currentUser?.fullName ??
                                    'Lab Technician',
                                style: const TextStyle(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0B1315),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                SessionManager
                                        .instance.currentUser?.designation ??
                                    'Lab Technician',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF5C6D70),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE4EFEC)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0B0B2B23),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _LabeledField(
                          label: 'Full Name',
                          icon: Icons.person_outline_rounded,
                          controller: _nameCtrl,
                        ),
                        const SizedBox(height: 14),
                        _LabeledField(
                          label: 'Phone Number',
                          icon: Icons.phone_outlined,
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 14),
                        _LabeledField(
                          label: 'Email Address',
                          icon: Icons.email_outlined,
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 14),
                        _LabeledField(
                          label: 'Department',
                          icon: Icons.biotech_outlined,
                          controller: _addressCtrl,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _saveDetails,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF009B70),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shadowColor: const Color(0x40009B72),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      child: const Text(
                        'Save Changes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 2. Department Screen
class LabDepartmentScreen extends StatelessWidget {
  const LabDepartmentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F5),
      body: Column(
        children: [
          const _SubscreenHeader(title: 'Department'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFD5F4EA), Color(0xFFEBFBF6)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFBBEAD9)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: const Color(0xFF009B70),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.biotech_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (SessionManager.instance.currentUser?.department
                                            .isNotEmpty ==
                                        true)
                                    ? SessionManager
                                        .instance.currentUser!.department
                                    : 'Pathology & Diagnostics',
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0B1315),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${SessionManager.instance.currentUser?.designation.isNotEmpty == true ? SessionManager.instance.currentUser!.designation : 'Lab Technician'} • ${SessionManager.instance.currentUser?.hospitalName.isNotEmpty == true ? SessionManager.instance.currentUser!.hospitalName : 'BHUJ ENTERPRISES'}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF5C6D70),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE4EFEC)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0B0B2B23),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Assignment Details',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0B1315),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _DetailTileRow(
                          icon: Icons.badge_outlined,
                          label: 'Designation',
                          value: SessionManager.instance.currentUser?.designation
                                      .isNotEmpty ==
                                  true
                              ? SessionManager
                                  .instance.currentUser!.designation
                              : 'Lab Technician',
                        ),
                        const SizedBox(height: 12),
                        _DetailTileRow(
                          icon: Icons.biotech_outlined,
                          label: 'Department',
                          value: SessionManager.instance.currentUser?.department
                                      .isNotEmpty ==
                                  true
                              ? SessionManager.instance.currentUser!.department
                              : 'Pathology',
                        ),
                        const SizedBox(height: 12),
                        _DetailTileRow(
                          icon: Icons.local_hospital_outlined,
                          label: 'Hospital / Branch',
                          value: SessionManager.instance.currentUser?.hospitalName
                                      .isNotEmpty ==
                                  true
                              ? SessionManager
                                  .instance.currentUser!.hospitalName
                              : 'BHUJ ENTERPRISES',
                        ),
                        const SizedBox(height: 12),
                        _DetailTileRow(
                          icon: Icons.verified_user_outlined,
                          label: 'Account Status',
                          value: SessionManager.instance.currentUser?.status ??
                              'Active',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 3. Change Password Screen
class LabChangePasswordScreen extends StatefulWidget {
  const LabChangePasswordScreen({super.key});

  @override
  State<LabChangePasswordScreen> createState() =>
      _LabChangePasswordScreenState();
}

class _LabChangePasswordScreenState extends State<LabChangePasswordScreen> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _hideCurrent = true;
  bool _hideNew = true;
  bool _hideConfirm = true;
  bool _saving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_currentCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFDC2626),
          content: Text('Please enter your current password'),
        ),
      );
      return;
    }
    if (_newCtrl.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFDC2626),
          content: Text('New password must be at least 6 characters'),
        ),
      );
      return;
    }
    if (_newCtrl.text != _confirmCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: const Text(
            'New password and confirm password must match',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await LabService.instance.changePassword(
        currentPassword: _currentCtrl.text.trim(),
        newPassword: _newCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF00A878),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: const Text(
            'Password updated successfully',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F5),
      body: Column(
        children: [
          const _SubscreenHeader(title: 'Change Password'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE4EFEC)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0B0B2B23),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Update Your Account Password',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0B1315),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Use at least 8 characters with letters and numbers.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF5C6D70),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _PasswordField(
                          label: 'Current Password',
                          controller: _currentCtrl,
                          obscure: _hideCurrent,
                          onToggle: () =>
                              setState(() => _hideCurrent = !_hideCurrent),
                        ),
                        const SizedBox(height: 14),
                        _PasswordField(
                          label: 'New Password',
                          controller: _newCtrl,
                          obscure: _hideNew,
                          onToggle: () => setState(() => _hideNew = !_hideNew),
                        ),
                        const SizedBox(height: 14),
                        _PasswordField(
                          label: 'Confirm New Password',
                          controller: _confirmCtrl,
                          obscure: _hideConfirm,
                          onToggle: () =>
                              setState(() => _hideConfirm = !_hideConfirm),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF009B70),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shadowColor: const Color(0x40009B72),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      child: Text(
                        _saving ? 'Updating...' : 'Update Password',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 4. About App Screen
class LabAboutAppScreen extends StatelessWidget {
  const LabAboutAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F5),
      body: Column(
        children: [
          const _SubscreenHeader(title: 'About App'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFE4EFEC)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0B0B2B23),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE3F7EF),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            Icons.science_rounded,
                            size: 38,
                            color: Color(0xFF009B70),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'BHUJ ENTERPRISES',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: Color(0xFF0B1315),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Diagnostic & Pathology Lab Portal',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF5C6D70),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCF6EE),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'Version 1.0.0',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF00A878),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE4EFEC)),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DetailTileRow(
                          icon: Icons.verified_user_outlined,
                          label: 'Certification',
                          value: 'NABL Compliant Diagnostic Lab',
                        ),
                        SizedBox(height: 12),
                        _DetailTileRow(
                          icon: Icons.devices_rounded,
                          label: 'Platform',
                          value: 'Bhuj Healthcare Suite',
                        ),
                        SizedBox(height: 12),
                        _DetailTileRow(
                          icon: Icons.update_rounded,
                          label: 'Last Updated',
                          value: 'December 2026',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 5. Contact Support Screen
class LabContactSupportScreen extends StatefulWidget {
  const LabContactSupportScreen({super.key});

  @override
  State<LabContactSupportScreen> createState() =>
      _LabContactSupportScreenState();
}

class _LabContactSupportScreenState extends State<LabContactSupportScreen> {
  final _messageCtrl = TextEditingController();

  @override
  void dispose() {
    _messageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F5),
      body: Column(
        children: [
          const _SubscreenHeader(title: 'Contact Support'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE4EFEC)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0B0B2B23),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lab IT & Technical Helpdesk',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0B1315),
                          ),
                        ),
                        SizedBox(height: 14),
                        _DetailTileRow(
                          icon: Icons.phone_in_talk_rounded,
                          label: 'Helpline',
                          value: '+91 1800 120 4545',
                        ),
                        SizedBox(height: 12),
                        _DetailTileRow(
                          icon: Icons.email_outlined,
                          label: 'Support Email',
                          value: 'support@bhujenterprises.in',
                        ),
                        SizedBox(height: 12),
                        _DetailTileRow(
                          icon: Icons.schedule_rounded,
                          label: 'Availability',
                          value: '24×7 Diagnostic Lab Support',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE4EFEC)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Raise a Support Ticket',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0B1315),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _messageCtrl,
                          maxLines: 4,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF0B1315),
                          ),
                          decoration: InputDecoration(
                            hintText: 'Describe your issue or query...',
                            hintStyle: const TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF5C6D70),
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF0F7F5),
                            contentPadding: const EdgeInsets.all(14),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFFE4EFEC),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFF00A878),
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        FocusScope.of(context).unfocus();
                        _messageCtrl.clear();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF00A878),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            content: const Text(
                              'Support ticket submitted! Our team will reach out soon.',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.send_rounded, size: 19),
                      label: const Text(
                        'Submit Ticket',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF009B70),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shadowColor: const Color(0x40009B72),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.icon,
    required this.controller,
    this.keyboardType,
    this.maxLines = 1,
  });

  final String label;
  final IconData icon;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF5C6D70),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0B1315),
          ),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 20, color: const Color(0xFF00A878)),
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
              borderSide: const BorderSide(
                color: Color(0xFF00A878),
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.label,
    required this.controller,
    required this.obscure,
    required this.onToggle,
  });

  final String label;
  final TextEditingController controller;
  final bool obscure;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF5C6D70),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0B1315),
          ),
          decoration: InputDecoration(
            prefixIcon: const Icon(
              Icons.lock_outline_rounded,
              size: 20,
              color: Color(0xFF00A878),
            ),
            suffixIcon: IconButton(
              onPressed: onToggle,
              icon: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: const Color(0xFF5C6D70),
              ),
            ),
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
              borderSide: const BorderSide(
                color: Color(0xFF00A878),
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailTileRow extends StatelessWidget {
  const _DetailTileRow({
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFE3F7EF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 19, color: const Color(0xFF00A878)),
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
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF5C6D70),
                ),
              ),
              const SizedBox(height: 2),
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
