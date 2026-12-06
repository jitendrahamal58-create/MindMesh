# MindMesh — Full-Stack Audit, Architecture, Schema, Security & Production Readiness Report

**Project Location:** `C:\Users\JITENDRA\AndroidStudioProjects\mindmesh`  
**Framework:** Flutter 3.50.1 / Dart 3.14.0 (`material_ui`, `go_router`, `provider`, Firebase Web & Android)  
**Firebase Project:** `mindmesh-c2421`  
**Core Brand Identity:** `#F7F7FC` Lavender Pearl · `#6558F5` Electric Indigo · `#29215E` Deep Purple · `#22B8A7` Teal Mint  

---

## 1. Complete Project Audit (Baseline vs. Upgraded)

| Category | Original Baseline Issues Found | Resolution Implemented |
| :--- | :--- | :--- |
| **Navigation & Router** | `lib/app.dart` recreated `GoRouter` on every `AuthService.notifyListeners()` rebuild, resetting routes to Splash. | Memoized `GoRouter` inside stateful `MindMeshApp`; added `/rooms`, `/messages`, error route, and edit/remix extras. |
| **Authentication & Anonymity** | `AuthService.fetchUserData` leaked duplicate Firestore listeners; "Continue as Anonymous Guest" bypassed Firebase Auth; private `email` & `name` stored in public `/users/{uid}`. | Fixed subscription lifecycle & `dispose()`; implemented real `FirebaseAuth.signInAnonymously()`; split private credentials into owner-only `/users_private/{uid}` while `/users/{uid}` stores only public anonymous fields. |
| **Idea Publishing & Feeds** | `IdeaService.createIdea` silently caught Firestore errors and showed fake success; merged hardcoded `_defaultSeedIdeas` into feeds; non-transactional upvotes; no Edit/Delete/Remix/Replies. | Removed all fake seed ideas from production feeds; real Firestore writes surface errors honestly; added transactional `toggleUpvote`, `updateIdea`, `deleteIdea`, `remixIdea`, threaded replies, keyword search, and Saved Collections. |
| **Social Network** | `SocialService` injected fake `_defaultSeedCreators` (`seed_creator_1..4`); cross-user updates failed silently under rules; Follow & Friend overlapped. | Removed fake seed creators; separated independent Follow and Mutual Friendship flows (Send, Accept, Decline, Cancel Outgoing, Remove, Block, Report). |
| **AI Studio (Gemini)** | `GeminiService.apiKey` was always `null` and returned static canned replies; no backend proxy or error/retry flow. | Added Firebase Cloud Function proxy (`functions/index.js`) with Firebase ID token verification, Secret Manager (`GEMINI_API_KEY`), rate limiting, 7 modes (5 core + AI Idea Co-Pilot + Project Builder), session history sidebar, copy/regenerate, and honest error/retry UI. |
| **UI & Design System** | Leftover amber `MINDMESH BUILD VERIFICATION` banner on Home; emojis across headers; desktop sidebar existed only on Home; 54 `flutter analyze` warnings. | Created unified Design System (`AppTheme` light/dark, vector `MindMeshLogo`, responsive `MindMeshShell` across all screens, animated constellation hero, `MindMeshIdeaCard`, `MindMeshEmptyState`). **0 `flutter analyze` issues.** |
| **Security Rules** | `ideas` had `allow update: if isAuthenticated()` (anyone could overwrite any idea); `blocks` unrestricted; `reports` unreadable by admins; missing rules for rooms/chats/communities/polls/storage. | Hardened `firestore.rules` (strict ownership, field-level engagement update allowlists, friend-only `direct_chats`, owner-only `/users_private`, admin-claim moderation) + added `storage.rules` (5MB image MIME limits). |

---

## 2. Documented Application Architecture

