import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/notification_model.dart';
import '../../services/auth_service.dart';
import '../../services/social_service.dart';
import '../../widgets/design_system/empty_state.dart';
import '../../widgets/glass_card.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  IconData _iconForType(String type) {
    switch (type) {
      case 'follower':
        return Icons.person_add_alt_1_outlined;
      case 'friend_request':
      case 'friend_accept':
        return Icons.handshake_outlined;
      case 'comment':
        return Icons.chat_bubble_outline_rounded;
      case 'upvote':
        return Icons.thumb_up_outlined;
      case 'achievement':
        return Icons.emoji_events_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  void _handleDeepLink(BuildContext context, NotificationModel n) {
    if (n.type == 'friend_request') {
      context.go('/community', extra: 4);
    } else if (n.type == 'follower' || n.type == 'friend_accept') {
      if (n.targetId != null && n.targetId!.isNotEmpty) {
        context.push('/user-profile/${n.targetId}');
      }
    } else if (n.type == 'comment' || n.type == 'upvote') {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final social = Provider.of<SocialService>(context, listen: false);
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (user != null)
            TextButton.icon(
              onPressed: () => social.markAllNotificationsAsRead(user.uid),
              icon: const Icon(Icons.done_all_rounded, size: 17),
              label: const Text('Mark All Read'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: user == null
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : StreamBuilder<List<NotificationModel>>(
              stream: social.getNotificationsStream(user.uid),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppTheme.primary),
                  );
                }
                final items = snap.data ?? [];
                if (items.isEmpty) {
                  return const MindMeshEmptyState(
                    icon: Icons.notifications_none_rounded,
                    title: 'All caught up',
                    subtitle:
                        'New followers, friend requests, comments, and achievements will appear here.',
                  );
                }

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final n = items[i];
                        return PremiumGlassCard(
                          backgroundColor: n.isRead
                              ? AppTheme.surface
                              : AppTheme.primarySoft.withValues(alpha: 0.45),
                          onTap: () async {
                            if (!n.isRead) {
                              await social.markNotificationAsRead(n.id);
                            }
                            if (!context.mounted) return;
                            _handleDeepLink(context, n);
                          },
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppTheme.primarySoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _iconForType(n.type),
                                  color: AppTheme.primary,
                                  size: 20,
                                ),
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
                                            n.title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14.5,
                                              color: AppTheme.deepIndigo,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          DateFormat('MMM d · HH:mm')
                                              .format(n.createdAt),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.textSubtle,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      n.body,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!n.isRead)
                                Container(
                                  margin: const EdgeInsets.only(left: 8, top: 6),
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }
}
