import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

class AiChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Create a new conversation session
  Future<String> createConversation(String userId, String title) async {
    try {
      final docRef = _firestore.collection('users').doc(userId).collection('ai_conversations').doc();
      await docRef.set({
        'conversationId': docRef.id,
        'title': title,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return docRef.id;
    } catch (e) {
      debugPrint('Error creating AI conversation: $e');
      return const Uuid().v4();
    }
  }

  // Save message to Firestore
  Future<void> saveMessage(String userId, String conversationId, String role, String text) async {
    try {
      final msgRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('ai_conversations')
          .doc(conversationId)
          .collection('messages')
          .doc();

      await msgRef.set({
        'messageId': msgRef.id,
        'role': role,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Update conversation updatedAt
      await _firestore.collection('users').doc(userId).collection('ai_conversations').doc(conversationId).update({
        'updatedAt': FieldValue.serverTimestamp(),
        'lastMessage': text,
      });
    } catch (e) {
      debugPrint('Error saving AI message: $e');
    }
  }

  // Stream messages for a conversation
  Stream<List<Map<String, String>>> getMessagesStream(String userId, String conversationId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('ai_conversations')
        .doc(conversationId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'role': data['role']?.toString() ?? 'user',
          'text': data['text']?.toString() ?? '',
        };
      }).toList();
    });
  }
}
