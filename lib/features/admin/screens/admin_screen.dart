import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../auth/models/app_user.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B5E20),
        foregroundColor: Colors.white,
        title: Text('admin_panel'.tr()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: [
            Tab(icon: const Icon(Icons.people_outline), text: 'users'.tr()),
            Tab(
                icon: const Icon(Icons.timeline),
                text: 'activity_logs'.tr()),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _UsersTab(
            firestore: _firestore,
            onRefresh: () async => setState(() {}),
          ),
          _ActivityTab(
            firestore: _firestore,
            onRefresh: () async => setState(() {}),
          ),
        ],
      ),
    );
  }
}

// ─── Users Tab ───────────────────────────────────────────────────────────────

class _UsersTab extends StatelessWidget {
  final FirebaseFirestore firestore;
  final Future<void> Function() onRefresh;
  const _UsersTab({required this.firestore, required this.onRefresh});

  Future<void> _toggleSuspend(
      BuildContext context, String uid, bool current) async {
    final action = current ? 'unsuspend'.tr() : 'suspend'.tr();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(action),
        content: Text('$action this user?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('cancel'.tr())),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: current ? Colors.green : Colors.red,
              minimumSize: Size.zero,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action,
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'suspended': !current});
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: const Color(0xFFC8780A),
      onRefresh: onRefresh,
      child: StreamBuilder<QuerySnapshot>(
        stream: firestore
            .collection('users')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Error: ${snap.error}',
                      style: const TextStyle(color: Colors.red)),
                ),
              ],
            );
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(child: Text('no_users'.tr())),
                ),
              ],
            );
          }
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final user = AppUser.fromFirestore(docs[i]);
              return _UserTile(
                user: user,
                onToggleSuspend: () =>
                    _toggleSuspend(context, user.uid, user.suspended),
              );
            },
          );
        },
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  final AppUser user;
  final VoidCallback onToggleSuspend;
  const _UserTile({required this.user, required this.onToggleSuspend});

  @override
  Widget build(BuildContext context) {
    final initials = user.fullName.isNotEmpty
        ? user.fullName[0].toUpperCase()
        : '?';
    return Card(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: user.suspended
                  ? Colors.red.shade100
                  : Colors.green.shade100,
              backgroundImage: user.photoUrl != null
                  ? NetworkImage(user.photoUrl!)
                  : null,
              child: user.photoUrl == null
                  ? Text(initials,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: user.suspended
                              ? Colors.red.shade700
                              : Colors.green.shade700))
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          user.fullName,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _RoleBadge(role: user.role),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('@${user.username}',
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade600)),
                  Text(user.email,
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade500),
                      overflow: TextOverflow.ellipsis),
                  if (user.suspended)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: const Text('SUSPENDED',
                            style: TextStyle(
                                fontSize: 10,
                                color: Colors.red,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: Icon(
                user.suspended
                    ? Icons.lock_open_outlined
                    : Icons.block_outlined,
                color: user.suspended ? Colors.green : Colors.red,
              ),
              tooltip: user.suspended ? 'unsuspend'.tr() : 'suspend'.tr(),
              onPressed: onToggleSuspend,
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    final isAdmin = role == 'admin';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isAdmin
            ? Colors.purple.shade50
            : Colors.green.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: isAdmin
                ? Colors.purple.shade300
                : Colors.green.shade300),
      ),
      child: Text(
        role.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: isAdmin ? Colors.purple.shade700 : Colors.green.shade700,
        ),
      ),
    );
  }
}

// ─── Activity Tab ─────────────────────────────────────────────────────────────

class _ActivityTab extends StatelessWidget {
  final FirebaseFirestore firestore;
  final Future<void> Function() onRefresh;
  const _ActivityTab({required this.firestore, required this.onRefresh});

  IconData _iconFor(String action) {
    switch (action) {
      case 'login':
        return Icons.login_rounded;
      case 'scan':
        return Icons.document_scanner_outlined;
      case 'chat_query':
        return Icons.chat_bubble_outline_rounded;
      case 'profile_update':
        return Icons.manage_accounts_outlined;
      default:
        return Icons.circle_outlined;
    }
  }

  Color _colorFor(String action) {
    switch (action) {
      case 'login':
        return Colors.blue;
      case 'scan':
        return Colors.green;
      case 'chat_query':
        return Colors.purple;
      case 'profile_update':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: const Color(0xFFC8780A),
      onRefresh: onRefresh,
      child: StreamBuilder<QuerySnapshot>(
        stream: firestore
            .collection('activity_logs')
            .orderBy('timestamp', descending: true)
            .limit(100)
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Error: ${snap.error}',
                      style: const TextStyle(color: Colors.red)),
                ),
              ],
            );
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(child: Text('no_activity'.tr())),
                ),
              ],
            );
          }
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (context, i) {
            final data = docs[i].data() as Map<String, dynamic>;
            final action = data['action'] as String? ?? '';
            final uid = data['uid'] as String? ?? '';
            final tsRaw = data['timestamp'];
            DateTime? tsDate;
            if (tsRaw is Timestamp) {
              tsDate = tsRaw.toDate();
            } else if (tsRaw is String) {
              tsDate = DateTime.tryParse(tsRaw);
            }
            final timeStr = tsDate != null
                ? DateFormat('dd MMM HH:mm').format(tsDate)
                : '';
            final color = _colorFor(action);

            return Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border(
                    left: BorderSide(color: color, width: 4)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(_iconFor(action), color: color, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          action.replaceAll('_', ' ').toUpperCase(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: color,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'uid: ${uid.length > 12 ? uid.substring(0, 12) : uid}...',
                          style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500),
                        ),
                        if (data['disease'] != null)
                          Text(
                            'Disease: ${data['disease']}',
                            style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600),
                          ),
                        if (data['query'] != null)
                          Text(
                            data['query'].toString().length > 40
                                ? '${data['query'].toString().substring(0, 40)}...'
                                : data['query'].toString(),
                            style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600),
                          ),
                      ],
                    ),
                  ),
                  Text(timeStr,
                      style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade400)),
                ],
              ),
            );
            },
          );
        },
      ),
    );
  }
}
