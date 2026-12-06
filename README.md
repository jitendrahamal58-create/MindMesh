# MindMesh — Anonymous AI-Powered Idea Universe

**Live Web App:** https://mindmesh-c2421.web.app  
**University Capstone Project:** Tongmyong University, Busan, South Korea

MindMesh is a cross-platform Flutter & Firebase application where students and creators share ideas anonymously, connect concepts visually in an interactive **Idea Universe**, collaborate in live sticky-note brainstorming rooms, and refine ideas with an AI Co-Pilot.

---

## Key Features

- **100% Anonymous Identity:** Every user receives a customizable anonymous alias (e.g., `Quantum Mind #701`) while real credentials are isolated in an owner-only `/users_private` Firestore collection.
- **Idea Publishing & Remixing:** Create, preview, save drafts, edit, delete, remix, upvote, react, comment, and reply to ideas across 10 discovery categories.
- **Explore & Anonymous Community:** Full keyword/tag search, real member discovery (zero fake seed accounts), topic groups, duplicate-safe community polls, separate Follow vs. Mutual Friendship flows, and friends-only 1-to-1 private messaging.
- **Idea Universe:** Interactive constellation graph linking published ideas via metadata-validated category, tag, and remix relationships.
- **MindMesh AI Studio:** 7 AI brainstorming modes (*General Chat, Generate Ideas, Improve Idea, Project Plan, Challenge Thinking, Idea Co-Pilot, Project Builder*) backed by a rate-limited Firebase Cloud Function proxy (`functions/index.js`) with Secret Manager (`GEMINI_API_KEY`).
- **Daily MindSpark & Brainstorming Rooms:** Daily/weekly/monthly creative challenges plus live collaborative sticky-note whiteboards.
- **Saved Collections, Privacy & Safety:** Custom bookmark folders, Light/Dark themes, discovery/friend-request toggles, account blocking, JSON data export, account deletion, and protected moderation tools.

---

## Tech Stack

- **Frontend:** Flutter 3.50+ / Dart 3.14 (`material_ui`, `provider`, `go_router`) — Web & Android
- **Backend & Security:** Firebase Authentication (Email/Password + Anonymous), Cloud Firestore (hardened `firestore.rules` + composite `firestore.indexes.json`), Firebase Storage (`storage.rules`), Firebase Hosting
- **AI Backend:** Firebase Cloud Functions (`functions/index.js`) → Gemini 2.5 Flash via Secret Manager

---

## Quick Start

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

To enable live Gemini AI responses locally or in production, deploy the Cloud Function with your Secret Manager key and pass `--dart-define=GEMINI_PROXY_URL=...`. See [docs/MINDMESH_ARCHITECTURE_AND_READINESS.md](docs/MINDMESH_ARCHITECTURE_AND_READINESS.md) for the complete architecture, Firestore schema, and deployment guide.

---

## Team Members

| Name | Student ID |
| :--- | :--- |
| Hamal Jitendra | `23120146` |
| ThokarTamang Kama | `24930075` |
| Gautam Shivani | `2493002` |
