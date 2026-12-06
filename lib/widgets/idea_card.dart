import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/idea_model.dart';
import 'mindmesh_avatar.dart';

enum IdeaCardVariant { featured, standard, compact }

class MindMeshIdeaCard extends StatefulWidget {
  final IdeaModel idea;
  final String? currentUserId;
  final bool isBookmarked;
  final IdeaCardVariant variant;
  final VoidCallback? onUpvote;
  final VoidCallback? onBookmark;
  final VoidCallback? onRemix;

  const MindMeshIdeaCard({
    super.key,
    required this.idea,
    required this.currentUserId,
    required this.isBookmarked,
    this.variant = IdeaCardVariant.standard,
    this.onUpvote,
    this.onBookmark,
    this.onRemix,
  });

  @override
  State<MindMeshIdeaCard> createState() => _MindMeshIdeaCardState();
}

class _MindMeshIdeaCardState extends State<MindMeshIdeaCard> {
  bool _hovered = false;

  void _shareIdea(BuildContext context) {
    final text =
        'MindMesh Idea: "${widget.idea.title}" by ${widget.idea.anonymousAlias}\n\n${widget.idea.description}';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Idea link and summary copied to clipboard.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final idea = widget.idea;
    final catColor = AppConstants.colorForCategory(idea.category);
    final catIcon = AppConstants.iconForCategory(idea.category);
    final isUpvoted = widget.currentUserId != null &&
        idea.upvotedUserIds.contains(widget.currentUserId);
    final isFeatured = widget.variant == IdeaCardVariant.featured;
    final isCompact = widget.variant == IdeaCardVariant.compact;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _hovered
                ? catColor.withValues(alpha: 0.45)
                : AppTheme.divider,
            width: _hovered ? 1.4 : 1.0,
          ),
          boxShadow: _hovered ? AppTheme.hoverShadow : AppTheme.cardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => context.push('/idea-detail', extra: idea),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Visual Cover Header (real image or geometric category illustration)
                if (!isCompact)
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(17),
                    ),
                    child: (idea.imageUrl != null && idea.imageUrl!.isNotEmpty)
                        ? SizedBox(
                            height: isFeatured ? 156 : 116,
                            width: double.infinity,
                            child: Image.network(
                              idea.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _CategoryBanner(
                                category: idea.category,
                                color: catColor,
                                icon: catIcon,
                                height: isFeatured ? 140 : 96,
                                isRemix: idea.isRemix,
                              ),
                            ),
                          )
                        : _CategoryBanner(
                            category: idea.category,
                            color: catColor,
                            icon: catIcon,
                            height: isFeatured ? 116 : 74,
                            isRemix: idea.isRemix,
                          ),
                  ),

                Padding(
                  padding: EdgeInsets.all(isCompact ? 14 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Author + Category + Date row (overflow-safe down to 320px mobile)
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                if (idea.authorId.isNotEmpty) {
                                  context.push('/user-profile/${idea.authorId}');
                                }
                              },
                              child: Row(
                                children: [
                                  MindMeshAvatar(
                                    seed: idea.anonymousAlias,
                                    radius: 13,
                                  ),
                                  const SizedBox(width: 7),
                                  Flexible(
                                    child: Text(
                                      idea.anonymousAlias,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textMain,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '· ${DateFormat('MMM d').format(idea.createdAt)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textSubtle,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            flex: 0,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 132),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: catColor.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(catIcon, size: 12, color: catColor),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        idea.category,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: catColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (idea.isRemix && idea.parentIdeaTitle != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.secondarySoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.alt_route_rounded,
                                size: 13,
                                color: AppTheme.secondary,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Remix of "${idea.parentIdeaTitle}"',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F766E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 10),
                      Text(
                        idea.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isFeatured ? 18 : 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.deepIndigo,
                          height: 1.28,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        idea.description,
                        maxLines: isFeatured ? 3 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textMuted,
                          height: 1.45,
                        ),
                      ),

                      if (idea.tags.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: idea.tags.take(4).map((tag) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.background,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: AppTheme.divider),
                              ),
                              child: Text(
                                '#$tag',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primary,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],

                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 10),

                      // Action Bar: Upvote, Comment, Remix, Share, Bookmark (overflow-safe)
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _ActionPill(
                                  icon: isUpvoted
                                      ? Icons.thumb_up_rounded
                                      : Icons.thumb_up_outlined,
                                  label: '${idea.upvotes}',
                                  active: isUpvoted,
                                  onTap: widget.onUpvote,
                                ),
                                _ActionPill(
                                  icon: Icons.chat_bubble_outline_rounded,
                                  label: '${idea.commentCount}',
                                  onTap: () =>
                                      context.push('/idea-detail', extra: idea),
                                ),
                                _ActionPill(
                                  icon: Icons.alt_route_rounded,
                                  label: idea.remixCount > 0
                                      ? '${idea.remixCount}'
                                      : 'Remix',
                                  onTap: widget.onRemix ??
                                      () => context.push('/create', extra: {
                                            'remixParent': idea,
                                          }),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            padding: const EdgeInsets.all(4),
                            icon: const Icon(
                              Icons.share_outlined,
                              size: 17,
                              color: AppTheme.textMuted,
                            ),
                            tooltip: 'Copy & Share',
                            onPressed: () => _shareIdea(context),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            padding: const EdgeInsets.all(4),
                            icon: Icon(
                              widget.isBookmarked
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              size: 18,
                              color: widget.isBookmarked
                                  ? AppTheme.primary
                                  : AppTheme.textMuted,
                            ),
                            tooltip: widget.isBookmarked ? 'Saved' : 'Bookmark',
                            onPressed: widget.onBookmark,
                          ),
                        ],
                      ),
                    ],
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

class _CategoryBanner extends StatelessWidget {
  final String category;
  final Color color;
  final IconData icon;
  final double height;
  final bool isRemix;

  const _CategoryBanner({
    required this.category,
    required this.color,
    required this.icon,
    required this.height,
    required this.isRemix,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.16),
            AppTheme.deepIndigo.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -18,
            child: Container(
              width: height * 1.1,
              height: height * 1.1,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.12),
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 12,
            child: Icon(icon, size: height * 0.42, color: color.withValues(alpha: 0.35)),
          ),
          if (isRemix)
            Positioned(
              left: 14,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.deepIndigo,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'REMIX',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  const _ActionPill({
    required this.icon,
    required this.label,
    this.active = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppTheme.primary : AppTheme.background,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: active ? AppTheme.primary : AppTheme.divider,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? Colors.white : AppTheme.textMuted,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : AppTheme.textMain,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
