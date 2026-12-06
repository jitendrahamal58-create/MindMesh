import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';
import '../models/social_relationship_model.dart';

class FollowButton extends StatelessWidget {
  final bool isFollowing;
  final VoidCallback onPressed;
  final bool isCompact;

  const FollowButton({
    super.key,
    required this.isFollowing,
    required this.onPressed,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(
        isFollowing ? Icons.check_rounded : Icons.person_add_alt_1_outlined,
        size: isCompact ? 15 : 17,
      ),
      label: Text(
        isFollowing ? 'Following' : 'Follow',
        style: TextStyle(
          fontSize: isCompact ? 12.5 : 13.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: isFollowing ? AppTheme.primarySoft : AppTheme.primary,
        foregroundColor: isFollowing ? AppTheme.primary : Colors.white,
        side: BorderSide(
          color: isFollowing
              ? AppTheme.primary.withValues(alpha: 0.35)
              : AppTheme.primary,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 12 : 16,
          vertical: isCompact ? 8 : 11,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class FriendRequestButton extends StatelessWidget {
  final SocialRelationType relationType;
  final VoidCallback onAddFriend;
  final VoidCallback? onAcceptRequest;
  final VoidCallback? onCancelRequest;
  final VoidCallback? onMessageFriend;

  const FriendRequestButton({
    super.key,
    required this.relationType,
    required this.onAddFriend,
    this.onAcceptRequest,
    this.onCancelRequest,
    this.onMessageFriend,
  });

  @override
  Widget build(BuildContext context) {
    switch (relationType) {
      case SocialRelationType.friends:
        return OutlinedButton.icon(
          onPressed: onMessageFriend,
          icon: const Icon(Icons.forum_outlined, size: 15),
          label: const Text(
            'Friends',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: AppTheme.secondarySoft,
            foregroundColor: const Color(0xFF0F766E),
            side: BorderSide(color: AppTheme.secondary.withValues(alpha: 0.4)),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      case SocialRelationType.requested:
        return OutlinedButton.icon(
          onPressed: onCancelRequest,
          icon: const Icon(Icons.schedule_rounded, size: 15),
          label: const Text(
            'Requested',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.textMuted,
            side: const BorderSide(color: AppTheme.divider),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      case SocialRelationType.receivedRequest:
        return ElevatedButton.icon(
          onPressed: onAcceptRequest,
          icon: const Icon(Icons.check_circle_outline_rounded, size: 15),
          label: const Text(
            'Accept Friend',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.secondary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      default:
        return OutlinedButton.icon(
          onPressed: onAddFriend,
          icon: const Icon(Icons.handshake_outlined, size: 15),
          label: const Text(
            'Add Friend',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.deepIndigo,
            side: const BorderSide(color: AppTheme.divider),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
    }
  }
}
