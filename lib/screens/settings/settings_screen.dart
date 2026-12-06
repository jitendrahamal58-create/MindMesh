import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/mindmesh_avatar.dart';
import '../../core/theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _isDiscoveryVisible;
  late bool _allowFriendRequests;
  bool _emailNotifications = true;
  bool _pushNotifications = true;

  @override
  void initState() {
    super.initState();
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    _isDiscoveryVisible = user?.isDiscoveryVisible ?? true;
    _allowFriendRequests = user?.allowFriendRequests ?? true;
  }

  void _showEditAliasDialog(BuildContext context, AuthService authService) {
    final user = authService.currentUser;
    final aliasController = TextEditingController(text: user?.anonymousAlias);
    final bioController = TextEditingController(text: user?.bio);
    final interestsController = TextEditingController(text: user?.interests.join(', '));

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
            const Text('Edit Anonymous Identity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: aliasController,
              decoration: const InputDecoration(labelText: 'Anonymous Alias'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: bioController,
              decoration: const InputDecoration(labelText: 'Short Bio'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: interestsController,
              decoration: const InputDecoration(labelText: 'Interests (comma separated)'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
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
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Profile updated! ✨')),
                );
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Account & Privacy Settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Profile Card Header
            if (user != null)
              PremiumGlassCard(
                child: Row(
                  children: [
                    MindMeshAvatar(seed: user.avatarSeed, radius: 28, showBorder: true),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.anonymousAlias, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 2),
                          Text('Protected Identity', style: TextStyle(color: AppTheme.textMuted.withValues(alpha: 0.8), fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_rounded, color: AppTheme.primary),
                      onPressed: () => _showEditAliasDialog(context, authService),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),

            // Privacy Section
            const Text('Privacy Controls', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMain)),
            const SizedBox(height: 10),
            PremiumGlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  SwitchListTile(
                    activeThumbColor: AppTheme.primary,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Visible in Discover People', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Allow other anonymous creators to find you in community discovery.', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    value: _isDiscoveryVisible,
                    onChanged: (val) async {
                      setState(() => _isDiscoveryVisible = val);
                      await authService.updatePrivacySettings(
                        isDiscoveryVisible: val,
                        allowFriendRequests: _allowFriendRequests,
                      );
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    activeThumbColor: AppTheme.primary,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Allow Friend Requests', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Allow members to send you mutual friendship invitations.', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    value: _allowFriendRequests,
                    onChanged: (val) async {
                      setState(() => _allowFriendRequests = val);
                      await authService.updatePrivacySettings(
                        isDiscoveryVisible: _isDiscoveryVisible,
                        allowFriendRequests: val,
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Notifications Preferences
            const Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMain)),
            const SizedBox(height: 10),
            PremiumGlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  SwitchListTile(
                    activeThumbColor: AppTheme.primary,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Push Activity Alerts', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Get notified when users follow you or comment on your ideas.', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    value: _pushNotifications,
                    onChanged: (val) => setState(() => _pushNotifications = val),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    activeThumbColor: AppTheme.primary,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Email Digest', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Receive weekly summaries of trending brainstorming topics.', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    value: _emailNotifications,
                    onChanged: (val) => setState(() => _emailNotifications = val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Security & Account Management
            const Text('Account & Security', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMain)),
            const SizedBox(height: 10),
            PremiumGlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.lock_reset_rounded, color: AppTheme.primary),
                    title: const Text('Send Password Reset Email', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    onTap: () async {
                      if (user?.email.isNotEmpty == true) {
                        await authService.resetPassword(user!.email);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Password reset link sent to ${user.email} 📧')),
                        );
                      }
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.logout_rounded, color: AppTheme.error),
                    title: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.error, fontSize: 14)),
                    onTap: () async {
                      await authService.signOut();
                      if (!mounted) return;
                      context.go('/login');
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
}
