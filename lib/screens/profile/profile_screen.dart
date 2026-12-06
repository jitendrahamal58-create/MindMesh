import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/idea_service.dart';
import '../../services/social_service.dart';
import '../../models/user_model.dart';
import '../../models/idea_model.dart';
import '../../models/social_relationship_model.dart';
import '../../widgets/mindmesh_avatar.dart';
import '../../widgets/social_buttons.dart';
import '../../widgets/glass_card.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';

class ProfileScreen extends StatefulWidget {
  final String? targetUserId;
  const ProfileScreen({super.key, this.targetUserId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _currentIndex = 4; // Bottom nav index for Profile

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showEditProfileModal(BuildContext context, UserModel currentUser) {
    final bioController = TextEditingController(text: currentUser.bio);
    final interestsController = TextEditingController(text: currentUser.interests.join(', '));
    final aliasController = TextEditingController(text: currentUser.anonymousAlias);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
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
                'Edit Anonymous Profile ✨',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textMain),
              ),
              const SizedBox(height: 6),
              const Text(
                'Personalize your public alias, bio, and interests while keeping your real identity 100% private.',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: aliasController,
                decoration: const InputDecoration(
                  labelText: 'Anonymous Alias',
                  prefixIcon: Icon(Icons.psychology_rounded, color: AppTheme.primary),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: bioController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Short Bio',
                  hintText: 'Share a brief introduction or your creative passion...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: interestsController,
                decoration: const InputDecoration(
                  labelText: 'Interests (comma separated)',
                  hintText: 'e.g. AI, Quantum Computing, Design, Philosophy',
                  prefixIcon: Icon(Icons.tag_rounded, color: AppTheme.primary),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  final authService = Provider.of<AuthService>(context, listen: false);
                  final interestsList = interestsController.text
                      .split(',')
                      .map((e) => e.trim())
                      .where((e) => e.isNotEmpty)
                      .toList();

                  await authService.updateProfileInfo(
                    bio: bioController.text.trim(),
                    interests: interestsList,
                    alias: aliasController.text.trim(),
                  );

                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profile updated successfully! ✨')),
                  );
                },
                child: const Text('Save Profile Changes', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showReportDialog(BuildContext context, String reporterId, String targetUserId) {
    String selectedReason = 'Spam';
    final detailsController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report Anonymous Creator'),
        content: StatefulBuilder(
          builder: (context, setDialogState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedReason,
                  decoration: const InputDecoration(labelText: 'Reason'),
                  items: const [
                    DropdownMenuItem(value: 'Spam', child: Text('Spam or Scam')),
                    DropdownMenuItem(value: 'Harassment', child: Text('Harassment or Hate')),
                    DropdownMenuItem(value: 'Inappropriate Content', child: Text('Inappropriate Content')),
                    DropdownMenuItem(value: 'Impersonation', child: Text('Impersonation')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedReason = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: detailsController,
                  maxLines: 2,
                  decoration: const InputDecoration(hintText: 'Provide additional details...'),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final socialService = Provider.of<SocialService>(context, listen: false);
              await socialService.reportUser(
                reporterId: reporterId,
                reportedUserId: targetUserId,
                reason: selectedReason,
                details: detailsController.text.trim(),
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Report submitted. Thank you for keeping MindMesh safe! 🛡️')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error, minimumSize: const Size(100, 40)),
            child: const Text('Submit Report'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final ideaService = Provider.of<IdeaService>(context, listen: false);

    final currentUser = authService.currentUser;
    final isOwnProfile = widget.targetUserId == null || widget.targetUserId == currentUser?.uid;
    final profileUserId = isOwnProfile ? currentUser?.uid : widget.targetUserId;

    if (currentUser == null || profileUserId == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection(AppConstants.usersCollection).doc(profileUserId).snapshots(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppTheme.primary)));
        }

        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return Scaffold(
            appBar: AppBar(title: const Text('Profile Not Found')),
            body: const Center(child: Text('This user profile is unavailable.')),
          );
        }

        final profileUser = UserModel.fromFirestore(userSnapshot.data!);

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: Text(isOwnProfile ? 'Your Anonymous Profile' : profileUser.anonymousAlias),
            actions: [
              if (isOwnProfile) ...[
                if (currentUser.isAdmin)
                  IconButton(
                    icon: const Icon(Icons.admin_panel_settings_rounded, color: AppTheme.primary),
                    tooltip: 'Admin Moderation',
                    onPressed: () => context.push('/admin'),
                  ),
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: 'Account Settings',
                  onPressed: () => context.push('/settings'),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_note_rounded, size: 28),
                  tooltip: 'Edit Profile',
                  onPressed: () => _showEditProfileModal(context, profileUser),
                ),
              ] else
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (val) async {
                    if (val == 'block') {
                      await socialService.blockUser(currentUser.uid, profileUser.uid);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Blocked ${profileUser.anonymousAlias}')),
                      );
                      context.pop();
                    } else if (val == 'report') {
                      _showReportDialog(context, currentUser.uid, profileUser.uid);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'report', child: Text('Report User')),
                    const PopupMenuItem(value: 'block', child: Text('Block User', style: TextStyle(color: AppTheme.error))),
                  ],
                ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                // Profile Header Card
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
                  child: Column(
                    children: [
                      MindMeshAvatar(seed: profileUser.avatarSeed, radius: 36, showBorder: true),
                      const SizedBox(height: 12),
                      Text(
                        profileUser.anonymousAlias,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      if (profileUser.bio.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          profileUser.bio,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13, height: 1.4),
                        ),
                      ],
                      if (profileUser.interests.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: profileUser.interests.map((interest) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '#$interest',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 18),

                      // Stats Row
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStatColumn('Followers', '${profileUser.followerCount}', () {
                              if (isOwnProfile) context.go('/community');
                            }),
                            Container(width: 1, height: 28, color: Colors.white24),
                            _buildStatColumn('Following', '${profileUser.followingCount}', () {
                              if (isOwnProfile) context.go('/community');
                            }),
                            Container(width: 1, height: 28, color: Colors.white24),
                            _buildStatColumn('Friends', '${profileUser.friendsCount}', () {
                              if (isOwnProfile) context.go('/community');
                            }),
                          ],
                        ),
                      ),

                      // Social Buttons if viewing another creator
                      if (!isOwnProfile) ...[
                        const SizedBox(height: 16),
                        StreamBuilder<SocialRelationType>(
                          stream: socialService.getRelationshipStatusStream(
                            currentUserId: currentUser.uid,
                            targetUserId: profileUser.uid,
                          ),
                          builder: (context, statusSnapshot) {
                            final status = statusSnapshot.data ?? SocialRelationType.none;
                            final isFollowing = status == SocialRelationType.following || status == SocialRelationType.friends;

                            return Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                FollowButton(
                                  isFollowing: isFollowing,
                                  onPressed: () async {
                                    if (isFollowing) {
                                      await socialService.unfollowUser(
                                        currentUserId: currentUser.uid,
                                        targetUserId: profileUser.uid,
                                      );
                                    } else {
                                      await socialService.followUser(
                                        currentUserId: currentUser.uid,
                                        currentUserAlias: currentUser.anonymousAlias,
                                        currentUserAvatarSeed: currentUser.avatarSeed,
                                        targetUserId: profileUser.uid,
                                        targetUserAlias: profileUser.anonymousAlias,
                                        targetUserAvatarSeed: profileUser.avatarSeed,
                                      );
                                    }
                                  },
                                ),
                                const SizedBox(width: 12),
                                FriendRequestButton(
                                  relationType: status,
                                  onAddFriend: () async {
                                    await socialService.sendFriendRequest(
                                      currentUserId: currentUser.uid,
                                      currentUserAlias: currentUser.anonymousAlias,
                                      currentUserAvatarSeed: currentUser.avatarSeed,
                                      targetUserId: profileUser.uid,
                                      targetUserAlias: profileUser.anonymousAlias,
                                      targetUserAvatarSeed: profileUser.avatarSeed,
                                    );
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Friend request sent! 🤝')),
                                    );
                                  },
                                  onAcceptRequest: () async {
                                    await socialService.acceptFriendRequest(
                                      currentUserId: currentUser.uid,
                                      currentUserAlias: currentUser.anonymousAlias,
                                      currentUserAvatarSeed: currentUser.avatarSeed,
                                      senderId: profileUser.uid,
                                      senderAlias: profileUser.anonymousAlias,
                                      senderAvatarSeed: profileUser.avatarSeed,
                                    );
                                  },
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),

                // Profile Tabs
                Container(
                  color: Colors.white,
                  child: TabBar(
                    controller: _tabController,
                    labelColor: AppTheme.primary,
                    unselectedLabelColor: AppTheme.textMuted,
                    indicatorColor: AppTheme.primary,
                    indicatorWeight: 3,
                    tabs: const [
                      Tab(text: 'Ideas Authored'),
                      Tab(text: 'About & Security'),
                    ],
                  ),
                ),

                // Tab Contents
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // Ideas Tab
                      StreamBuilder<List<IdeaModel>>(
                        stream: ideaService.getIdeasStream(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
                          }

                          final ideas = (snapshot.data ?? [])
                              .where((idea) => idea.authorId == profileUser.uid)
                              .toList();

                          if (ideas.isEmpty) {
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Text('💡', style: TextStyle(fontSize: 40)),
                                  SizedBox(height: 8),
                                  Text('No ideas published yet.', style: TextStyle(color: AppTheme.textMuted)),
                                ],
                              ),
                            );
                          }

                          return ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: ideas.length,
                            itemBuilder: (context, index) {
                              final idea = ideas[index];
                              return PremiumGlassCard(
                                margin: const EdgeInsets.only(bottom: 12),
                                onTap: () => context.push('/idea-detail', extra: idea),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(idea.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMain)),
                                    const SizedBox(height: 6),
                                    Text(idea.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Text('${idea.upvotes} Upvotes', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primary)),
                                        const SizedBox(width: 12),
                                        Text('${idea.commentCount} Comments', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),

                      // About & Settings Tab
                      ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          PremiumGlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Anonymous Identity Protection', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMain)),
                                const SizedBox(height: 8),
                                const Text(
                                  'Your public identity is represented strictly by your generated alias and avatar. Personal credentials (email, real name, auth tokens) are never displayed to other members.',
                                  style: TextStyle(color: AppTheme.textMuted, fontSize: 13, height: 1.4),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: const [
                                    Icon(Icons.shield_outlined, color: AppTheme.success, size: 20),
                                    SizedBox(width: 8),
                                    Text('Public Anonymity Active', style: TextStyle(color: AppTheme.success, fontWeight: FontWeight.bold, fontSize: 13)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (isOwnProfile) ...[
                            const SizedBox(height: 16),
                            PremiumGlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Account Actions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMain)),
                                  const SizedBox(height: 12),
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.settings_rounded, color: AppTheme.primary),
                                    title: const Text('Account & Privacy Settings'),
                                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                                    onTap: () => context.push('/settings'),
                                  ),
                                  const Divider(height: 1),
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.bookmark_rounded, color: AppTheme.primary),
                                    title: const Text('Saved Ideas'),
                                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                                    onTap: () => context.push('/saved'),
                                  ),
                                  const Divider(height: 1),
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.smart_toy_rounded, color: AppTheme.primary),
                                    title: const Text('AI Brainstorm Partner'),
                                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                                    onTap: () => context.push('/ai-assistant'),
                                  ),
                                  const Divider(height: 1),
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.logout_rounded, color: AppTheme.error),
                                    title: const Text('Sign Out', style: TextStyle(color: AppTheme.error, fontWeight: FontWeight.bold)),
                                    onTap: () async {
                                      await authService.signOut();
                                      if (!context.mounted) return;
                                      context.go('/login');
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: isOwnProfile
              ? BottomNavigationBar(
                  currentIndex: _currentIndex,
                  selectedItemColor: AppTheme.primary,
                  unselectedItemColor: AppTheme.textMuted,
                  onTap: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                    if (index == 0) context.go('/home');
                    if (index == 1) context.go('/explore');
                    if (index == 2) context.go('/community');
                    if (index == 3) context.go('/saved');
                    if (index == 4) context.go('/profile');
                  },
                  items: const [
                    BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'Home'),
                    BottomNavigationBarItem(icon: Icon(Icons.explore_rounded), label: 'Explore'),
                    BottomNavigationBarItem(icon: Icon(Icons.people_alt_rounded), label: 'Community'),
                    BottomNavigationBarItem(icon: Icon(Icons.bookmark_outline_rounded), label: 'Saved'),
                    BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), label: 'Profile'),
                  ],
                )
              : null,
        );
      },
    );
  }

  Widget _buildStatColumn(String label, String count, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        children: [
          Text(count, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.8), fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
