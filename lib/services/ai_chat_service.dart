import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';

class AiConversationSummary {
  final String id;
  final String title;
  final String mode;
  final String lastMessage;
  final DateTime updatedAt;

  AiConversationSummary({
    required this.id,
    required this.title,
    required this.mode,
    required this.lastMessage,
    required this.updatedAt,
  });

  factory AiConversationSummary.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return AiConversationSummary(
      id: doc.id,
      title: data['title'] ?? 'Brainstorm Session',
      mode: data['mode'] ?? 'general',
      lastMessage: data['lastMessage'] ?? '',
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class AiChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> createConversation(
    String userId,
    String title, {
    String mode = 'general',
  }) async {
    final docRef = _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.aiConversationsSubcollection)
        .doc();
    await docRef.set({
      'conversationId': docRef.id,
      'title': title.trim(),
      'mode': mode,
      'lastMessage': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  Stream<List<AiConversationSummary>> getConversationsStream(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.aiConversationsSubcollection)
        .limit(40)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => AiConversationSummary.fromFirestore(d))
          .toList();
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    });
  }

  Future<void> saveMessage(
    String userId,
    String conversationId,
    String role,
    String text, {
    String? titleIfFirst,
  }) async {
    try {
      final convRef = _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .collection(AppConstants.aiConversationsSubcollection)
          .doc(conversationId);
      final msgRef = convRef.collection('messages').doc();

      final batch = _firestore.batch();
      batch.set(msgRef, {
        'messageId': msgRef.id,
        'role': role,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
      });
      batch.set(
        convRef,
        {
          'updatedAt': FieldValue.serverTimestamp(),
          'lastMessage': text.length > 140 ? '${text.substring(0, 140)}...' : text,
          if (titleIfFirst != null && titleIfFirst.trim().isNotEmpty)
            'title': titleIfFirst.trim().length > 48
                ? '${titleIfFirst.trim().substring(0, 48)}...'
                : titleIfFirst.trim(),
        },
        SetOptions(merge: true),
      );
      await batch.commit();
    } catch (e) {
      debugPrint('AiChatService saveMessage error: $e');
    }
  }

  Stream<List<Map<String, String>>> getMessagesStream(
    String userId,
    String conversationId,
  ) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.aiConversationsSubcollection)
        .doc(conversationId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'role': data['role']?.toString() ?? 'user',
          'text': data['text']?.toString() ?? '',
        };
      }).toList();
    });
  }

  Future<void> deleteConversation(String userId, String conversationId) async {
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.aiConversationsSubcollection)
        .doc(conversationId)
        .delete();
  }
}
