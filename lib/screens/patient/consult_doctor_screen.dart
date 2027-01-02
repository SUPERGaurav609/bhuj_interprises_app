import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../../services/patient_service.dart';
import 'doctor_details_screen.dart';

const Color _kCreamBg = Color(0xFFF0F7F5);
const Color _kCardBg = Color(0xFFFFFFFF);
const Color _kCardBorder = Color(0xFFE4EFEC);
const Color _kForestGreen = Color(0xFF00A878);
const Color _kCrimsonRed = Color(0xFFC8261D);
const Color _kInkText = Color(0xFF0B1315);
const Color _kMutedText = Color(0xFF5C6D70);

class ConsultDoctorScreen extends StatefulWidget {
  const ConsultDoctorScreen({super.key});

  @override
  State<ConsultDoctorScreen> createState() => _ConsultDoctorScreenState();
}

class _ConsultDoctorScreenState extends State<ConsultDoctorScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedDept = 'All';
  bool _isLoading = true;
  String? _error;
  List<PublicDoctorItem> _doctors = const [];

  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDoctors() async {
    if (!mounted) return;
    setState(() {
      _isLoading = _doctors.isEmpty;
      _error = null;
    });
    try {
      final list = await PatientService.instance.fetchDoctors();
      if (!mounted) return;
      setState(() {
        _doctors = list;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load doctors.';
        _isLoading = false;
      });
    }
  }

  List<String> get _departments {
    final set = <String>{'All'};
    for (final d in _doctors) {
      if (d.department.trim().isNotEmpty) {
        set.add(d.department.trim());
      }
    }
    return set.toList();
  }

  String _initials(String name) {
    final parts = name
        .replaceAll(RegExp(r'^Dr\.?\s*', caseSensitive: false), '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'DR';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _callDoctor(PublicDoctorItem doctor) async {
    final phone = doctor.phone.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${doctor.name} has no phone number listed.')),
      );
      return;
    }
    try {
      final launched = await launchUrl(
        Uri(scheme: 'tel', path: phone),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open dialer for $phone')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open dialer for $phone')),
        );
      }
    }
  }

  void _openChat(PublicDoctorItem doctor) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _DoctorChatScreen(
          doctor: doctor,
          initials: _initials(doctor.name),
          onCall: () => _callDoctor(doctor),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = _doctors.where((d) {
      final matchDept = _selectedDept == 'All' || d.department == _selectedDept;
      final matchSearch =
          q.isEmpty ||
          d.name.toLowerCase().contains(q) ||
          d.specialization.toLowerCase().contains(q) ||
          d.department.toLowerCase().contains(q);
      return matchDept && matchSearch;
    }).toList();

    return Scaffold(
      backgroundColor: _kCreamBg,
      appBar: AppBar(
        backgroundColor: _kCardBg,
        foregroundColor: _kInkText,
        elevation: 0,
        title: const Text(
          'Consult a Doctor',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: _kCardBg,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Search doctor or specialty to consult...',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _kMutedText,
                    ),
                    filled: true,
                    fillColor: _kCreamBg,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _kCardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _kCardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _departments.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, idx) {
                      final dept = _departments[idx];
                      final selected = _selectedDept == dept;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedDept = dept),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? _kForestGreen : _kCreamBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: selected ? _kForestGreen : _kCardBorder,
                            ),
                          ),
                          child: Text(
                            dept,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: selected ? Colors.white : _kInkText,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _kForestGreen),
                  )
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error!,
                          style: const TextStyle(color: _kCrimsonRed),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: _loadDoctors,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : filtered.isEmpty
                ? const Center(
                    child: Text(
                      'No doctors available to consult.',
                      style: TextStyle(color: _kMutedText),
                    ),
                  )
                : RefreshIndicator(
                    color: _kForestGreen,
                    onRefresh: _loadDoctors,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, idx) {
                        final doc = filtered[idx];
                        final avatar = ApiConfig.resolveMediaUrl(doc.avatarUrl);
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _kCardBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: _kCardBorder),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFE3F7EF),
                                  shape: BoxShape.circle,
                                ),
                                clipBehavior: Clip.antiAlias,
                                alignment: Alignment.center,
                                child: avatar.isNotEmpty
                                    ? Image.network(
                                        avatar,
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Text(
                                          _initials(doc.name),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: _kForestGreen,
                                          ),
                                        ),
                                      )
                                    : Text(
                                        _initials(doc.name),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: _kForestGreen,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      doc.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: _kInkText,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${doc.specialization} · ${doc.department}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: _kMutedText,
                                      ),
                                    ),
                                    if (doc.hospitalName.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        doc.hospitalName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: _kForestGreen,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: 'Call doctor',
                                onPressed: () => _callDoctor(doc),
                                style: IconButton.styleFrom(
                                  backgroundColor: const Color(0xFFE3F7EF),
                                  foregroundColor: _kForestGreen,
                                ),
                                icon: const Icon(Icons.call_rounded, size: 20),
                              ),
                              const SizedBox(width: 6),
                              ElevatedButton.icon(
                                onPressed: () => _openChat(doc),
                                icon: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 16,
                                ),
                                label: const Text('Chat'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _kForestGreen,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({
    required this.text,
    required this.isUser,
    required this.time,
  });

  final String text;
  final bool isUser;
  final String time;
}

