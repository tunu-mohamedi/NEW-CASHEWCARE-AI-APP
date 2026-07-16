import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../backend/scan_storage_service.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../features/leaf_ai/models/scan_record.dart';

// ── Colours (match app theme) ────────────────────────────────────────────────
const _primary = Color(0xFFC8780A);
const _accent  = Color(0xFFDDA028);

// ── Officer model (read from .env at call-site) ──────────────────────────────
class _Officer {
  final String name;
  final String whatsapp; // international, no +
  final String phone;    // international, no +

  const _Officer({
    required this.name,
    required this.whatsapp,
    required this.phone,
  });
}

List<_Officer> _loadOfficers() => [
      _Officer(
        name:      dotenv.get('OFFICER1_NAME',      fallback: 'Agricultural Officer 1'),
        whatsapp:  dotenv.get('OFFICER1_WHATSAPP',  fallback: ''),
        phone:     dotenv.get('OFFICER1_PHONE',     fallback: ''),
      ),
      _Officer(
        name:      dotenv.get('OFFICER2_NAME',      fallback: 'Agricultural Officer 2'),
        whatsapp:  dotenv.get('OFFICER2_WHATSAPP',  fallback: ''),
        phone:     dotenv.get('OFFICER2_PHONE',     fallback: ''),
      ),
    ];

// ── Screen ───────────────────────────────────────────────────────────────────
class SpecialistScreen extends ConsumerStatefulWidget {
  const SpecialistScreen({super.key});

  @override
  ConsumerState<SpecialistScreen> createState() => _SpecialistScreenState();
}

class _SpecialistScreenState extends ConsumerState<SpecialistScreen> {
  late List<_Officer> _officers;
  ScanRecord? _latestScan;
  String _uid = '';
  String _profileName  = '';
  String _profilePhone = '';

  // Callback form controllers
  final _nameCtrl    = TextEditingController();
  String _callbackPhone = '';
  final _msgCtrl     = TextEditingController();
  final _formKey     = GlobalKey<FormState>();
  bool  _submitting  = false;
  String? _selectedOfficer;

  @override
  void initState() {
    super.initState();
    _officers = _loadOfficers();
    _loadData();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  void _loadData() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    setState(() => _uid = uid);

    if (uid.isEmpty) return;

    final scans = ScanStorageService.instance.getUserScans(uid);
    setState(() {
      _latestScan = scans.isNotEmpty ? scans.first : null;
    });

    // Pre-fill callback form from Firestore profile
    FirebaseFirestore.instance.collection('users').doc(uid).get().then((doc) {
      if (!mounted) return;
      final data = doc.data() ?? {};
      setState(() {
        _profileName  = (data['fullName']  as String?) ?? '';
        _profilePhone = (data['phone']     as String?) ?? '';
        _nameCtrl.text  = _profileName;
      });
    });
  }

  // ── WhatsApp ──────────────────────────────────────────────────────────────
  String _buildWhatsAppText(_Officer officer) {
    final scan = _latestScan;
    if (scan == null || scan.disease == null) {
      return 'whatsapp_prefill_no_scan'.tr();
    }
    final pct  = ((scan.confidence ?? 0) * 100).toStringAsFixed(1);
    final img  = scan.imageUrl ?? '';
    return 'whatsapp_prefill'.tr(namedArgs: {
      'disease':    scan.disease!,
      'confidence': pct,
      'imageUrl':   img.isNotEmpty ? img : 'N/A',
    });
  }

