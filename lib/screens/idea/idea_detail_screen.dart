import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/comment_model.dart';
import '../../models/idea_model.dart';
import '../../services/auth_service.dart';
import '../../services/idea_service.dart';
import '../../services/social_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/mindmesh_avatar.dart';

class IdeaDetailScreen extends StatefulWidget {
  final IdeaModel idea;
  const IdeaDetailScreen({super.key, required this.idea});

  @override
  State<IdeaDetailScreen> createState() => _IdeaDetailScreenState();
}

class _IdeaDetailScreenState extends State<IdeaDetailScreen> {
  final _commentController = TextEditingController();
  CommentModel? _replyingTo;
  bool _isSubmitting = false;

  Future<void> _postComment(IdeaModel liveIdea) async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _isSubmitting) return;

    final authService = Provider.of<AuthService>(context, listen: false);
    final ideaService = Provider.of<IdeaService>(context, listen: false);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) return;

    setState(() => _isSubmitting = true);
    try {
      final comment = CommentModel(
        id: const Uuid().v4(),
        ideaId: liveIdea.id,
        authorId: user.uid,
        anonymousAlias: user.anonymousAlias,
        content: text,
        parentCommentId: _replyingTo?.id,
        createdAt: DateTime.now(),
      );

      await ideaService.addComment(comment);
      await authService.awardAchievement('helpful_contributor', 60);

      if (liveIdea.authorId.isNotEmpty && liveIdea.authorId != user.uid) {
        await socialService.sendNotification(
          userId: liveIdea.authorId,
          title: _replyingTo != null ? 'New Reply' : 'New Comment on Your Idea',
          body: '${user.anonymousAlias} commented on "${liveIdea.title}".',
          senderId: user.uid,
          senderAlias: user.anonymousAlias,
          senderAvatarSeed: user.avatarSeed,
          type: 'comment',
          targetId: liveIdea.id,
        );
      }

      _commentController.clear();
      if (mounted) setState(() => _replyingTo = null);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error posting comment: $e'),
          backgroundColor: AppTheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _shareIdea(IdeaModel idea) {
    final shareText =
        'MindMesh Idea: "${idea.title}" by ${idea.anonymousAlias}\n\n${idea.description}';
    Clipboard.setData(ClipboardData(text: shareText));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Idea copied to clipboard.')),
    );
  }

  Future<void> _confirmDelete(IdeaModel idea, String currentUserId, bool isAdmin) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Idea?'),
        content: const Text(
            'This will permanently remove your idea from MindMesh. This action cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ideaService = Provider.of<IdeaService>(context, listen: false);
    try {
      await ideaService.deleteIdea(
        ideaId: idea.id,
        currentUserId: currentUserId,
        isAdmin: isAdmin,
      );
      if (!mounted) return;
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Idea deleted.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e'), backgroundColor: AppTheme.error),
      );
    }
  }

  void _showReportDialog(IdeaModel idea) {
    final detailsController = TextEditingController();
    String reason = 'Inappropriate Content';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report Idea'),
        content: StatefulBuilder(
          builder: (context, setDState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: reason,
                items: const [
                  DropdownMenuItem(value: 'Spam', child: Text('Spam')),
                  DropdownMenuItem(
                      value: 'Inappropriate Content',
                      child: Text('Inappropriate Content')),
                  DropdownMenuItem(value: 'Harassment', child: Text('Harassment')),
                  DropdownMenuItem(value: 'Plagiarism', child: Text('Plagiarism')),
                ],
                onChanged: (v) {
                  if (v != null) setDState(() => reason = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: detailsController,
                maxLines: 3,
                decoration:
                    const InputDecoration(hintText: 'Explain the issue...'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () async {
              final auth = Provider.of<AuthService>(context, listen: false);
              final social = Provider.of<SocialService>(context, listen: false);
              final u = auth.currentUser;
              if (u != null) {
                await social.reportUser(
                  reporterId: u.uid,
                  reportedUserId: idea.authorId,
                  targetIdeaId: idea.id,
                  reason: reason,
                  details: detailsController.text.trim(),
                );
              }
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Report submitted for moderation.')),
              );
            },
            child: const Text('Submit Report'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final ideaService = Provider.of<IdeaService>(context, listen: false);
    final user = authService.currentUser;

    return StreamBuilder<IdeaModel?>(
      stream: ideaService.getIdeaByIdStream(widget.idea.id),
      builder: (context, liveSnap) {
        final idea = liveSnap.data ?? widget.idea;
        final isOwner = user != null && user.uid == idea.authorId;
        final isBookmarked =
            user != null && user.bookmarkedIdeaIds.contains(idea.id);
        final isUpvoted =
            user != null && idea.upvotedUserIds.contains(user.uid);
        final catColor = AppConstants.colorForCategory(idea.category);

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: Text(idea.category),
            actions: [
              IconButton(
                icon: const Icon(Icons.alt_route_rounded),
                tooltip: 'Remix Idea',
                onPressed: () =>
                    context.push('/create', extra: {'remixParent': idea}),
              ),
              IconButton(
                icon: const Icon(Icons.share_outlined),
                tooltip: 'Share',
                onPressed: () => _shareIdea(idea),
              ),
              IconButton(
                icon: Icon(
                  isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: isBookmarked ? AppTheme.primary : AppTheme.textMain,
                ),
                onPressed: user == null
                    ? null
                    : () => ideaService.toggleBookmark(user.uid, idea.id),
              ),
              PopupMenuButton<String>(
                onSelected: (val) {
                  if (val == 'edit') {
                    context.push('/create', extra: {'editingIdea': idea});
                  } else if (val == 'delete' && user != null) {
                    _confirmDelete(idea, user.uid, user.isAdmin);
                  } else if (val == 'report') {
                    _showReportDialog(idea);
                  } else if (val == 'ai') {
                    context.go('/ai-assistant');
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'ai',
                    child: Text('Improve in AI Studio'),
                  ),
                  if (isOwner)
                    const PopupMenuItem(value: 'edit', child: Text('Edit Idea')),
                  if (isOwner || (user?.isAdmin ?? false))
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete Idea',
                          style: TextStyle(color: AppTheme.error)),
                    ),
                  if (!isOwner)
                    const PopupMenuItem(
                        value: 'report', child: Text('Report Idea')),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 880),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (idea.imageUrl != null && idea.imageUrl!.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Image.network(
                                idea.imageUrl!,
                                height: 240,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const SizedBox.shrink(),
                              ),
                            ),
                          if (idea.imageUrl != null && idea.imageUrl!.isNotEmpty)
                            const SizedBox(height: 18),

                          // Author + Category + Date Header
                          Row(
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(24),
                                onTap: () => context
                                    .push('/user-profile/${idea.authorId}'),
                                child: Row(
                                  children: [
                                    MindMeshAvatar(
                                      seed: idea.anonymousAlias,
                                      radius: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          idea.anonymousAlias,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5,
                                            color: AppTheme.deepIndigo,
                                          ),
                                        ),
                                        Text(
                                          DateFormat('MMM d, yyyy · HH:mm')
                                              .format(idea.createdAt),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSubtle,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: catColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Icon(AppConstants.iconForCategory(idea.category),
                                        size: 15, color: catColor),
                                    const SizedBox(width: 6),
                                    Text(
                                      idea.category,
                                      style: TextStyle(
                                        color: catColor,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          if (idea.isRemix && idea.parentIdeaTitle != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppTheme.secondarySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Remixed from "${idea.parentIdeaTitle}" by ${idea.parentAuthorAlias ?? 'Original Author'}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0F766E),
                                    ),
                                  ),
                                  if (idea.remixSummary != null &&
                                      idea.remixSummary!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'What changed: ${idea.remixSummary}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textMain,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 16),
                          Text(
                            idea.title,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.deepIndigo,
                              height: 1.25,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 14),

                          PremiumGlassCard(
                            child: Text(
                              idea.description,
                              style: const TextStyle(
                                fontSize: 15.5,
                                height: 1.65,
                                color: AppTheme.textMain,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          if (idea.tags.isNotEmpty) ...[
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: idea.tags
                                  .map(
                                    (t) => Chip(
                                      backgroundColor: AppTheme.primarySoft,
                                      side: BorderSide.none,
                                      label: Text(
                                        '#$t',
                                        style: const TextStyle(
                                          color: AppTheme.primary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 14),
                          ],

                          // Interactive Action Strip: Upvote, Reactions, Remix, Collaborate
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              ElevatedButton.icon(
                                onPressed: user == null
                                    ? null
                                    : () =>
                                        ideaService.toggleUpvote(idea.id, user.uid),
                                icon: Icon(
                                  isUpvoted
                                      ? Icons.thumb_up_rounded
                                      : Icons.thumb_up_outlined,
                                  size: 16,
                                ),
                                label: Text('${idea.upvotes} Upvotes'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isUpvoted
                                      ? AppTheme.primary
                                      : AppTheme.deepIndigo,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    ideaService.reactToIdea(idea.id, 'inspired'),
                                icon: const Icon(Icons.lightbulb_outline_rounded,
                                    size: 16, color: AppTheme.warning),
                                label: Text(
                                    'Inspired (${idea.reactions['inspired'] ?? 0})'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    ideaService.reactToIdea(idea.id, 'genius'),
                                icon: const Icon(Icons.auto_awesome_outlined,
                                    size: 16, color: AppTheme.primary),
                                label: Text(
                                    'Brilliant (${idea.reactions['genius'] ?? 0})'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => context.push('/create',
                                    extra: {'remixParent': idea}),
                                icon: const Icon(Icons.alt_route_rounded,
                                    size: 16, color: AppTheme.secondary),
                                label: Text('Remix (${idea.remixCount})'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => context.go('/rooms'),
                                icon: const Icon(Icons.groups_outlined, size: 16),
                                label: const Text('Brainstorm Room'),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Remix Branches Stream
                          StreamBuilder<List<IdeaModel>>(
                            stream: ideaService.getRemixesStream(idea.id),
                            builder: (context, remixSnap) {
                              final remixes = remixSnap.data ?? [];
                              if (remixes.isEmpty) return const SizedBox.shrink();
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Idea Remixes (${remixes.length})',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.deepIndigo,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  ...remixes.map(
                                    (rx) => PremiumGlassCard(
                                      margin: const EdgeInsets.only(bottom: 10),
                                      padding: const EdgeInsets.all(14),
                                      onTap: () =>
                                          context.push('/idea-detail', extra: rx),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.alt_route_rounded,
                                              color: AppTheme.secondary),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  rx.title,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                Text(
                                                  'By ${rx.anonymousAlias}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppTheme.textMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(Icons.chevron_right_rounded),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                ],
                              );
                            },
                          ),

                          // Related Ideas (computed from real tag/category overlap)
                          StreamBuilder<List<IdeaModel>>(
                            stream: ideaService.getIdeasStream(limit: 30),
                            builder: (context, poolSnap) {
                              final related = IdeaService.findRelatedIdeas(
                                idea,
                                poolSnap.data ?? [],
                                maxResults: 3,
                              );
                              if (related.isEmpty) return const SizedBox.shrink();
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Related Ideas',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.deepIndigo,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 12,
                                    children: related.map((rel) {
                                      return SizedBox(
                                        width: 270,
                                        child: PremiumGlassCard(
                                          padding: const EdgeInsets.all(14),
                                          onTap: () => context.push(
                                            '/idea-detail',
                                            extra: rel,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                rel.category,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppConstants
                                                      .colorForCategory(
                                                          rel.category),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                rel.title,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                rel.anonymousAlias,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: AppTheme.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                  const SizedBox(height: 22),
                                ],
                              );
                            },
                          ),

                          const Divider(),
                          const SizedBox(height: 12),
                          Text(
                            'Discussion (${idea.commentCount})',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.deepIndigo,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Threaded Comments & Replies
                          StreamBuilder<List<CommentModel>>(
                            stream: ideaService.getCommentsStream(idea.id),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(20),
                                    child: CircularProgressIndicator(
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                );
                              }
                              final all = snapshot.data ?? [];
                              if (all.isEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 28),
                                  child: Center(
                                    child: Text(
                                      'No comments yet. Start a constructive anonymous discussion below.',
                                      style: TextStyle(color: AppTheme.textMuted),
                                    ),
                                  ),
                                );
                              }

                              final roots = all
                                  .where((c) => c.parentCommentId == null)
                                  .toList();
                              final repliesByParent = <String, List<CommentModel>>{};
                              for (final c in all) {
                                if (c.parentCommentId != null) {
                                  repliesByParent
                                      .putIfAbsent(c.parentCommentId!, () => [])
                                      .add(c);
                                }
                              }

                              return Column(
                                children: roots.map((comment) {
                                  final replies =
                                      repliesByParent[comment.id] ?? const [];
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _CommentTile(
                                        comment: comment,
                                        isOwner: user?.uid == comment.authorId,
                                        onReply: () =>
                                            setState(() => _replyingTo = comment),
                                        onDelete: user == null
                                            ? null
                                            : () => ideaService.deleteComment(
                                                comment, user.uid),
                                      ),
                                      ...replies.map(
                                        (r) => Padding(
                                          padding: const EdgeInsets.only(left: 32),
                                          child: _CommentTile(
                                            comment: r,
                                            isOwner: user?.uid == r.authorId,
                                            isReply: true,
                                            onDelete: user == null
                                                ? null
                                                : () => ideaService.deleteComment(
                                                    r, user.uid),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Comment / Reply Input Bar
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(
                  color: AppTheme.surface,
                  border: Border(top: BorderSide(color: AppTheme.divider)),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 880),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_replyingTo != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                const Icon(Icons.reply_rounded,
                                    size: 16, color: AppTheme.primary),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Replying to ${_replyingTo!.anonymousAlias}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.close_rounded, size: 16),
                                  onPressed: () =>
                                      setState(() => _replyingTo = null),
                                ),
                              ],
                            ),
                          ),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _commentController,
                                decoration: InputDecoration(
                                  hintText: _replyingTo != null
                                      ? 'Write an anonymous reply...'
                                      : 'Add constructive feedback anonymously...',
                                ),
                                onSubmitted: (_) => _postComment(idea),
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed:
                                  _isSubmitting ? null : () => _postComment(idea),
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.send_rounded, size: 18),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CommentTile extends StatelessWidget {
  final CommentModel comment;
  final bool isOwner;
  final bool isReply;
  final VoidCallback? onReply;
  final VoidCallback? onDelete;

  const _CommentTile({
    required this.comment,
    required this.isOwner,
    this.isReply = false,
    this.onReply,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      backgroundColor: isReply ? AppTheme.background : AppTheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MindMeshAvatar(seed: comment.anonymousAlias, radius: 13),
              const SizedBox(width: 8),
              Text(
                comment.anonymousAlias,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                DateFormat('MMM d · HH:mm').format(comment.createdAt),
                style: const TextStyle(fontSize: 11, color: AppTheme.textSubtle),
              ),
              const Spacer(),
              if (!isReply && onReply != null)
                TextButton(
                  onPressed: onReply,
                  child: const Text('Reply', style: TextStyle(fontSize: 12)),
                ),
              if (isOwner && onDelete != null)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline_rounded,
                      size: 17, color: AppTheme.error),
                  onPressed: onDelete,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            comment.content,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AppTheme.textMain,
            ),
          ),
        ],
      ),
    );
  }
}
