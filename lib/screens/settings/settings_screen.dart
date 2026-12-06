import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/social_service.dart';
import '../../widgets/design_system/mindmesh_shell.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/mindmesh_avatar.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  void _showLegalModal(String title, String body) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(body, style: const TextStyle(fontSize: 13.5, height: 1.5)),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAccountDeletion(AuthService authService) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account Permanently?'),
        content: const Text(
          'Your private credentials and personal profile metadata will be removed. Public posts will remain anonymized under "Deleted Thinker". This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Account'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await authService.deleteAccount();
      if (!mounted) return;
      context.go('/login');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Account deletion requires a recent login. Sign out, sign back in, and try again. ($e)'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final social = Provider.of<SocialService>(context, listen: false);
    final user = auth.currentUser;

    return MindMeshShell(
      activeRoute: '/settings',
      pageTitle: 'Settings, Privacy & Safety',
      child: user == null
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Identity Summary Card
                    PremiumGlassCard(
                      child: Row(
                        children: [
                          MindMeshAvatar(
                              seed: user.avatarSeed, radius: 26, showBorder: true),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.anonymousAlias,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    color: AppTheme.deepIndigo,
                                  ),
                                ),
                                Text(
                                  user.isAnonymousAccount
                                      ? 'Anonymous Firebase Guest Session'
                                      : 'Private Account Protected',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.secondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () => context.go('/profile'),
                            child: const Text('Edit Profile'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Appearance & Language
                    const Text(
                      'Appearance & Preferences',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: AppTheme.deepIndigo,
                      ),
                    ),
                    const SizedBox(height: 8),
                    PremiumGlassCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.brightness_6_outlined,
                                color: AppTheme.primary),
                            title: const Text('Theme Mode',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            trailing: DropdownButton<ThemeMode>(
                              value: auth.themeMode,
                              underline: const SizedBox.shrink(),
                              items: const [
                                DropdownMenuItem(
                                    value: ThemeMode.light,
                                    child: Text('Light')),
                                DropdownMenuItem(
                                    value: ThemeMode.dark,
                                    child: Text('Dark')),
                                DropdownMenuItem(
                                    value: ThemeMode.system,
                                    child: Text('System')),
                              ],
                              onChanged: (m) {
                                if (m != null) auth.setThemeMode(m);
                              },
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.language_rounded,
                                color: AppTheme.primary),
                            title: const Text('Language',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            trailing: DropdownButton<String>(
                              value: auth.languageCode,
                              underline: const SizedBox.shrink(),
                              items: const [
                                DropdownMenuItem(
                                    value: 'en', child: Text('English')),
                                DropdownMenuItem(
                                    value: 'ko', child: Text('한국어')),
                              ],
                              onChanged: (c) {
                                if (c != null) auth.setLanguageCode(c);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Privacy Controls
                    const Text(
                      'Anonymous Visibility & Privacy',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: AppTheme.deepIndigo,
                      ),
                    ),
                    const SizedBox(height: 8),
                    PremiumGlassCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Column(
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Visible in Community Discovery',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: const Text(
                              'Allow other anonymous creators to discover your public alias.',
                              style: TextStyle(fontSize: 12),
                            ),
                            value: user.isDiscoveryVisible,
                            onChanged: (val) => auth.updatePrivacySettings(
                              isDiscoveryVisible: val,
                              allowFriendRequests: user.allowFriendRequests,
                            ),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Allow Friend Requests',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: const Text(
                              'Let thinkers invite you to connect as mutual anonymous friends.',
                              style: TextStyle(fontSize: 12),
                            ),
                            value: user.allowFriendRequests,
                            onChanged: (val) => auth.updatePrivacySettings(
                              isDiscoveryVisible: user.isDiscoveryVisible,
                              allowFriendRequests: val,
                            ),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Activity Notifications',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: const Text(
                              'Persisted in Firestore for comments, followers, and friend requests.',
                              style: TextStyle(fontSize: 12),
                            ),
                            value: user.pushNotificationsEnabled,
                            onChanged: (val) =>
                                auth.updateNotificationPreferences(
                              pushNotificationsEnabled: val,
                              emailDigestEnabled: user.emailDigestEnabled,
                            ),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Weekly Digest Preference',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            value: user.emailDigestEnabled,
                            onChanged: (val) =>
                                auth.updateNotificationPreferences(
                              pushNotificationsEnabled:
                                  user.pushNotificationsEnabled,
                              emailDigestEnabled: val,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Blocked Accounts Manager
                    const Text(
                      'Blocked Accounts',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: AppTheme.deepIndigo,
                      ),
                    ),
                    const SizedBox(height: 8),
                    PremiumGlassCard(
                      child: StreamBuilder<List<Map<String, dynamic>>>(
                        stream: social.getBlockedUsersStream(user.uid),
                        builder: (context, snap) {
                          final blocked = snap.data ?? [];
                          if (blocked.isEmpty) {
                            return const Text(
                              'You have not blocked any accounts.',
                              style: TextStyle(
                                  fontSize: 13, color: AppTheme.textMuted),
                            );
                          }
                          return Column(
                            children: blocked.map((b) {
                              final bid = (b['blockedId'] ?? '').toString();
                              final alias = (b['blockedAlias'] ?? bid).toString();
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(alias),
                                trailing: OutlinedButton(
                                  onPressed: () =>
                                      social.unblockUser(user.uid, bid),
                                  child: const Text('Unblock'),
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Account, Export, Legal & Deletion
                    const Text(
                      'Security, Data & Legal',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: AppTheme.deepIndigo,
                      ),
                    ),
                    const SizedBox(height: 8),
                    PremiumGlassCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Column(
                        children: [
                          if (user.email.isNotEmpty) ...[
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.lock_reset_rounded,
                                  color: AppTheme.primary),
                              title: const Text('Send Password Reset Email'),
                              onTap: () async {
                                await auth.resetPassword(user.email);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(
                                          'Password reset email sent to ${user.email}')),
                                );
                              },
                            ),
                            const Divider(height: 1),
                          ],
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.download_outlined,
                                color: AppTheme.secondary),
                            title: const Text('Export My Profile Data (JSON)'),
                            onTap: () {
                              final json = auth.exportUserDataJson();
                              Clipboard.setData(ClipboardData(text: json));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Profile JSON export copied to clipboard.'),
                                ),
                              );
                            },
                          ),
                          const Divider(height: 1),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.description_outlined,
                                color: AppTheme.textMuted),
                            title: const Text('Terms of Service & Privacy Policy'),
                            onTap: () => _showLegalModal(
                              'MindMesh Privacy Policy & Terms',
                              'MindMesh separates private authentication credentials (/users_private) from public anonymous identities (/users). '
                                  'Your real name and email are never displayed publicly. Users must refrain from harassment, spam, or unlawful content. '
                                  'For support or moderation inquiries, contact the MindMesh Capstone Team at Tongmyong University.',
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.delete_forever_outlined,
                                color: AppTheme.error),
                            title: const Text(
                              'Delete Account',
                              style: TextStyle(
                                color: AppTheme.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onTap: () => _confirmAccountDeletion(auth),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.logout_rounded,
                                color: AppTheme.error),
                            title: const Text(
                              'Sign Out',
                              style: TextStyle(
                                color: AppTheme.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onTap: () async {
                              await auth.signOut();
                              if (!context.mounted) return;
                              context.go('/login');
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
    );
  }
}
