import 'package:material_ui/material_ui.dart';

class AppConstants {
  static const String appName = 'MindMesh';
  static const String appTagline = 'Every idea deserves a place to grow.';
  static const String appHeroHeadline = 'Your ideas deserve a universe.';
  static const String appHeroSubtitle =
      'Discover ideas, connect with thinkers, and turn imagination into something real.';

  static const List<String> categories = [
    'Technology',
    'Artificial Intelligence',
    'Design',
    'Business',
    'Education',
    'Science',
    'Environment',
    'Lifestyle',
    'Innovation',
    'Research',
  ];

  // Kept for backward compatibility with existing tests/utilities; UI uses categoryIconData
  static const Map<String, String> categoryIcons = {
    'Technology': 'Tech',
    'Artificial Intelligence': 'AI',
    'Design': 'Design',
    'Business': 'Business',
    'Education': 'Edu',
    'Science': 'Science',
    'Environment': 'Eco',
    'Lifestyle': 'Life',
    'Innovation': 'Spark',
    'Research': 'Research',
  };

  static IconData iconForCategory(String category) {
    switch (category) {
      case 'Technology':
        return Icons.memory_rounded;
      case 'Artificial Intelligence':
        return Icons.auto_awesome_rounded;
      case 'Design':
        return Icons.palette_outlined;
      case 'Business':
        return Icons.trending_up_rounded;
      case 'Education':
        return Icons.school_outlined;
      case 'Science':
        return Icons.science_outlined;
      case 'Environment':
        return Icons.eco_outlined;
      case 'Lifestyle':
        return Icons.spa_outlined;
      case 'Innovation':
        return Icons.lightbulb_outline_rounded;
      case 'Research':
        return Icons.biotech_outlined;
      default:
        return Icons.hub_outlined;
    }
  }

  static Color colorForCategory(String category) {
    switch (category) {
      case 'Technology':
        return const Color(0xFF6558F5);
      case 'Artificial Intelligence':
        return const Color(0xFF7C3AED);
      case 'Design':
        return const Color(0xFFEC4899);
      case 'Business':
        return const Color(0xFF0EA5E9);
      case 'Education':
        return const Color(0xFFF59E0B);
      case 'Science':
        return const Color(0xFF06B6D4);
      case 'Environment':
        return const Color(0xFF10B981);
      case 'Lifestyle':
        return const Color(0xFFF97316);
      case 'Innovation':
        return const Color(0xFF22B8A7);
      case 'Research':
        return const Color(0xFF3B82F6);
      default:
        return const Color(0xFF6558F5);
    }
  }

  // Firestore Collections & Subcollections
  static const String usersCollection = 'users';
  static const String usersPrivateCollection = 'users_private';
  static const String ideasCollection = 'ideas';
  static const String commentsCollection = 'comments';
  static const String notificationsCollection = 'notifications';
  static const String bookmarksCollection = 'bookmarks';
  static const String savedCollectionsSubcollection = 'saved_collections';
  static const String followersSubcollection = 'followers';
  static const String followingSubcollection = 'following';
  static const String friendsSubcollection = 'friends';
  static const String friendRequestsSubcollection = 'friendRequests';
  static const String blocksCollection = 'blocks';
  static const String reportsCollection = 'reports';
  static const String communitiesCollection = 'communities';
  static const String pollsCollection = 'polls';
  static const String roomsCollection = 'collaboration_rooms';
  static const String mindsparksCollection = 'mindsparks';
  static const String directChatsCollection = 'direct_chats';
  static const String adminLogsCollection = 'admin_logs';
  static const String aiConversationsSubcollection = 'ai_conversations';
}
