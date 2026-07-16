import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../backend/cloudinary_service.dart';
import '../../../backend/scan_storage_service.dart';
import '../../auth/providers/auth_provider.dart';


class ProfileHubScreen extends ConsumerStatefulWidget {
  const ProfileHubScreen({super.key});

  @override
  ConsumerState<ProfileHubScreen> createState() => _ProfileHubScreenState();
}

class _ProfileHubScreenState extends ConsumerState<ProfileHubScreen> {
  bool _uploadingPhoto = false;

  Future<void> _pickPhoto(String uid) async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, maxWidth: 512);
    if (picked == null) return;
    setState(() => _uploadingPhoto = true);
    try {
      final url = await CloudinaryService.instance
          .uploadImage(picked.path, folder: 'profile_photos');
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'photoUrl': url});
      ref.invalidate(userProfileProvider(uid));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('photo_upload_failed'.tr())),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('logout'.tr()),
        content: Text('logout_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('cancel'.tr()),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('logout'.tr()),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(authServiceProvider).logout();
      if (mounted) context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final profileAsync =
        uid.isNotEmpty ? ref.watch(userProfileProvider(uid)) : null;
    final user = profileAsync?.valueOrNull;
    final isAdmin = ref.watch(userRoleStreamProvider).valueOrNull == 'admin';
    final scanCount = uid.isNotEmpty
        ? ScanStorageService.instance.getUserScans(uid).length
        : 0;

    final scheme = Theme.of(context).colorScheme;
    const accent = Color(0xFFDDA028);
    const primary = Color(0xFFC8780A);

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text('profile'.tr()),
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/dashboard'),
        ),
      ),
      body: RefreshIndicator(
        color: primary,
        onRefresh: () async {
          if (uid.isNotEmpty) {
            ref.invalidate(userProfileProvider(uid));
            await ref.read(userProfileProvider(uid).future);
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Column(
                children: [
                  // Avatar with camera badge
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                          radius: 52,
                          backgroundColor: primary.withValues(alpha: 0.15),
                          backgroundImage: user?.photoUrl != null &&
                                  user!.photoUrl!.isNotEmpty
                              ? NetworkImage(user.photoUrl!)
                              : null,
                          child: _uploadingPhoto
                              ? const SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : (user?.photoUrl == null ||
                                      user!.photoUrl!.isEmpty)
                                  ? Text(
                                      (user?.fullName.isNotEmpty == true
                                              ? user!.fullName[0]
                                              : FirebaseAuth.instance
                                                      .currentUser
                                                      ?.displayName
                                                      ?.isNotEmpty ==
                                                  true
                                              ? FirebaseAuth
                                                  .instance.currentUser!
                                                  .displayName![0]
                                              : '?')
                                          .toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 36,
                                        fontWeight: FontWeight.bold,
                                        color: primary,
                                      ),
                                    )
                                  : null,
                        ),
                      GestureDetector(
                        onTap: uid.isNotEmpty ? () => _pickPhoto(uid) : null,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: primary,
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: scheme.surface, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt_rounded,
                              color: Colors.white, size: 14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Full name
                  Text(
                    user?.fullName.isNotEmpty == true
                        ? user!.fullName
                        : FirebaseAuth
                                .instance.currentUser?.displayName ??
                            '',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  if (user?.username.isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Text(
                      '@${user!.username}',
                      style: TextStyle(
                          fontSize: 14,
                          color: scheme.onSurface.withValues(alpha: 0.55)),
                    ),
                  ],
                  const SizedBox(height: 16),
                  // Scan stat pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.document_scanner_outlined,
                            color: primary, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          '$scanCount ${'hub_scans'.tr()}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  // ── Menu section 1 ───────────────────────────────────────
                  _MenuCard(
                    children: [
                      _MenuRow(
                        icon: Icons.person_outline_rounded,
                        iconColor: accent,
                        label: 'edit_profile'.tr(),
                        onTap: () => context.push('/profile/edit'),
                      ),
                      const _Divider(),
                      _MenuRow(
                        icon: Icons.settings_outlined,
                        iconColor: accent,
                        label: 'settings'.tr(),
                        onTap: () => context.push('/profile/settings'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // ── Menu section 2 ───────────────────────────────────────
                  _MenuCard(
                    children: [
                      _MenuRow(
                        icon: Icons.history_rounded,
                        iconColor: accent,
                        label: 'my_history'.tr(),
                        onTap: () => context.push('/history'),
                      ),
                      const _Divider(),
                      _MenuRow(
                        icon: Icons.chat_bubble_outline_rounded,
                        iconColor: const Color(0xFF1976D2),
                        label: 'chat_assistant'.tr(),
                        onTap: () => context.push('/chat'),
                      ),
                      const _Divider(),
                      _MenuRow(
                        icon: Icons.support_agent_rounded,
                        iconColor: const Color(0xFFC8780A),
                        label: 'talk_to_officer'.tr(),
                        onTap: () => context.push('/specialist'),
                      ),
                      const _Divider(),
                      _MenuRow(
                        icon: Icons.help_outline_rounded,
                        iconColor: accent,
                        label: 'help_center'.tr(),
                        onTap: () => context.push('/help'),
                      ),
                    ],
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 12),
                    _MenuCard(
                      children: [
                        _MenuRow(
                          icon: Icons.admin_panel_settings_outlined,
                          iconColor: Colors.purple.shade400,
                          label: 'admin_panel'.tr(),
                          onTap: () => context.push('/admin'),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  // ── Logout ───────────────────────────────────────────────
                  _MenuCard(
                    children: [
                      _MenuRow(
                        icon: Icons.logout_rounded,
                        iconColor: Colors.red.shade400,
                        label: 'logout'.tr(),
                        labelColor: Colors.red.shade500,
                        showChevron: false,
                        onTap: _logout,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final List<Widget> children;
  const _MenuCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Column(children: children),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final Color? labelColor;
  final bool showChevron;
  final VoidCallback onTap;

  const _MenuRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.labelColor,
    this.showChevron = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: labelColor ?? scheme.onSurface,
                ),
              ),
            ),
            if (showChevron)
              Icon(Icons.chevron_right_rounded,
                  color: scheme.onSurface.withValues(alpha: 0.35),
                  size: 20),
          ],
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, indent: 66, endIndent: 0);
  }
}
