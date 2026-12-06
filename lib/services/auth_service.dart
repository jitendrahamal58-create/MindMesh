import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:material_ui/material_ui.dart';
import '../core/constants/app_constants.dart';
import '../models/user_model.dart';

class AuthService with ChangeNotifier {
  fb.FirebaseAuth get _auth => fb.FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  bool _isInitializing = true;
  bool get isInitializing => _isInitializing;

  String? _lastError;
  String? get lastError => _lastError;

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  String _languageCode = 'en';
  String get languageCode => _languageCode;

  StreamSubscription<fb.User?>? _authSub;
  StreamSubscription<DocumentSnapshot>? _userDocSub;
  String? _subscribedUid;

  bool get isAuthenticated {
    try {
      return _auth.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  fb.User? get firebaseUser {
    try {
      return _auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  AuthService() {
    _initAuth();
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  void setLanguageCode(String code) {
    if (_languageCode == code) return;
    _languageCode = code;
    notifyListeners();
  }

  Future<void> _initAuth() async {
    try {
      _authSub = _auth.authStateChanges().listen(
        (user) async {
          _isInitializing = false;
          if (user != null) {
            await _subscribeToUserProfile(user.uid);
          } else {
            await _cancelUserDocSub();
            _currentUser = null;
            notifyListeners();
          }
        },
        onError: (e) {
          _isInitializing = false;
          _lastError = e.toString();
          debugPrint('AuthService authStateChanges error: $e');
          notifyListeners();
        },
      );
    } catch (e) {
      _isInitializing = false;
      _lastError = e.toString();
      debugPrint('AuthService _initAuth error: $e');
      notifyListeners();
    }
  }

  Future<void> _cancelUserDocSub() async {
    await _userDocSub?.cancel();
    _userDocSub = null;
    _subscribedUid = null;
  }

  Future<void> _subscribeToUserProfile(String uid) async {
    if (_subscribedUid == uid && _userDocSub != null) return;
    await _cancelUserDocSub();
    _subscribedUid = uid;

    Map<String, dynamic>? privateData;
    try {
      final privSnap = await _firestore
          .collection(AppConstants.usersPrivateCollection)
          .doc(uid)
          .get();
      if (privSnap.exists) {
        privateData = privSnap.data();
      }
    } catch (e) {
      debugPrint('AuthService private doc read notice: $e');
    }

    _userDocSub = _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .snapshots()
        .listen(
      (doc) async {
        if (doc.exists) {
          _currentUser = UserModel.fromFirestore(doc, privateData: privateData);
          _lastError = null;
          notifyListeners();
        } else {
          await _ensureUserDocumentExists(uid);
        }
      },
      onError: (e) {
        _lastError = e.toString();
        debugPrint('AuthService user profile stream error: $e');
        notifyListeners();
      },
    );
  }

  Future<void> _ensureUserDocumentExists(
    String uid, {
    String? name,
    String? email,
    String? customAlias,
    bool isAnonymous = false,
  }) async {
    final fbUser = _auth.currentUser;
    final alias = (customAlias != null && customAlias.trim().isNotEmpty)
        ? customAlias.trim()
        : generateAnonymousAlias();

    final newUser = UserModel(
      uid: uid,
      name: name ?? fbUser?.displayName ?? (isAnonymous ? 'Anonymous Guest' : 'MindMesh Member'),
      email: email ?? fbUser?.email ?? '',
      anonymousAlias: alias,
      avatarSeed: alias,
      isAnonymousAccount: isAnonymous || (fbUser?.isAnonymous ?? false),
      bookmarkedIdeaIds: [],
      createdAt: DateTime.now(),
    );

    final batch = _firestore.batch();
    batch.set(
      _firestore.collection(AppConstants.usersCollection).doc(uid),
      newUser.toPublicJson(),
      SetOptions(merge: true),
    );
    batch.set(
      _firestore.collection(AppConstants.usersPrivateCollection).doc(uid),
      newUser.toPrivateJson(),
      SetOptions(merge: true),
    );
    await batch.commit();
    _currentUser = newUser;
    notifyListeners();
  }

  static String generateAnonymousAlias() {
    const adjectives = [
      'Curious',
      'Silent',
      'Lucid',
      'Cosmic',
      'Swift',
      'Nova',
      'Zenith',
      'Bright',
      'Quantum',
      'Prism',
    ];
    const nouns = [
      'Thinker',
      'Innovator',
      'Architect',
      'Pioneer',
      'Spark',
      'Voyager',
      'Creator',
      'Solver',
      'Scholar',
      'Mind',
    ];
    final random = Random();
    return '${adjectives[random.nextInt(adjectives.length)]} '
        '${nouns[random.nextInt(nouns.length)]} #${random.nextInt(900) + 100}';
  }

  Future<void> signIn(String email, String password) async {
    _lastError = null;
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (credential.user != null) {
      await _subscribeToUserProfile(credential.user!.uid);
    }
  }

  /// Real Firebase Anonymous Authentication so anonymous guests have a valid UID
  /// and full Firestore security rule authorization.
  Future<void> signInAnonymously({String? customAlias}) async {
    _lastError = null;
    final credential = await _auth.signInAnonymously();
    final user = credential.user;
    if (user != null) {
      final docSnap = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .get();
      if (!docSnap.exists) {
        await _ensureUserDocumentExists(
          user.uid,
          customAlias: customAlias,
          isAnonymous: true,
        );
      }
      await _subscribeToUserProfile(user.uid);
    }
  }

  Future<void> register(
    String name,
    String email,
    String password, {
    String? customAlias,
  }) async {
    _lastError = null;
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user != null) {
      await user.updateDisplayName(name.trim()).catchError((_) {});
      await _ensureUserDocumentExists(
        user.uid,
        name: name.trim(),
        email: email.trim(),
        customAlias: customAlias,
        isAnonymous: false,
      );
      await _subscribeToUserProfile(user.uid);
    }
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> updateProfileInfo({
    required String bio,
    required List<String> interests,
    String? alias,
    String? avatarSeed,
    String? profileTheme,
  }) async {
    final user = _currentUser;
    if (user == null) {
      throw StateError('You must be signed in to update your profile.');
    }
    final updatedAlias =
        (alias != null && alias.trim().isNotEmpty) ? alias.trim() : user.anonymousAlias;
    final updatedSeed =
        (avatarSeed != null && avatarSeed.trim().isNotEmpty) ? avatarSeed.trim() : user.avatarSeed;
    final updatedTheme = profileTheme ?? user.profileTheme;

    await _firestore.collection(AppConstants.usersCollection).doc(user.uid).update({
      'bio': bio.trim(),
      'interests': interests,
      'anonymousAlias': updatedAlias,
      'avatarSeed': updatedSeed,
      'profileTheme': updatedTheme,
    });

    _currentUser = user.copyWith(
      bio: bio.trim(),
      interests: interests,
      anonymousAlias: updatedAlias,
      avatarSeed: updatedSeed,
      profileTheme: updatedTheme,
    );
    notifyListeners();
  }

  Future<void> updatePrivacySettings({
    required bool isDiscoveryVisible,
    required bool allowFriendRequests,
  }) async {
    final user = _currentUser;
    if (user == null) return;

    await _firestore.collection(AppConstants.usersCollection).doc(user.uid).update({
      'isDiscoveryVisible': isDiscoveryVisible,
      'allowFriendRequests': allowFriendRequests,
    });

    _currentUser = user.copyWith(
      isDiscoveryVisible: isDiscoveryVisible,
      allowFriendRequests: allowFriendRequests,
    );
    notifyListeners();
  }

  Future<void> updateNotificationPreferences({
    required bool pushNotificationsEnabled,
    required bool emailDigestEnabled,
  }) async {
    final user = _currentUser;
    if (user == null) return;

    await _firestore.collection(AppConstants.usersCollection).doc(user.uid).update({
      'pushNotificationsEnabled': pushNotificationsEnabled,
      'emailDigestEnabled': emailDigestEnabled,
    });

    _currentUser = user.copyWith(
      pushNotificationsEnabled: pushNotificationsEnabled,
      emailDigestEnabled: emailDigestEnabled,
    );
    notifyListeners();
  }

  Future<void> awardAchievement(String achievementId, int xpReward) async {
    final user = _currentUser;
    if (user == null || user.achievements.contains(achievementId)) return;
    try {
      await _firestore.collection(AppConstants.usersCollection).doc(user.uid).update({
        'achievements': FieldValue.arrayUnion([achievementId]),
        'xp': FieldValue.increment(xpReward),
      });
    } catch (e) {
      debugPrint('AuthService awardAchievement notice: $e');
    }
  }

  String exportUserDataJson() {
    final user = _currentUser;
    if (user == null) return '{}';
    final map = {
      'exportedAt': DateTime.now().toIso8601String(),
      'anonymousAlias': user.anonymousAlias,
      'bio': user.bio,
      'interests': user.interests,
      'profileTheme': user.profileTheme,
      'xp': user.xp,
      'achievements': user.achievements,
      'bookmarkedIdeaIds': user.bookmarkedIdeaIds,
      'isDiscoveryVisible': user.isDiscoveryVisible,
      'allowFriendRequests': user.allowFriendRequests,
      'createdAt': user.createdAt.toIso8601String(),
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  Future<void> deleteAccount() async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) throw StateError('No active session.');
    final uid = fbUser.uid;

    final batch = _firestore.batch();
    batch.delete(_firestore.collection(AppConstants.usersPrivateCollection).doc(uid));
    batch.update(_firestore.collection(AppConstants.usersCollection).doc(uid), {
      'anonymousAlias': 'Deleted Thinker',
      'bio': '',
      'interests': [],
      'isDiscoveryVisible': false,
      'allowFriendRequests': false,
      'bookmarkedIdeaIds': [],
    });
    await batch.commit();
    await fbUser.delete();
    await _cancelUserDocSub();
    _currentUser = null;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _cancelUserDocSub();
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('AuthService signOut error: $e');
    }
    _currentUser = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _userDocSub?.cancel();
    super.dispose();
  }
}
