import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/mindspark_model.dart';
import '../../services/auth_service.dart';
import '../../services/mindspark_service.dart';
import '../../widgets/design_system/empty_state.dart';
import '../../widgets/design_system/mindmesh_shell.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/mindmesh_avatar.dart';
import '../../widgets/network_illustration.dart';

class MindSparkScreen extends StatefulWidget {
  const MindSparkScreen({super.key});

  @override
  State<MindSparkScreen> createState() => _MindSparkScreenState();
}

class _MindSparkScreenState extends State<MindSparkScreen> {
  String _cadence = 'daily'; // 'daily', 'weekly', 'monthly'
  String _sortBy = 'votes'; // 'votes', 'recent'

  void _showSubmitSolutionModal(
    BuildContext context,
    MindSparkModel challenge,
  ) {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setMState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Submit Solution: ${challenge.title}',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Solution Title',
                  hintText: 'e.g., QR-tracked campus reusable container program',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'How would this work?',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: submitting
                    ? null
                    : () async {
                        final auth =
                            Provider.of<AuthService>(context, listen: false);
                        final ms = Provider.of<MindSparkService>(context,
                            listen: false);
                        final u = auth.currentUser;
                        if (u == null) return;
                        setMState(() => submitting = true);
                        try {
                          await ms.submitSolution(
                            challenge: challenge,
                            authorId: u.uid,
                            anonymousAlias: u.anonymousAlias,
                            title: titleCtrl.text.trim(),
                            description: descCtrl.text.trim(),
                          );
                          await auth.awardAchievement('daily_explorer', 75);
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          if (!mounted) return;
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Solution published! (+75 XP Daily Explorer)'),
                              backgroundColor: AppTheme.success,
                            ),
                          );
                        } catch (e) {
                          setMState(() => submitting = false);
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text('$e'),
                              backgroundColor: AppTheme.error,
                            ),
                          );
                        }
                      },
                child: submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Submit Anonymously'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final msService = Provider.of<MindSparkService>(context, listen: false);
    final user = auth.currentUser;

    return MindMeshShell(
      activeRoute: '/mindspark',
      pageTitle: 'Daily MindSpark Challenges',
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cadence Switcher (Daily / Weekly / Monthly)
                Row(
                  children: [
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'daily', label: Text('Daily')),
                        ButtonSegment(value: 'weekly', label: Text('Weekly')),
                        ButtonSegment(value: 'monthly', label: Text('Monthly')),
                      ],
                      selected: {_cadence},
                      onSelectionChanged: (s) =>
                          setState(() => _cadence = s.first),
                    ),
                    const Spacer(),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _sortBy,
                        items: const [
                          DropdownMenuItem(
                              value: 'votes', child: Text('Top Voted')),
                          DropdownMenuItem(
                              value: 'recent', child: Text('Most Recent')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _sortBy = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Expanded(
                  child: StreamBuilder<MindSparkModel>(
                    stream: msService.getChallengeStream(cadence: _cadence),
                    builder: (context, snap) {
                      final challenge = snap.data ??
                          MindSparkService.defaultChallengeForCadence(_cadence);

                      return Column(
                        children: [
                          // Challenge Hero Card
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              gradient: AppTheme.heroGradient,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: AppTheme.cardShadow,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: Stack(
                                children: [
                                  const Positioned.fill(
                                      child: MindMeshNetworkGraphic(height: 185)),
                                  Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4),
                                              decoration: BoxDecoration(
                                                color: AppTheme.secondary
                                                    .withValues(alpha: 0.25),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '${challenge.cadence.toUpperCase()} CHALLENGE · ${challenge.category}',
                                                style: const TextStyle(
                                                  color: Color(0xFF7DF7E8),
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              '${challenge.submissionCount} Submissions',
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withValues(alpha: 0.85),
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          challenge.title,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          challenge.prompt,
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.86),
                                            fontSize: 14,
                                            height: 1.45,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        ElevatedButton.icon(
                                          onPressed: () =>
                                              _showSubmitSolutionModal(
                                                  context, challenge),
                                          icon: const Icon(Icons.bolt_rounded,
                                              size: 18),
                                          label: const Text('Submit Solution'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.white,
                                            foregroundColor: AppTheme.deepIndigo,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Community Submissions List with Duplicate-Safe Voting
                          Expanded(
                            child: StreamBuilder<List<MindSparkSubmissionModel>>(
                              stream: msService.getSubmissionsStream(
                                challenge.id,
                                sortBy: _sortBy,
                              ),
                              builder: (context, subSnap) {
                                if (subSnap.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Center(
                                    child: CircularProgressIndicator(
                                        color: AppTheme.primary),
                                  );
                                }
                                final subs = subSnap.data ?? [];
                                if (subs.isEmpty) {
                                  return MindMeshEmptyState(
                                    icon: Icons.bolt_outlined,
                                    title: 'No submissions yet for this challenge',
                                    subtitle:
                                        'Be the first anonymous thinker to pitch a creative solution.',
                                    actionLabel: 'Submit First Solution',
                                    onAction: () => _showSubmitSolutionModal(
                                        context, challenge),
                                  );
                                }
                                return ListView.separated(
                                  itemCount: subs.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, i) {
                                    final sub = subs[i];
                                    final hasVoted = user != null &&
                                        sub.upvotedUserIds.contains(user.uid);
                                    return PremiumGlassCard(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              MindMeshAvatar(
                                                  seed: sub.anonymousAlias,
                                                  radius: 16),
                                              const SizedBox(width: 8),
                                              Text(
                                                sub.anonymousAlias,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.primary,
                                                  fontSize: 13,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                DateFormat('MMM d · HH:mm')
                                                    .format(sub.createdAt),
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: AppTheme.textSubtle,
                                                ),
                                              ),
                                              const Spacer(),
                                              OutlinedButton.icon(
                                                onPressed: user == null
                                                    ? null
                                                    : () => msService
                                                        .toggleSubmissionVote(
                                                        challengeId:
                                                            challenge.id,
                                                        submissionId: sub.id,
                                                        userId: user.uid,
                                                      ),
                                                icon: Icon(
                                                  hasVoted
                                                      ? Icons.thumb_up_rounded
                                                      : Icons.thumb_up_outlined,
                                                  size: 15,
                                                ),
                                                label: Text('${sub.upvotes}'),
                                                style: OutlinedButton.styleFrom(
                                                  backgroundColor: hasVoted
                                                      ? AppTheme.primary
                                                      : AppTheme.background,
                                                  foregroundColor: hasVoted
                                                      ? Colors.white
                                                      : AppTheme.textMain,
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 12,
                                                      vertical: 6),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            sub.title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 16,
                                              color: AppTheme.deepIndigo,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            sub.description,
                                            style: const TextStyle(
                                              color: AppTheme.textMuted,
                                              fontSize: 13.5,
                                              height: 1.48,
                                            ),
                                          ),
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
