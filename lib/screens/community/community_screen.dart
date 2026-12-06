import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/community_group_model.dart';
import '../../models/social_relationship_model.dart';
import '../../services/auth_service.dart';
import '../../services/community_service.dart';
import '../../services/social_service.dart';
import '../../widgets/design_system/empty_state.dart';
import '../../widgets/design_system/mindmesh_shell.dart';
import '../../widgets/glass_card.dart';
import 'views/discover_view.dart';
import 'views/followers_view.dart';
import 'views/following_view.dart';
import 'views/friends_view.dart';
import 'views/requests_view.dart';

class CommunityScreen extends StatefulWidget {
  final int initialTabIndex;
  const CommunityScreen({super.key, this.initialTabIndex = 0});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    final safeIdx = widget.initialTabIndex.clamp(0, 6);
    _tabController = TabController(length: 7, vsync: this, initialIndex: safeIdx);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showCreateCommunityModal(BuildContext context) {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final announceCtrl = TextEditingController();
    String category = AppConstants.categories.first;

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
              const Text(
                'Create Topic Community',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Community Name',
                  hintText: 'e.g., AI Innovators, Startup Lab',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: AppConstants.categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setMState(() => category = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'What ideas and discussions belong here?',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: announceCtrl,
                decoration: const InputDecoration(
                  labelText: 'Welcome Announcement (optional)',
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  final auth = Provider.of<AuthService>(context, listen: false);
                  final commService =
                      Provider.of<CommunityService>(context, listen: false);
                  final u = auth.currentUser;
                  if (u == null || nameCtrl.text.trim().length < 3) return;
                  try {
                    await commService.createCommunity(
                      name: nameCtrl.text.trim(),
                      description: descCtrl.text.trim(),
                      category: category,
                      ownerId: u.uid,
                      ownerAlias: u.anonymousAlias,
                      announcement: announceCtrl.text.trim(),
                    );
                    await auth.awardAchievement('community_builder', 100);
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                  } catch (e) {
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                          content: Text('Error: $e'),
                          backgroundColor: AppTheme.error),
                    );
                  }
                },
                child: const Text('Create Community'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCreatePollModal(BuildContext context) {
    final questionCtrl = TextEditingController();
    final opt1Ctrl = TextEditingController();
    final opt2Ctrl = TextEditingController();
    final opt3Ctrl = TextEditingController();
    bool allowMultiple = false;
    String category = AppConstants.categories.first;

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
              const Text(
                'Create Anonymous Poll',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: questionCtrl,
                decoration: const InputDecoration(
                  labelText: 'Poll Question',
                  hintText: 'Which concept should we prototype next?',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: AppConstants.categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setMState(() => category = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: opt1Ctrl,
                decoration: const InputDecoration(labelText: 'Option 1'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: opt2Ctrl,
                decoration: const InputDecoration(labelText: 'Option 2'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: opt3Ctrl,
                decoration:
                    const InputDecoration(labelText: 'Option 3 (optional)'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Allow multiple selections',
                    style: TextStyle(fontSize: 13.5)),
                value: allowMultiple,
                onChanged: (v) => setMState(() => allowMultiple = v),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () async {
                  final auth = Provider.of<AuthService>(context, listen: false);
                  final commService =
                      Provider.of<CommunityService>(context, listen: false);
                  final u = auth.currentUser;
                  if (u == null) return;
                  try {
                    await commService.createPoll(
                      question: questionCtrl.text.trim(),
                      category: category,
                      authorId: u.uid,
                      anonymousAlias: u.anonymousAlias,
                      optionLabels: [
                        opt1Ctrl.text,
                        opt2Ctrl.text,
                        opt3Ctrl.text,
                      ],
                      allowMultiple: allowMultiple,
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                  } catch (e) {
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                          content: Text('$e'), backgroundColor: AppTheme.error),
                    );
                  }
                },
                child: const Text('Publish Poll'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final user = authService.currentUser;

    return MindMeshShell(
      activeRoute: '/community',
      pageTitle: 'Anonymous Community Network',
      appBarActions: [
        TextButton.icon(
          onPressed: () => _showCreateCommunityModal(context),
          icon: const Icon(Icons.group_add_outlined, size: 17),
          label: const Text('New Group'),
        ),
        TextButton.icon(
          onPressed: () => _showCreatePollModal(context),
          icon: const Icon(Icons.poll_outlined, size: 17),
          label: const Text('New Poll'),
        ),
      ],
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppTheme.surface,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: AppTheme.primary,
              unselectedLabelColor: AppTheme.textMuted,
              indicatorColor: AppTheme.primary,
              indicatorWeight: 2.5,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
              tabs: [
                const Tab(text: 'Discover'),
                const Tab(text: 'Groups'),
                const Tab(text: 'Polls'),
                Tab(
                  text: user != null && user.friendsCount > 0
                      ? 'Friends (${user.friendsCount})'
                      : 'Friends',
                ),
                StreamBuilder<List<FriendRequestModel>>(
                  stream: user == null
                      ? Stream.value(const [])
                      : socialService.getIncomingFriendRequestsStream(user.uid),
                  builder: (context, snap) {
                    final n = snap.data?.length ?? 0;
                    return Tab(text: n > 0 ? 'Requests ($n)' : 'Requests');
                  },
                ),
                Tab(
                  text: user != null && user.followerCount > 0
                      ? 'Followers (${user.followerCount})'
                      : 'Followers',
                ),
                Tab(
                  text: user != null && user.followingCount > 0
                      ? 'Following (${user.followingCount})'
                      : 'Following',
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                const DiscoverView(),
                _TopicCommunitiesTab(
                  onCreate: () => _showCreateCommunityModal(context),
                ),
                _PollsTab(onCreate: () => _showCreatePollModal(context)),
                const FriendsView(),
                const RequestsView(),
                const FollowersView(),
                const FollowingView(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicCommunitiesTab extends StatelessWidget {
  final VoidCallback onCreate;
  const _TopicCommunitiesTab({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final commService = Provider.of<CommunityService>(context, listen: false);
    final user = auth.currentUser;

    return StreamBuilder<List<CommunityGroupModel>>(
      stream: commService.getCommunitiesStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: AppTheme.primary));
        }
        final groups = snap.data ?? [];
        if (groups.isEmpty) {
          return MindMeshEmptyState(
            icon: Icons.groups_outlined,
            title: 'No Topic Communities Yet',
            subtitle:
                'Launch a focused community such as AI Innovators, Student Thinkers, Startup Lab, or Environmental Solutions.',
            actionLabel: 'Create First Community',
            onAction: onCreate,
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: groups.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final g = groups[i];
            final isMember = user != null && g.memberIds.contains(user.uid);
            final col = AppConstants.colorForCategory(g.category);
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: PremiumGlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: col.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              AppConstants.iconForCategory(g.category),
                              color: col,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  g.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.deepIndigo,
                                  ),
                                ),
                                Text(
                                  '${g.category} · ${g.memberCount} members · Created by ${g.ownerAlias}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            onPressed: user == null
                                ? null
                                : () async {
                                    await commService.toggleJoinCommunity(
                                      g.id,
                                      user.uid,
                                    );
                                    if (!isMember) {
                                      await auth.awardAchievement(
                                          'community_builder', 100);
                                    }
                                  },
                            style: OutlinedButton.styleFrom(
                              backgroundColor: isMember
                                  ? AppTheme.secondarySoft
                                  : AppTheme.primary,
                              foregroundColor: isMember
                                  ? const Color(0xFF0F766E)
                                  : Colors.white,
                              side: BorderSide.none,
                            ),
                            child: Text(isMember ? 'Joined' : 'Join'),
                          ),
                        ],
                      ),
                      if (g.description.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          g.description,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppTheme.textMuted,
                            height: 1.45,
                          ),
                        ),
                      ],
                      if (g.announcement.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.campaign_outlined,
                                  size: 16, color: AppTheme.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  g.announcement,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _PollsTab extends StatelessWidget {
  final VoidCallback onCreate;
  const _PollsTab({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final commService = Provider.of<CommunityService>(context, listen: false);
    final user = auth.currentUser;

    return StreamBuilder<List<PollModel>>(
      stream: commService.getPollsStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: AppTheme.primary));
        }
        final polls = snap.data ?? [];
        if (polls.isEmpty) {
          return MindMeshEmptyState(
            icon: Icons.poll_outlined,
            title: 'No Community Polls Yet',
            subtitle:
                'Ask the anonymous community to vote on ideas, features, or research directions with duplicate-vote protection.',
            actionLabel: 'Create Poll',
            onAction: onCreate,
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: polls.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (context, i) {
            final poll = polls[i];
            final hasVoted =
                user != null && poll.userVotes.containsKey(user.uid);
            final userChoice = user != null
                ? (poll.userVotes[user.uid] ?? const <String>[])
                : const <String>[];

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: PremiumGlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${poll.category} · ${poll.anonymousAlias}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            poll.isExpired
                                ? 'Closed'
                                : 'Ends ${DateFormat('MMM d').format(poll.expiresAt)}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textSubtle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        poll.question,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.deepIndigo,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...poll.options.map((opt) {
                        final total = poll.totalVotes;
                        final pct = total > 0 ? opt.votes / total : 0.0;
                        final chosen = userChoice.contains(opt.id);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(11),
                            onTap: (user == null || hasVoted || poll.isExpired)
                                ? null
                                : () async {
                                    try {
                                      await commService.castPollVote(
                                        pollId: poll.id,
                                        userId: user.uid,
                                        selectedOptionIds: [opt.id],
                                      );
                                    } catch (e) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                            content: Text('$e'),
                                            backgroundColor: AppTheme.error),
                                      );
                                    }
                                  },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 11),
                              decoration: BoxDecoration(
                                color: chosen
                                    ? AppTheme.primarySoft
                                    : AppTheme.background,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: chosen
                                      ? AppTheme.primary
                                      : AppTheme.divider,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          opt.label,
                                          style: TextStyle(
                                            fontWeight: chosen
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                      if (hasVoted || poll.isExpired)
                                        Text(
                                          '${(pct * 100).round()}% (${opt.votes})',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.primary,
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (hasVoted || poll.isExpired) ...[
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: pct,
                                        minHeight: 6,
                                        backgroundColor: AppTheme.divider,
                                        color: chosen
                                            ? AppTheme.primary
                                            : AppTheme.secondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 4),
                      Text(
                        '${poll.totalVotes} total votes${hasVoted ? ' · You voted' : ' · Tap an option to vote'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSubtle,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
