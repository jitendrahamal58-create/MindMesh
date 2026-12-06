import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/mindspark_model.dart';
import '../../services/auth_service.dart';
import '../../services/mindspark_service.dart';
import '../../widgets/design_system/empty_state.dart';
import '../../widgets/design_system/mindmesh_shell.dart';
import '../../widgets/glass_card.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _logAdminAction(
    String adminUid,
    String action,
    String targetId,
  ) async {
    await FirebaseFirestore.instance
        .collection(AppConstants.adminLogsCollection)
        .add({
      'adminUid': adminUid,
      'action': action,
      'targetId': targetId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  void _showPublishChallengeDialog(String adminUid) {
    final titleCtrl = TextEditingController();
    final promptCtrl = TextEditingController();
    String category = AppConstants.categories.first;
    String cadence = 'daily';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Publish MindSpark Challenge'),
        content: StatefulBuilder(
          builder: (context, setDState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: cadence,
                decoration: const InputDecoration(labelText: 'Cadence'),
                items: const [
                  DropdownMenuItem(value: 'daily', child: Text('Daily')),
                  DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                  DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                ],
                onChanged: (v) {
                  if (v != null) setDState(() => cadence = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: AppConstants.categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDState(() => category = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Challenge Title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: promptCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Prompt'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final ms = Provider.of<MindSparkService>(context, listen: false);
              final base = MindSparkService.defaultChallengeForCadence(cadence);
              final updated = MindSparkModel(
                id: base.id,
                title: titleCtrl.text.trim(),
                prompt: promptCtrl.text.trim(),
                category: category,
                cadence: cadence,
                submissionCount: 0,
                date: DateTime.now(),
              );
              await ms.upsertChallenge(updated);
              await _logAdminAction(adminUid, 'upsert_challenge', updated.id);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: const Text('Publish'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final currentUser = auth.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }

    if (!currentUser.isAdmin) {
      return MindMeshShell(
        activeRoute: '/admin',
        pageTitle: 'Restricted Area',
        child: MindMeshEmptyState(
          icon: Icons.admin_panel_settings_outlined,
          title: 'Administrator Access Required',
          subtitle:
              'Admin moderation is protected by backend Firestore rules and custom claims. Contact a platform administrator.',
          actionLabel: 'Return Home',
          onAction: () => context.go('/home'),
        ),
      );
    }

    return MindMeshShell(
      activeRoute: '/admin',
      pageTitle: 'MindMesh Moderation & Admin Hub',
      appBarActions: [
        TextButton.icon(
          onPressed: () => _showPublishChallengeDialog(currentUser.uid),
          icon: const Icon(Icons.bolt_rounded, size: 17),
          label: const Text('Set MindSpark'),
        ),
      ],
      child: Column(
        children: [
          Container(
            color: AppTheme.surface,
            child: TabBar(
              controller: _tabController,
              labelColor: AppTheme.primary,
              unselectedLabelColor: AppTheme.textMuted,
              indicatorColor: AppTheme.primary,
              tabs: const [
                Tab(text: 'Reports'),
                Tab(text: 'Users & Suspensions'),
                Tab(text: 'Published Ideas'),
                Tab(text: 'Audit Logs'),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Reports Moderation
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection(AppConstants.reportsCollection)
                      .limit(50)
                      .snapshots(),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return MindMeshEmptyState(
                        icon: Icons.lock_outline_rounded,
                        title: 'Backend Admin Claim Required',
                        subtitle:
                            'Firestore rules require a verified Firebase Auth admin custom claim to read reports: ${snap.error}',
                      );
                    }
                    final reports = snap.data?.docs ?? [];
                    if (reports.isEmpty) {
                      return const MindMeshEmptyState(
                        icon: Icons.verified_user_outlined,
                        title: 'No open moderation reports',
                        subtitle: 'All community reports have been resolved.',
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: reports.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final doc = reports[i];
                        final data = doc.data() as Map<String, dynamic>;
                        return PremiumGlassCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      data['reason']?.toString() ?? 'Report',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.error,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      data['details']?.toString() ?? '',
                                      style: const TextStyle(fontSize: 13.5),
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () async {
                                  await doc.reference.delete();
                                  await _logAdminAction(
                                    currentUser.uid,
                                    'resolve_report',
                                    doc.id,
                                  );
                                },
                                child: const Text('Resolve'),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),

                // 2. Users (Anonymous Aliases Only — never exposing private emails)
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection(AppConstants.usersCollection)
                      .limit(60)
                      .snapshots(),
                  builder: (context, snap) {
                    final docs = snap.data?.docs ?? [];
                    return ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: docs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final doc = docs[i];
                        final data = doc.data() as Map<String, dynamic>;
                        final suspended = data['isSuspended'] == true;
                        return PremiumGlassCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      data['anonymousAlias']?.toString() ??
                                          'Anonymous',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      suspended ? 'Suspended' : 'Active',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: suspended
                                            ? AppTheme.error
                                            : AppTheme.success,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () async {
                                  await doc.reference
                                      .update({'isSuspended': !suspended});
                                  await _logAdminAction(
                                    currentUser.uid,
                                    suspended ? 'restore_user' : 'suspend_user',
                                    doc.id,
                                  );
                                },
                                child: Text(suspended ? 'Restore' : 'Suspend'),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),

                // 3. Ideas Moderation
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection(AppConstants.ideasCollection)
                      .limit(50)
                      .snapshots(),
                  builder: (context, snap) {
                    final docs = snap.data?.docs ?? [];
                    return ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: docs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final doc = docs[i];
                        final data = doc.data() as Map<String, dynamic>;
                        return PremiumGlassCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      data['title']?.toString() ?? 'Untitled',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      '${data['category']} · by ${data['anonymousAlias']}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded,
                                    color: AppTheme.error),
                                onPressed: () async {
                                  await doc.reference.delete();
                                  await _logAdminAction(
                                    currentUser.uid,
                                    'delete_idea',
                                    doc.id,
                                  );
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),

                // 4. Audit Logs
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection(AppConstants.adminLogsCollection)
                      .limit(50)
                      .snapshots(),
                  builder: (context, snap) {
                    final logs = snap.data?.docs ?? [];
                    if (logs.isEmpty) {
                      return const MindMeshEmptyState(
                        icon: Icons.history_rounded,
                        title: 'No audit log entries yet',
                        subtitle:
                            'Moderation actions will be recorded here automatically.',
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: logs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final d = logs[i].data() as Map<String, dynamic>;
                        return PremiumGlassCard(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            'Action: ${d['action']} · Target: ${d['targetId']}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