```
Flutter Web / Android Client (Provider + GoRouter + MindMeshShell)
 ├── AuthService           -> Firebase Auth (Email/Pass + Anonymous) + /users & /users_private
 ├── IdeaService           -> /ideas, /comments, /users/{uid}/saved_collections, Firebase Storage
 ├── SocialService         -> /users/{uid}/{followers,following,friends,friendRequests}, /notifications, /blocks, /reports
 ├── CommunityService      -> /communities, /polls (transactional duplicate-safe voting)
 ├── MindSparkService      -> /mindsparks/{id}/submissions (daily/weekly/monthly + voting)
 ├── CollaborationService  -> /collaboration_rooms/{id}/sticky_notes (real-time drag-and-drop whiteboard)
 ├── MessagingService      -> /direct_chats/{chatId}/messages (friend-verified 1-to-1 chat)
 └── GeminiService + AiChatService -> Cloud Function HTTPS Proxy (mindmeshAi) -> Gemini 2.5 Flash
```

---

## 3. Cloud Firestore Data Schema

- `/users/{uid}` *(Public Anonymous Profile)*: `uid`, `anonymousAlias`, `bio`, `interests[]`, `avatarSeed`, `profileTheme`, `followerCount`, `followingCount`, `friendsCount`, `xp`, `streakDays`, `achievements[]`, `isDiscoveryVisible`, `allowFriendRequests`, `pushNotificationsEnabled`, `emailDigestEnabled`, `isAdmin`, `isSuspended`, `isAnonymousAccount`, `bookmarkedIdeaIds[]`, `createdAt`.
  - Subcollections: `followers/{id}`, `following/{id}`, `friends/{id}`, `friendRequests/{id}`, `saved_collections/{id}`, `ai_conversations/{id}/messages/{id}`.
- `/users_private/{uid}` *(Strictly Owner-Only)*: `uid`, `name`, `email`, `updatedAt`.
- `/ideas/{ideaId}`: `id`, `title`, `description`, `category`, `authorId`, `anonymousAlias`, `tags[]`, `searchKeywords[]`, `upvotes`, `upvotedUserIds[]`, `commentCount`, `imageUrl`, `imageUrls[]`, `parentIdeaId`, `parentIdeaTitle`, `parentAuthorAlias`, `remixSummary`, `isRemix`, `remixCount`, `communityId`, `reactions{inspired,genius,creative}`, `createdAt`, `updatedAt`.
- `/comments/{commentId}`: `id`, `ideaId`, `authorId`, `anonymousAlias`, `content`, `parentCommentId`, `createdAt`.
- `/communities/{communityId}`: `id`, `name`, `description`, `category`, `ownerId`, `ownerAlias`, `memberIds[]`, `moderatorIds[]`, `memberCount`, `announcement`, `createdAt`.
- `/polls/{pollId}`: `id`, `question`, `category`, `authorId`, `anonymousAlias`, `allowMultiple`, `options[]`, `userVotes{uid: [optIds]}`, `expiresAt`, `createdAt`.
- `/mindsparks/{challengeId}` + `/submissions/{subId}`: `title`, `prompt`, `category`, `cadence`, `submissionCount`, `date`; submissions with `upvotes`, `upvotedUserIds[]`, `isFeatured`.
- `/collaboration_rooms/{roomId}` + `/sticky_notes/{noteId}`: `title`, `topic`, `category`, `ownerId`, `memberIds[]`, `moderatorIds[]`, `isPublic`; sticky notes with `authorId`, `authorAlias`, `text`, `colorHex`, `posX`, `posY`, `upvotes`, `upvotedUserIds[]`.
- `/direct_chats/{chatId}` + `/messages/{msgId}`: `participants[uidA, uidB]`, `participantAliases{}`, `lastMessage`, `updatedAt`; messages with `senderId`, `receiverId`, `text`, `isRead`, `timestamp`.
- `/notifications/{id}`, `/blocks/{blocker_blocked}`, `/reports/{id}`, `/admin_logs/{id}`.

---

## 4. Gemini AI Integration & Secure Deployment Instructions

