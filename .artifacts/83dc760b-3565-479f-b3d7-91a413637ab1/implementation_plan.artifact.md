# MindMesh Implementation Plan — Anonymous Brainstorming & Idea Collaboration App

Transforming the MindMesh Flutter project into a polished, secure, and fully functional Android application with Firebase backend integration, advanced UI/UX, anonymous collaboration, voting, bookmarking, search, notifications, and an AI Brainstorming Assistant powered by Google Gemini.

## User Review Required

> [!IMPORTANT]
> - **Firebase Configuration**: The app is designed to integrate with Firebase (Auth, Firestore, Storage, FCM). We will implement a robust service layer with clean error handling and fallback/demo states so the app runs smoothly even before Firebase project keys (`google-services.json`) are fully configured in the Android project.
> - **State Management**: Using `flutter_riverpod` or `provider` (we will use `provider` for clean, reliable state management and reactive streams).
> - **Navigation**: Using `go_router` for robust, deep-linkable routing.

## Open Questions

- None. Proceeding with a comprehensive, production-grade architecture.

## Proposed Changes

### Dependencies & Setup
#### [MODIFY] [pubspec.yaml](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/pubspec.yaml)
- Add dependencies: `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`, `firebase_messaging`, `provider`, `go_router`, `google_fonts`, `shared_preferences`, `uuid`, `intl`, `http`, `animations`, `shimmer`.

### Core Theme & Constants
#### [NEW] [app_theme.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/core/theme/app_theme.dart)
- Define modern color palette (Primary: `#6558F5`, Deep Indigo: `#29215E`, Secondary: `#22B8A7`, Background: `#F7F7FC`), Plus Jakarta Sans typography, card themes, and button styles.
#### [NEW] [app_constants.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/core/constants/app_constants.dart)
- Categories (Technology, Design, Education, Business, Lifestyle, Environment, Science, Innovation), Firestore collection names, app configuration constants.

### Models
#### [NEW] [idea_model.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/models/idea_model.dart)
- Idea data model with serialization, upvotes, bookmarks, tags, category, timestamp, and anonymous author ID mapping.
#### [NEW] [comment_model.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/models/comment_model.dart)
- Comment & reply data model with timestamp and anonymous author support.
#### [NEW] [user_model.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/models/user_model.dart)
- User profile model for private account management while preserving public anonymity.
#### [NEW] [notification_model.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/models/notification_model.dart)
- Notification model for interactive updates (comments, votes, community announcements).

### Services
#### [NEW] [auth_service.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/services/auth_service.dart)
- Firebase Auth integration (sign in, register, password reset, logout, session persistence).
#### [NEW] [idea_service.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/services/idea_service.dart)
- Firestore CRUD operations for ideas, comments, voting transactions, and bookmarking.
#### [NEW] [gemini_service.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/services/gemini_service.dart)
- Google Gemini API service for AI idea generation, improvement, problem analysis, and discussion prompts.
#### [NEW] [notification_service.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/services/notification_service.dart)
- Notification management and local/FCM handling.

### Navigation & App Root
#### [NEW] [app_router.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/navigation/app_router.dart)
- GoRouter navigation definitions for splash, onboarding, auth, home, explore, create, idea details, saved ideas, profile, AI assistant, and notifications.
#### [NEW] [app.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/app.dart)
- Root widget configuring MaterialApp.router, app theme, and providers.
#### [MODIFY] [main.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/main.dart)
- Initialize Flutter binding, Firebase (with safe fallback), and run app.

### Screens & UI Components
#### [NEW] [splash_screen.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/screens/splash/splash_screen.dart)
- Animated splash screen with logo and smooth transition.
#### [NEW] [onboarding_screen.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/screens/onboarding/onboarding_screen.dart)
- 3-step introductory carousel with smooth indicators and persistence.
#### [NEW] Auth Screens (`login_screen.dart`, `register_screen.dart`, `forgot_password_screen.dart`)
- Fully validated forms with Firebase Auth integration and error handling.
#### [NEW] [home_screen.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/screens/home/home_screen.dart)
- Hero section, category filter chips, search bar, and real-time idea feed with voting & bookmarking.
#### [NEW] [explore_screen.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/screens/explore/explore_screen.dart)
- Trending ideas, popular categories, recently published, and advanced filtering.
#### [NEW] [create_idea_screen.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/screens/create/create_idea_screen.dart)
- Idea title, description, category selector, tags input, validation, and publishing to Firestore.
#### [NEW] [idea_detail_screen.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/screens/idea/idea_detail_screen.dart)
- Full description, upvote/downvote action, bookmarking, real-time comments and replies, and share functionality.
#### [NEW] [saved_ideas_screen.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/screens/saved/saved_ideas_screen.dart)
- Bookmarked ideas list with empty state and quick navigation.
#### [NEW] [profile_screen.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/screens/profile/profile_screen.dart)
- User profile details, account settings, my ideas, saved ideas, privacy settings, and logout.
#### [NEW] [ai_brainstorm_screen.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/screens/ai_assistant/ai_brainstorm_screen.dart)
- AI chat interface powered by Gemini for brainstorming, idea expansion, and problem analysis.
#### [NEW] [notifications_screen.dart](file:///C:/Users/JITENDRA/AndroidStudioProjects/mindmesh/lib/screens/notifications/notifications_screen.dart)
- Notification center with read/unread statuses.

## Verification Plan

### Automated Tests
- Run `flutter analyze` to ensure zero compilation errors or linter warnings.
- Run `flutter test` for core widget and service tests.

### Manual Verification
- Launch app on Android emulator/device.
- Verify splash screen and onboarding flow.
- Test user registration, login, and password reset.
- Test browsing home feed, filtering by category, and searching ideas.
- Test creating a new idea and seeing it appear in the feed.
- Test voting, bookmarking, and commenting.
- Test AI Brainstorming Assistant.
- Test profile and logout.
