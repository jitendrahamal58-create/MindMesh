import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../core/constants/app_constants.dart';
import 'dart:math';

class AuthService with ChangeNotifier {
  fb.FirebaseAuth get _auth => fb.FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  bool get isAuthenticated {
    try {
      return _auth.currentUser != null;
    } catch (e) {
      debugPrint('AuthService isAuthenticated check warning: $e');
      return false;
    }
  }

  AuthService() {
    _initAuth();
  }

  Future<void> _initAuth() async {
    try {
      _auth.authStateChanges().listen((user) async {
        if (user != null) {
          debugPrint('AuthService: User authenticated with UID: ${user.uid}');
          await fetchUserData(user.uid);
        } else {
          debugPrint('AuthService: User signed out.');
          _currentUser = null;
          notifyListeners();
        }
      }, onError: (e) {
        debugPrint('AuthService authStateChanges error: $e');
      });
    } catch (e) {
      debugPrint('AuthService _initAuth error: $e');
    }
  }

  Future<void> fetchUserData(String uid) async {
    try {
      debugPrint('AuthService: Subscribing to user data for UID: $uid');
      _firestore.collection(AppConstants.usersCollection).doc(uid).snapshots().listen((doc) async {
        if (doc.exists) {
          _currentUser = UserModel.fromFirestore(doc);
          debugPrint('AuthService: User profile updated from Firestore. Alias: ${_currentUser?.anonymousAlias}');
          notifyListeners();
        } else {
          debugPrint('AuthService: User profile doc not found. Creating new profile for UID: $uid');
          final fbUser = _auth.currentUser;
          final newUser = UserModel(
            uid: uid,
            name: fbUser?.displayName ?? 'MindMesh User',
            email: fbUser?.email ?? '',
            anonymousAlias: _generateAnonymousAlias(),
            bookmarkedIdeaIds: [],
            createdAt: DateTime.now(),
          );
          await _firestore.collection(AppConstants.usersCollection).doc(uid).set(newUser.toJson()).catchError((e) {
            debugPrint('Error setting new user doc: $e');
          });
          _currentUser = newUser;
          notifyListeners();
        }
      }, onError: (e) {
        debugPrint('AuthService Firestore snapshots error (using local model fallback): $e');
        if (_currentUser == null) {
          final fbUser = _auth.currentUser;
          _currentUser = UserModel(
            uid: uid,
            name: fbUser?.displayName ?? 'MindMesh User',
            email: fbUser?.email ?? '',
            anonymousAlias: _generateAnonymousAlias(),
            bookmarkedIdeaIds: [],
            createdAt: DateTime.now(),
          );
          notifyListeners();
        }
      });
    } catch (e) {
      debugPrint('AuthService Error setting up fetchUserData: $e');
    }
  }

  String _generateAnonymousAlias() {
    const adjectives = ['Curious', 'Creative', 'Silent', 'Bold', 'Cosmic', 'Swift', 'Wise', 'Nova', 'Zenith', 'Bright'];
    const nouns = ['Thinker', 'Innovator', 'Dreamer', 'Pioneer', 'Spark', 'Mind', 'Voyager', 'Creator', 'Solver', 'Scholar'];
    final random = Random();
    return '${adjectives[random.nextInt(adjectives.length)]} ${nouns[random.nextInt(nouns.length)]} #${random.nextInt(900) + 100}';
  }

  Future<void> signIn(String email, String password) async {
    try {
      debugPrint('AuthService: Signing in email: $email');
      final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
      if (credential.user != null) {
        await fetchUserData(credential.user!.uid);
      }
    } catch (e) {
      debugPrint('AuthService Sign-in Error: $e');
      rethrow;
    }
  }

  Future<void> register(String name, String email, String password) async {
    try {
      debugPrint('AuthService: Registering email: $email');
      final credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      if (credential.user != null) {
        final uid = credential.user!.uid;
        final newUser = UserModel(
          uid: uid,
          name: name,
          email: email,
          anonymousAlias: _generateAnonymousAlias(),
          bookmarkedIdeaIds: [],
          createdAt: DateTime.now(),
        );
        await _firestore.collection(AppConstants.usersCollection).doc(uid).set(newUser.toJson());
        _currentUser = newUser;
        notifyListeners();
        debugPrint('AuthService: Registration and profile creation successful.');
      }
    } catch (e) {
      debugPrint('AuthService Registration Error: $e');
      rethrow;
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateProfileInfo({
    required String bio,
    required List<String> interests,
    String? alias,
  }) async {
    if (_currentUser == null) return;
    try {
      final updatedAlias = alias?.isNotEmpty == true ? alias! : _currentUser!.anonymousAlias;
      await _firestore.collection(AppConstants.usersCollection).doc(_currentUser!.uid).update({
        'bio': bio,
        'interests': interests,
        'anonymousAlias': updatedAlias,
      });

      _currentUser = _currentUser!.copyWith(
        bio: bio,
        interests: interests,
        anonymousAlias: updatedAlias,
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating profile info: $e');
      rethrow;
    }
  }

  Future<void> updatePrivacySettings({
    required bool isDiscoveryVisible,
    required bool allowFriendRequests,
  }) async {
    if (_currentUser == null) return;
    try {
      await _firestore.collection(AppConstants.usersCollection).doc(_currentUser!.uid).update({
        'isDiscoveryVisible': isDiscoveryVisible,
        'allowFriendRequests': allowFriendRequests,
      });

      _currentUser = _currentUser!.copyWith(
        isDiscoveryVisible: isDiscoveryVisible,
        allowFriendRequests: allowFriendRequests,
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating privacy settings: $e');
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('AuthService signOut error: $e');
    }
    _currentUser = null;
    notifyListeners();
  }
}
