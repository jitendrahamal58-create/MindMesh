import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/messaging_model.dart';
import '../../services/auth_service.dart';
import '../../services/messaging_service.dart';
import '../../services/social_service.dart';
import '../../widgets/design_system/empty_state.dart';
import '../../widgets/mindmesh_avatar.dart';

class DirectChatScreen extends StatefulWidget {
  final String targetUserId;
  final String targetUserAlias;

  const DirectChatScreen({
    super.key,
    required this.targetUserId,
    required this.targetUserAlias,
  });

  @override
  State<DirectChatScreen> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<DirectChatScreen> {
  final _messageController = TextEditingController();
  bool? _isFriendVerified;

  @override
  void initState() {
    super.initState();
    _checkAuthorization();
  }

  Future<void> _checkAuthorization() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final messaging = Provider.of<MessagingService>(context, listen: false);
    final u = auth.currentUser;
    if (u == null) return;
    final ok = await messaging.areFriends(u.uid, widget.targetUserId);
    if (ok) {
      await messaging
          .markConversationRead(u.uid, widget.targetUserId)
          .catchError((_) {});
    }
    if (mounted) setState(() => _isFriendVerified = ok);
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isFriendVerified != true) return;
    final auth = Provider.of<AuthService>(context, listen: false);
    final messaging = Provider.of<MessagingService>(context, listen: false);
    final u = auth.currentUser;
    if (u == null) return;

    _messageController.clear();
    try {
      await messaging.sendMessage(
        senderId: u.uid,
        senderAlias: u.anonymousAlias,
        receiverId: widget.targetUserId,
        receiverAlias: widget.targetUserAlias,
        text: text,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Message failed: $e'),
            backgroundColor: AppTheme.error),
      );
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final messaging = Provider.of<MessagingService>(context, listen: false);
    final social = Provider.of<SocialService>(context, listen: false);
    final currentUser = auth.currentUser;

    if (currentUser == null || _isFriendVerified == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Row(
          children: [
            MindMeshAvatar(seed: widget.targetUserAlias, radius: 16),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.targetUserAlias,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'block') {
                await social.blockUser(
                  currentUser.uid,
                  widget.targetUserId,
                  targetAlias: widget.targetUserAlias,
                );
                if (!context.mounted) return;
                context.pop();
              } else if (v == 'report') {
                await social.reportUser(
                  reporterId: currentUser.uid,
                  reportedUserId: widget.targetUserId,
                  reason: 'Direct Chat Abuse',
                  details:
                      'Reported from conversation with ${widget.targetUserAlias}',
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Conversation reported.')),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'report', child: Text('Report')),
              PopupMenuItem(
                value: 'block',
                child: Text('Block User',
                    style: TextStyle(color: AppTheme.error)),
              ),
            ],
          ),
        ],
      ),
      body: _isFriendVerified == false
          ? MindMeshEmptyState(
              icon: Icons.lock_outline_rounded,
              title: 'Accepted Friendship Required',
              subtitle:
                  'Private messaging is only authorized between mutual MindMesh friends. Send and accept a friend request first.',
              actionLabel: 'Back to Community',
              onAction: () => context.go('/community'),
            )
          : Column(
              children: [
                Expanded(
                  child: StreamBuilder<List<DirectMessageModel>>(
                    stream: messaging.getMessagesStream(
                      currentUser.uid,
                      widget.targetUserId,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.primary),
                        );
                      }
                      final messages = snapshot.data ?? [];
                      if (messages.isEmpty) {
                        return const MindMeshEmptyState(
                          icon: Icons.forum_outlined,
                          title: 'Start your private conversation',
                          subtitle:
                              'Messages stay private between your anonymous profiles.',
                        );
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.all(18),
                        itemCount: messages.length,
                        itemBuilder: (context, i) {
                          final msg = messages[i];
                          final isMe = msg.senderId == currentUser.uid;
                          return Align(
                            alignment: isMe
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 520),
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 15, vertical: 11),
                              decoration: BoxDecoration(
                                color:
                                    isMe ? AppTheme.primary : AppTheme.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: isMe
                                    ? null
                                    : Border.all(color: AppTheme.divider),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    msg.text,
                                    style: TextStyle(
                                      color: isMe
                                          ? Colors.white
                                          : AppTheme.textMain,
                                      fontSize: 14,
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        DateFormat('HH:mm')
                                            .format(msg.timestamp),
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: isMe
                                              ? Colors.white70
                                              : AppTheme.textSubtle,
                                        ),
                                      ),
                                      if (isMe) ...[
                                        const SizedBox(width: 4),
                                        Icon(
                                          msg.isRead
                                              ? Icons.done_all_rounded
                                              : Icons.done_rounded,
                                          size: 13,
                                          color: msg.isRead
                                              ? const Color(0xFF7DF7E8)
                                              : Colors.white70,
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    color: AppTheme.surface,
                    border: Border(top: BorderSide(color: AppTheme.divider)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: const InputDecoration(
                            hintText: 'Write a private message...',
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _sendMessage,
                        child: const Icon(Icons.send_rounded, size: 18),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
