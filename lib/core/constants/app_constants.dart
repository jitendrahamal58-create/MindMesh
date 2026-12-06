class AppConstants {
  static const String appName = 'MindMesh';
  static const String appTagline = 'Anonymous Brainstorming & Collaborative Ideas';

  static const List<String> categories = [
    'Technology',
    'Design',
    'Education',
    'Business',
    'Lifestyle',
    'Environment',
    'Science',
    'Innovation',
  ];

  static const Map<String, String> categoryIcons = {
    'Technology': '💻',
    'Design': '🎨',
    'Education': '📚',
    'Business': '💼',
    'Lifestyle': '☕',
    'Environment': '🌱',
    'Science': '🔬',
    'Innovation': '💡',
  };

  // Firestore Collections & Subcollections
  static const String usersCollection = 'users';
  static const String ideasCollection = 'ideas';
  static const String commentsCollection = 'comments';
  static const String notificationsCollection = 'notifications';
  static const String bookmarksCollection = 'bookmarks';
  static const String followersSubcollection = 'followers';
  static const String followingSubcollection = 'following';
  static const String friendsSubcollection = 'friends';
  static const String friendRequestsSubcollection = 'friendRequests';
  static const String blocksCollection = 'blocks';
  static const String reportsCollection = 'reports';
}