class _DoctorChatScreen extends StatefulWidget {
  const _DoctorChatScreen({
    required this.doctor,
    required this.initials,
    required this.onCall,
  });

  final PublicDoctorItem doctor;
  final String initials;
  final VoidCallback onCall;

  @override
  State<_DoctorChatScreen> createState() => _DoctorChatScreenState();
}

class _DoctorChatScreenState extends State<_DoctorChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];

  @override
  void initState() {
    super.initState();
    _messages.add(
      _ChatMessage(
        text:
            'Hello! I am ${widget.doctor.name} (${widget.doctor.specialization}). Tell me your symptoms or health concern so I can guide you.',
        isUser: false,
        time: _nowLabel(),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _nowLabel() {
    final now = TimeOfDay.now();
    final hour = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final min = now.minute.toString().padLeft(2, '0');
    final period = now.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$min $period';
  }

  void _sendMessage([String? preset]) {
    final text = (preset ?? _messageController.text).trim();
    if (text.isEmpty) return;
    if (preset == null) _messageController.clear();

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true, time: _nowLabel()));
    });
    _scrollToBottom();

    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            text:
                'Thank you for sharing. Based on "$text", I recommend a quick ${widget.doctor.department} checkup (Fee: ₹${widget.doctor.fee}). You can call my clinic or tap "Book Visit" above to reserve a slot.',
            isUser: false,
            time: _nowLabel(),
          ),
        );
      });
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _openBooking() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DoctorDetailsScreen(
          doctor: DoctorDetailsArgs(
            name: widget.doctor.name,
            specialty: widget.doctor.specialization,
            department: widget.doctor.department,
            qualifications: widget.doctor.qualifications,
            rating: '4.8',
            initials: widget.initials,
            avatarBg: const Color(0xFFE3F7EF),
            avatarFg: _kForestGreen,
            fee: widget.doctor.fee,
            room: widget.doctor.room,
            schedule: widget.doctor.schedule,
            avatarUrl: widget.doctor.avatarUrl,
            about:
                'Experienced ${widget.doctor.specialization} in ${widget.doctor.department} · ${widget.doctor.schedule}.',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final avatar = ApiConfig.resolveMediaUrl(widget.doctor.avatarUrl);
    const quickPrompts = [
      'Fever & cold',
      'Prescription doubt',
      'Lab report query',
      'Follow-up checkup',
    ];

    return Scaffold(
      backgroundColor: _kCreamBg,
      appBar: AppBar(
        backgroundColor: _kForestGreen,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Color(0xFFE3F7EF),
                shape: BoxShape.circle,
              ),
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.center,
              child: avatar.isNotEmpty
                  ? Image.network(
                      avatar,
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Text(
                        widget.initials,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: _kForestGreen,
                        ),
                      ),
                    )
                  : Text(
                      widget.initials,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _kForestGreen,
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.doctor.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    widget.doctor.specialization,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFFD0E3DA),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Call doctor',
            onPressed: widget.onCall,
            icon: const Icon(Icons.call_rounded),
          ),
          TextButton(
            onPressed: _openBooking,
            child: const Text(
              'Book Visit',
              style: TextStyle(
                color: Color(0xFFF0F7F5),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, idx) {
                final msg = _messages[idx];
                return Align(
                  alignment:
                      msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.78,
                    ),
                    decoration: BoxDecoration(
                      color: msg.isUser ? _kForestGreen : _kCardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: msg.isUser
                          ? null
                          : Border.all(color: _kCardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          msg.text,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.35,
                            color: msg.isUser ? Colors.white : _kInkText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          msg.time,
                          style: TextStyle(
                            fontSize: 10,
                            color: msg.isUser
                                ? const Color(0xFFD0E3DA)
                                : _kMutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: quickPrompts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final prompt = quickPrompts[idx];
                return ActionChip(
                  label: Text(
                    prompt,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _kForestGreen,
                    ),
                  ),
                  backgroundColor: _kCardBg,
                  side: const BorderSide(color: _kCardBorder),
                  onPressed: () => _sendMessage(prompt),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Container(
            color: _kCardBg,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: 'Write your symptoms or question...',
                      filled: true,
                      fillColor: _kCreamBg,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: _kCardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: _kCardBorder),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _sendMessage,
                  style: IconButton.styleFrom(
                    backgroundColor: _kForestGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(12),
                  ),
                  icon: const Icon(Icons.send_rounded, size: 20),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
