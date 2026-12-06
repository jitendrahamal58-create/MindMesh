import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/idea_model.dart';
import '../../models/comment_model.dart';
import '../../services/auth_service.dart';
import '../../services/idea_service.dart';
import '../../services/social_service.dart';
import '../../core/theme/app_theme.dart';
import 'package:uuid/uuid.dart';

class IdeaDetailScreen extends StatefulWidget {
  final IdeaModel idea;
  const IdeaDetailScreen({super.key, required this.idea});

  @override
  State<IdeaDetailScreen> createState() => _IdeaDetailScreenState();
}

class _IdeaDetailScreenState extends State<IdeaDetailScreen> {
  final _commentController = TextEditingController();
  bool _isSubmitting = false;

  Future<void> _postComment() async {
    if (_commentController.text.trim().isEmpty) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final ideaService = Provider.of<IdeaService>(context, listen: false);
      final user = authService.currentUser;

      final authorId = user?.uid ?? 'guest_${DateTime.now().millisecondsSinceEpoch}';
      final anonymousAlias = user?.anonymousAlias ?? 'Cosmic Thinker #${DateTime.now().millisecond % 900 + 100}';

      final comment = CommentModel(
        id: const Uuid().v4(),
        ideaId: widget.idea.id,
        authorId: authorId,
        anonymousAlias: anonymousAlias,
        content: _commentController.text.trim(),
        createdAt: DateTime.now(),
      );

      await ideaService.addComment(comment);
      _commentController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error posting comment: $e'), backgroundColor: AppTheme.error),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _shareIdea() {
    final shareText = '💡 MindMesh Idea: "${widget.idea.title}" by ${widget.idea.anonymousAlias}\n\n${widget.idea.description}';
    Clipboard.setData(ClipboardData(text: shareText));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Idea copied to clipboard! Ready to share 📋')),
    );
  }

  void _showReportModal() {
    final detailsController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report Inappropriate Idea'),
        content: TextField(
          controller: detailsController,
          decoration: const InputDecoration(hintText: 'Describe why this content violates community guidelines...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final authService = Provider.of<AuthService>(context, listen: false);
              final socialService = Provider.of<SocialService>(context, listen: false);
              final messenger = ScaffoldMessenger.of(context);
              final user = authService.currentUser;
              if (user != null) {
                await socialService.reportUser(
                  reporterId: user.uid,
                  reportedUserId: widget.idea.authorId,
                  reason: 'Inappropriate Content',
                  details: 'Idea ID ${widget.idea.id}: ${detailsController.text.trim()}',
                );
              }
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              messenger.showSnackBar(
                const SnackBar(content: Text('Report submitted. Thank you! 🛡️')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Report'),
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
    final isBookmarked = user != null && user.bookmarkedIdeaIds.contains(widget.idea.id);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(widget.idea.category),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            onPressed: _shareIdea,
            tooltip: 'Share Idea',
          ),
          IconButton(
            icon: Icon(isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, color: isBookmarked ? AppTheme.primary : AppTheme.textMain),
            onPressed: user == null ? null : () => ideaService.toggleBookmark(user.uid, widget.idea.id),
            tooltip: 'Bookmark Idea',
          ),
          PopupMenuButton<String>(
            onSelected: (val) {
              if (val == 'report') _showReportModal();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'report', child: Text('Report Idea')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Author & Category Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(widget.idea.category, style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 13)),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          const Icon(Icons.person_outline_rounded, size: 16, color: AppTheme.textMuted),
                          const SizedBox(width: 4),
                          Text(widget.idea.anonymousAlias, style: const TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.w500, fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Idea Title
                  Text(widget.idea.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textMain, height: 1.3)),
                  const SizedBox(height: 16),

                  // Idea Description Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.deepIndigo.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(widget.idea.description, style: const TextStyle(fontSize: 16, height: 1.6, color: AppTheme.textMain)),
                  ),
                  const SizedBox(height: 20),

                  // Tags
                  if (widget.idea.tags.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: widget.idea.tags.map((tag) => Chip(
                        label: Text('#$tag', style: const TextStyle(color: AppTheme.primary, fontSize: 12)),
                        backgroundColor: AppTheme.primary.withValues(alpha: 0.08),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      )).toList(),
                    ),
                    const SizedBox(height: 24),
                  ],

                  const Divider(),
                  const SizedBox(height: 12),
                  const Text('Discussion & Comments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textMain)),
                  const SizedBox(height: 16),

                  // Comments Stream
                  StreamBuilder<List<CommentModel>>(
                    stream: ideaService.getCommentsStream(widget.idea.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
                      }
                      final comments = snapshot.data ?? [];
                      if (comments.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: Column(
                              children: const [
                                Text('💬', style: TextStyle(fontSize: 40)),
                                SizedBox(height: 8),
                                Text('No comments yet. Start the discussion!', style: TextStyle(color: AppTheme.textMuted)),
                              ],
                            ),
                          ),
                        );
                      }
                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: comments.length,
                        itemBuilder: (context, index) {
                          final comment = comments[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: AppTheme.primary.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Center(child: Text('🥷', style: TextStyle(fontSize: 14))),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(comment.anonymousAlias, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primary)),
                                    const Spacer(),
                                    Text('${comment.createdAt.hour}:${comment.createdAt.minute.toString().padLeft(2, '0')}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(comment.content, style: const TextStyle(fontSize: 14, height: 1.4, color: AppTheme.textMain)),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Comment Input Bar
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.divider),
                    ),
                    child: TextField(
                      controller: _commentController,
                      decoration: const InputDecoration(
                        hintText: 'Share your thoughts anonymously...',
                        border: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                      onSubmitted: (_) => _postComment(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Material(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _isSubmitting ? null : _postComment,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: _isSubmitting
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
