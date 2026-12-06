import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/social_service.dart';
import '../../models/notification_model.dart';
import '../../widgets/mindmesh_avatar.dart';
import '../../widgets/glass_card.dart';
import '../../core/theme/app_theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Social Activity & Notifications'),
        actions: [
          TextButton(
            onPressed: () async {
              await socialService.markAllNotificationsAsRead(currentUser.uid);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All notifications marked as read! ✔️')),
              );
            },
            child: const Text('Mark all read', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: socialService.getNotificationsStream(currentUser.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
          }

          final notifications = snapshot.data ?? [];

          if (notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🔔', style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 12),
                  const Text(
                    'No social notifications yet',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'When people follow you, send friend requests, or comment on your ideas, you will see them here!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notif = notifications[index];
              final isUnread = !notif.isRead;

              return PremiumGlassCard(
                margin: const EdgeInsets.only(bottom: 10),
                backgroundColor: isUnread ? AppTheme.primary.withOpacity(0.04) : Colors.white,
                onTap: () async {
                  await socialService.markNotificationAsRead(notif.id);
                  if (!context.mounted) return;

                  if (notif.type == 'follower' || notif.type == 'friend_request' || notif.type == 'friend_accept') {
                    if (notif.senderId != null) {
                      context.push('/user-profile/${notif.senderId}');
                    } else {
                      context.push('/community');
                    }
                  }
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (notif.senderAvatarSeed != null)
                      MindMeshAvatar(seed: notif.senderAvatarSeed!, radius: 22, showBadge: true, badgeEmoji: _getBadgeEmoji(notif.type))
                    else
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Center(child: Text(_getBadgeEmoji(notif.type), style: const TextStyle(fontSize: 20))),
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
                                  notif.title,
                                  style: TextStyle(
                                    fontWeight: isUnread ? FontWeight.bold : FontWeight.w600,
                                    fontSize: 14,
                                    color: AppTheme.textMain,
                                  ),
                                ),
                              ),
                              if (isUnread)
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            notif.body,
                            style: const TextStyle(color: AppTheme.textMuted, fontSize: 13, height: 1.3),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _formatTime(notif.createdAt),
                            style: TextStyle(color: AppTheme.textMuted.withOpacity(0.7), fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  static String _getBadgeEmoji(String type) {
    switch (type) {
      case 'follower':
        return '✨';
      case 'friend_request':
        return '🤝';
      case 'friend_accept':
        return '🎉';
      case 'comment':
        return '💬';
      case 'upvote':
        return '👍';
      default:
        return '🔔';
    }
  }

  static String _formatTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
