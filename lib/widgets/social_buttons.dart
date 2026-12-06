import 'package:material_ui/material_ui.dart';
import '../models/social_relationship_model.dart';
import '../core/theme/app_theme.dart';

class FollowButton extends StatelessWidget {
  final bool isFollowing;
  final bool isLoading;
  final VoidCallback onPressed;
  final bool isCompact;

  const FollowButton({
    super.key,
    required this.isFollowing,
    this.isLoading = false,
    required this.onPressed,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SizedBox(
        width: isCompact ? 80 : 110,
        height: isCompact ? 32 : 40,
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: isFollowing ? AppTheme.primary : Colors.white,
            ),
          ),
        ),
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isFollowing ? Colors.white : AppTheme.primary,
          foregroundColor: isFollowing ? AppTheme.primary : Colors.white,
          elevation: isFollowing ? 0 : 2,
          minimumSize: Size(isCompact ? 84 : 120, isCompact ? 34 : 42),
          padding: EdgeInsets.symmetric(horizontal: isCompact ? 12 : 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isFollowing
                ? const BorderSide(color: AppTheme.primary, width: 1.5)
                : BorderSide.none,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isFollowing ? Icons.check_rounded : Icons.person_add_rounded,
              size: isCompact ? 14 : 16,
            ),
            const SizedBox(width: 6),
            Text(
              isFollowing ? 'Following' : 'Follow',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: isCompact ? 12 : 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FriendRequestButton extends StatelessWidget {
  final SocialRelationType relationType;
  final bool isLoading;
  final VoidCallback onAddFriend;
  final VoidCallback onAcceptRequest;

  const FriendRequestButton({
    super.key,
    required this.relationType,
    this.isLoading = false,
    required this.onAddFriend,
    required this.onAcceptRequest,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const SizedBox(
        width: 100,
        height: 38,
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primary),
          ),
        ),
      );
    }

    switch (relationType) {
      case SocialRelationType.friends:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.success.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.success.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.people_rounded, size: 16, color: AppTheme.success),
              SizedBox(width: 6),
              Text('Friends', style: TextStyle(color: AppTheme.success, fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
        );

      case SocialRelationType.requested:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.secondary.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.hourglass_top_rounded, size: 16, color: AppTheme.secondary),
              SizedBox(width: 6),
              Text('Request Sent', style: TextStyle(color: AppTheme.secondary, fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
        );

      case SocialRelationType.receivedRequest:
        return ElevatedButton(
          onPressed: onAcceptRequest,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.secondary,
            foregroundColor: Colors.white,
            minimumSize: const Size(100, 38),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.check_circle_rounded, size: 16),
              SizedBox(width: 6),
              Text('Accept Request', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
        );

      case SocialRelationType.none:
      case SocialRelationType.following:
        return OutlinedButton(
          onPressed: onAddFriend,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primary,
            side: const BorderSide(color: AppTheme.primary, width: 1.5),
            minimumSize: const Size(100, 38),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.person_add_alt_1_rounded, size: 16),
              SizedBox(width: 6),
              Text('Add Friend', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
        );
    }
  }
}
