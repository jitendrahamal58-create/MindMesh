import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/glass_card.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppTheme.primary)));
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.admin_panel_settings_rounded, color: AppTheme.primary),
            SizedBox(width: 8),
            Text('MindMesh Moderation Hub'),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textMuted,
          indicatorColor: AppTheme.primary,
          tabs: const [
            Tab(text: 'Reports'),
            Tab(text: 'Platform Stats'),
            Tab(text: 'User Directory'),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top Analytics Metrics Row
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection(AppConstants.ideasCollection).snapshots(),
              builder: (context, ideasSnapshot) {
                final totalIdeas = ideasSnapshot.data?.docs.length ?? 0;

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection(AppConstants.usersCollection).snapshots(),
                  builder: (context, usersSnapshot) {
                    final totalUsers = usersSnapshot.data?.docs.length ?? 0;

                    return StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection(AppConstants.reportsCollection).snapshots(),
                      builder: (context, reportsSnapshot) {
                        final totalReports = reportsSnapshot.data?.docs.length ?? 0;

                        return Container(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Expanded(child: _buildMetricCard('Total Users', '$totalUsers', Icons.people_outline_rounded, AppTheme.primary)),
                              const SizedBox(width: 10),
                              Expanded(child: _buildMetricCard('Published Ideas', '$totalIdeas', Icons.lightbulb_outline_rounded, AppTheme.secondary)),
                              const SizedBox(width: 10),
                              Expanded(child: _buildMetricCard('Reports', '$totalReports', Icons.report_problem_outlined, AppTheme.error)),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),

            // Tab Content Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Reports View
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection(AppConstants.reportsCollection).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
                      }

                      final reports = snapshot.data?.docs ?? [];
                      if (reports.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.verified_user_rounded, size: 48, color: AppTheme.success),
                              SizedBox(height: 12),
                              Text('No pending reports. Platform is healthy! 🎉', style: TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: reports.length,
                        itemBuilder: (context, index) {
                          final doc = reports[index];
                          final data = doc.data() as Map<String, dynamic>;

                          return PremiumGlassCard(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppTheme.error.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        data['reason'] ?? 'Report',
                                        style: const TextStyle(color: AppTheme.error, fontWeight: FontWeight.bold, fontSize: 12),
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      icon: const Icon(Icons.check_circle_outline_rounded, color: AppTheme.success),
                                      tooltip: 'Dismiss Report',
                                      onPressed: () async {
                                        await doc.reference.delete();
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Report dismissed.')),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text('Reported User ID: ${data['reportedUserId']}', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                                if (data['details'] != null && (data['details'] as String).isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(data['details'], style: const TextStyle(fontSize: 14, color: AppTheme.textMain)),
                                ],
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),

                  // Analytics View
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      PremiumGlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text('Platform Health Overview', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            SizedBox(height: 8),
                            Text('All anonymous ideas, comments, and relationship updates are operating within normal capacity limits.'),
                            SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 18),
                                SizedBox(width: 8),
                                Text('Firestore Real-time Feeds: Operational', style: TextStyle(color: AppTheme.success, fontWeight: FontWeight.bold, fontSize: 13)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // User Directory View
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection(AppConstants.usersCollection).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
                      }

                      final users = snapshot.data?.docs ?? [];
                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: users.length,
                        itemBuilder: (context, index) {
                          final doc = users[index];
                          final data = doc.data() as Map<String, dynamic>;

                          return PremiumGlassCard(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  backgroundColor: AppTheme.primary,
                                  child: Text('🥷', style: TextStyle(fontSize: 18)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(data['anonymousAlias'] ?? 'Anonymous', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      Text(data['email'] ?? 'hidden', style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                                    ],
                                  ),
                                ),
                                if (data['isAdmin'] == true)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primary.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text('ADMIN', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 10)),
                                  ),
                              ],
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
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
        ],
      ),
    );
  }
}