  Future<void> _openWhatsApp(_Officer officer) async {
    await _logContact(officer, 'whatsapp');
    final text = Uri.encodeComponent(_buildWhatsAppText(officer));
    final wa   = Uri.parse('https://wa.me/${officer.whatsapp}?text=$text');
    if (!await launchUrl(wa, mode: LaunchMode.externalApplication)) {
      // WhatsApp not installed — fall back to copying number and snackbar
      if (!mounted) return;
      await Clipboard.setData(ClipboardData(text: '+${officer.whatsapp}'));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('whatsapp_not_available'.tr())),
      );
    }
  }

  // ── Phone call ────────────────────────────────────────────────────────────
  Future<void> _openCall(_Officer officer) async {
    await _logContact(officer, 'call');
    final uri = Uri.parse('tel:+${officer.phone}');
    if (!await launchUrl(uri)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('call_failed'.tr())),
      );
    }
  }

  // ── Activity log ──────────────────────────────────────────────────────────
  Future<void> _logContact(_Officer officer, String method) async {
    if (_uid.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('activity_logs').add({
        'uid':        _uid,
        'type':       'specialist_contact',
        'method':     method,
        'officer':    officer.name,
        'scanId':     _latestScan?.id,
        'disease':    _latestScan?.disease,
        'confidence': _latestScan?.confidence,
        'createdAt':  FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Non-fatal — contact still proceeds
    }
  }

  // ── Callback form submit ──────────────────────────────────────────────────
  Future<void> _submitCallback() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final scan = _latestScan;
      await FirebaseFirestore.instance.collection('support_requests').add({
        'uid':           _uid,
        'name':          _nameCtrl.text.trim(),
        'phone':         _callbackPhone,
        'message':       _msgCtrl.text.trim(),
        'officerChosen': _selectedOfficer,
        'latestScanId':  scan?.id,
        'latestDisease': scan?.disease,
        'confidence':    scan?.confidence,
        'imageUrl':      scan?.imageUrl,
        'status':        'pending',
        'createdAt':     FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _msgCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('callback_sent'.tr()),
          backgroundColor: _primary,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 8),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text('specialist_contact'.tr()),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/dashboard'),
        ),
      ),
      body: RefreshIndicator(
        color: _primary,
        onRefresh: () async {
          _loadData();
          await Future.delayed(const Duration(milliseconds: 300));
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          children: [
            // ── Latest scan attachment banner ──────────────────────────────
            if (_latestScan != null && _latestScan!.disease != null)
              _ScanAttachCard(scan: _latestScan!)
            else
              _NoScanHint(),

            const SizedBox(height: 20),

            // ── Officer cards ─────────────────────────────────────────────
            Text(
              'officer_contact'.tr(),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            ..._officers.map((o) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _OfficerCard(
                    officer: o,
                    onWhatsApp: () => _openWhatsApp(o),
                    onCall:     () => _openCall(o),
                  ),
                )),

            const SizedBox(height: 8),
            const Divider(),
            const SizedBox(height: 12),

            // ── Callback form ─────────────────────────────────────────────
            Text(
              'request_callback'.tr(),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            _CallbackForm(
              formKey:          _formKey,
              nameCtrl:         _nameCtrl,
              onPhoneChanged:   (v) => _callbackPhone = v,
              msgCtrl:          _msgCtrl,
              officers:         _officers,
              selectedOfficer:  _selectedOfficer,
              onOfficerChanged: (v) => setState(() => _selectedOfficer = v),
              submitting:       _submitting,
              onSubmit:         _submitCallback,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Latest scan attachment card ───────────────────────────────────────────────
class _ScanAttachCard extends StatelessWidget {
  final ScanRecord scan;
  const _ScanAttachCard({required this.scan});

  @override
  Widget build(BuildContext context) {
    final pct = ((scan.confidence ?? 0) * 100).toStringAsFixed(1);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          // Thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: scan.imageUrl != null && scan.imageUrl!.isNotEmpty
                ? Image.network(
                    scan.imageUrl!,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _FallbackThumb(),
                  )
                : _FallbackThumb(),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.attach_file_rounded,
                        color: _primary, size: 15),
                    const SizedBox(width: 4),
                    Text(
                      'attach_latest_scan'.tr(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  scan.disease ?? '',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${'confidence'.tr()}: $pct%',
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6)),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.check_circle_rounded,
                color: _accent, size: 18),
          ),
        ],
      ),
    );
  }
}

class _FallbackThumb extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: _primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.eco_rounded, color: _primary, size: 28),
    );
  }
}

class _NoScanHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.4),
              size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'no_scan_for_attach'.tr(),
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.55),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Officer contact card ──────────────────────────────────────────────────────
class _OfficerCard extends StatelessWidget {
  final _Officer officer;
  final VoidCallback onWhatsApp;
  final VoidCallback onCall;
  const _OfficerCard({
    required this.officer,
    required this.onWhatsApp,
    required this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.07),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_primary, _accent],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        officer.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '+${officer.phone}',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Actions
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    icon: Icons.chat_rounded,
                    label: 'chat_on_whatsapp'.tr(),
                    color: const Color(0xFF25D366),
                    onTap: onWhatsApp,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionButton(
                    icon: Icons.call_rounded,
                    label: 'call_officer'.tr(),
                    color: _primary,
                    onTap: onCall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Callback form ─────────────────────────────────────────────────────────────
class _CallbackForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameCtrl;
  final ValueChanged<String> onPhoneChanged;
  final TextEditingController msgCtrl;
  final List<_Officer> officers;
  final String? selectedOfficer;
  final ValueChanged<String?> onOfficerChanged;
  final bool submitting;
  final VoidCallback onSubmit;

  const _CallbackForm({
    required this.formKey,
    required this.nameCtrl,
    required this.onPhoneChanged,
    required this.msgCtrl,
    required this.officers,
    required this.selectedOfficer,
    required this.onOfficerChanged,
    required this.submitting,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Form(
      key: formKey,
      child: Column(
        children: [
          _FormField(
            controller: nameCtrl,
            label: 'callback_name'.tr(),
            icon: Icons.person_outline_rounded,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'required_field'.tr() : null,
          ),
          const SizedBox(height: 12),
          IntlPhoneField(
            decoration: InputDecoration(
              labelText: 'callback_phone'.tr(),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
            initialCountryCode: 'TZ',
            onChanged: (phone) => onPhoneChanged(phone.completeNumber),
            validator: (v) =>
                (v == null || v.number.isEmpty) ? 'required_field'.tr() : null,
          ),
          const SizedBox(height: 12),
          // Officer dropdown
          DropdownButtonFormField<String>(
            value: selectedOfficer,
            decoration: InputDecoration(
              labelText: 'callback_officer_optional'.tr(),
              prefixIcon: const Icon(Icons.person_search_outlined),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14),
            ),
            items: [
              DropdownMenuItem(value: null, child: Text('— ${'cancel'.tr()} —')),
              ...officers.map((o) => DropdownMenuItem(
                    value: o.name,
                    child: Text(o.name),
                  )),
            ],
            onChanged: onOfficerChanged,
          ),
          const SizedBox(height: 12),
          _FormField(
            controller: msgCtrl,
            label: 'callback_message'.tr(),
            icon: Icons.message_outlined,
            maxLines: 3,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'required_field'.tr() : null,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              icon: submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(
                submitting ? '...' : 'callback_submit'.tr(),
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold),
              ),
              onPressed: submitting ? null : onSubmit,
            ),
          ),
        ],
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final int maxLines;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _FormField({
    required this.controller,
    required this.label,
    required this.icon,
    this.maxLines = 1,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
