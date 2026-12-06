import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/mindspark_service.dart';
import '../../models/mindspark_model.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/mindmesh_avatar.dart';
import '../../widgets/network_illustration.dart';
import '../../core/theme/app_theme.dart';

class MindSparkScreen extends StatefulWidget {
  const MindSparkScreen({super.key});

  @override
  State<MindSparkScreen> createState() => _MindSparkScreenState();
}

class _MindSparkScreenState extends State<MindSparkScreen> {
  void _showSubmitSolutionModal(BuildContext context, String challengeId) {
    final titleController = TextEditingController();
    final descController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Submit Your Challenge Solution ⚡', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Solution Title', hintText: 'e.g., Campus Reusable Deposit Containers'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descController,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Description & Implementation Plan', alignLabelWithHint: true),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                final authService = Provider.of<AuthService>(context, listen: false);
                final mindsparkService = Provider.of<MindSparkService>(context, listen: false);
                final user = authService.currentUser;

                if (titleController.text.trim().isEmpty || descController.text.trim().isEmpty) return;

                await mindsparkService.submitSolution(
                  challengeId: challengeId,
                  authorId: user?.uid ?? 'guest',
                  anonymousAlias: user?.anonymousAlias ?? 'Cosmic Spark #408',
                  title: titleController.text.trim(),
                  description: descController.text.trim(),
                );

                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Solution submitted anonymously! 🎉')),
                );
              },
              child: const Text('Publish Challenge Solution 🚀', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mindsparkService = Provider.of<MindSparkService>(context, listen: false);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text('⚡ ', style: TextStyle(fontSize: 20)),
            Text('Daily MindSpark'),
          ],
        ),
      ),
      body: StreamBuilder<MindSparkModel>(
        stream: mindsparkService.getTodaysChallengeStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
          }

          final challenge = snapshot.data!;

          return Column(
            children: [
              // Hero Challenge Card
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primary, AppTheme.deepIndigo],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    const MindMeshNetworkGraphic(height: 120),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text('Daily Creative Challenge', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                            const Spacer(),
                            Text('${challenge.submissionCount} Submissions', style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(challenge.title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text(challenge.prompt, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14, height: 1.4)),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => _showSubmitSolutionModal(context, challenge.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Submit Solution ⚡', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Submissions Stream Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: const [
                    Text('Community Solutions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textMain)),
                    Spacer(),
                    Icon(Icons.sort_rounded, color: AppTheme.textMuted, size: 20),
                  ],
                ),
              ),

              // Submissions Stream
              Expanded(
                child: StreamBuilder<List<MindSparkSubmissionModel>>(
                  stream: mindsparkService.getSubmissionsStream(challenge.id),
                  builder: (context, subSnapshot) {
                    if (subSnapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
                    }

                    final submissions = subSnapshot.data ?? [];

                    if (submissions.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Text('💡', style: TextStyle(fontSize: 48)),
                            SizedBox(height: 12),
                            Text('Be the first to submit a solution for today!', style: TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: submissions.length,
                      itemBuilder: (context, index) {
                        final sub = submissions[index];
                        return PremiumGlassCard(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  MindMeshAvatar(seed: sub.anonymousAlias, radius: 18),
                                  const SizedBox(width: 8),
                                  Text(sub.anonymousAlias, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primary)),
                                  const Spacer(),
                                  Text('${sub.createdAt.hour}:${sub.createdAt.minute.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(sub.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMain)),
                              const SizedBox(height: 4),
                              Text(sub.description, style: const TextStyle(color: AppTheme.textMuted, fontSize: 13, height: 1.4)),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