### Installation & Local Execution
```bash
cd C:\Users\JITENDRA\AndroidStudioProjects\mindmesh
flutter pub get
flutter run -d chrome --dart-define=GEMINI_PROXY_URL=https://<region>-mindmesh-c2421.cloudfunctions.net/mindmeshAi
```

### Deploy Security Rules, Indexes & Cloud Function AI Proxy
```bash
# 1. Authenticate Firebase CLI
firebase login
firebase use mindmesh-c2421

# 2. Deploy hardened Firestore rules, indexes, and Storage rules
firebase deploy --only firestore:rules,firestore:indexes,storage

# 3. Store Gemini API key securely in Firebase Secret Manager (NEVER in Flutter code)
cd functions && npm install && cd ..
firebase functions:secrets:set GEMINI_API_KEY
firebase deploy --only functions

# 4. Build & Deploy Flutter Web to Firebase Hosting
flutter build web --release --dart-define=GEMINI_PROXY_URL=https://<region>-mindmesh-c2421.cloudfunctions.net/mindmeshAi
firebase deploy --only hosting
```

### Enable Anonymous Sign-In & Admin Claims
1. In **Firebase Console → Authentication → Sign-in method**, ensure both **Email/Password** and **Anonymous** providers are enabled.
2. To grant an administrator custom claim (`admin: true`), run a trusted Admin SDK script:
   `admin.auth().setCustomUserClaims(uid, { admin: true })` and set `isAdmin: true` on `/users/{uid}` via Firebase Console.

---

## 5. Honest Completed vs. Remaining / Environment-Dependent Items

### Completed & Verified Live / Local
- Full Flutter 3.50.1 / Dart 3.14.0 migration (**0 `flutter analyze` issues**).
- All 18+ screens redesigned with responsive `MindMeshShell` (Desktop sidebar, Tablet rail, Mobile bottom bar) and custom vector branding.
- Real Firebase Auth (Email/Password + Anonymous) + strict `/users_private` vs `/users` separation.
- Complete Idea Publishing, Edit, Delete, Remix, Transactional Upvotes, Reactions, Threaded Comments/Replies, Related Ideas, and Saved Collections.
- Real Creator Discovery (zero fake seeds), Separate Follow vs Mutual Friendship, Topic Communities, Polls, Daily/Weekly/Monthly MindSpark, Idea Universe (validated metadata edges), Live Drag-and-Drop Brainstorming Rooms, Friend-Verified Direct Messaging, Notifications, Settings/Export/Account Deletion, and Protected Admin Hub.
- Hardened `firestore.rules` and `firestore.indexes.json` **deployed live** to Firebase project `mindmesh-c2421`.
- Release Flutter Web build (`flutter build web --release`) **deployed live** to Firebase Hosting at **https://mindmesh-c2421.web.app**.
- Automated unit, widget & deterministic golden tests passing (**24 / 24 passed** via `flutter test`), with Cloud Functions dependencies installed (`functions/node_modules`) and `functions/index.js` syntax-verified.

### Remaining Manual Console / Billing-Dependent Steps
- **Firebase Storage:** Open `https://console.firebase.google.com/project/mindmesh-c2421/storage`, click **Get Started**, then run `firebase deploy --only storage`.
- **Gemini Cloud Function AI Proxy (`mindmeshAi`):** Ensure the Blaze pay-as-you-go plan is enabled on `mindmesh-c2421`, set your secret (`firebase functions:secrets:set GEMINI_API_KEY`), deploy (`firebase deploy --only functions`), and rebuild/redeploy hosting with `--dart-define=GEMINI_PROXY_URL=https://us-central1-mindmesh-c2421.cloudfunctions.net/mindmeshAi`.
- **Auth & App Check:** Confirm **Email/Password** and **Anonymous** providers are enabled under Firebase Console → Authentication → Sign-in method, and enable **Firebase App Check** (reCAPTCHA v3 / Play Integrity) before public launch.
