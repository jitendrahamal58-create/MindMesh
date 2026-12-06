import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/messaging_model.dart';

class MessagingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static String getConversationId(String userA, String userB) {
    return userA.compareTo(userB) < 0 ? '${userA}_$userB' : '${userB}_$userA';
  }

  Stream<List<DirectMessageModel>> getMessagesStream(String currentUserId, String targetUserId) {
    final chatId = getConversationId(currentUserId, targetUserId);
    return _firestore
        .collection('direct_chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => DirectMessageModel.fromFirestore(doc)).toList());
  }

  Future<void> sendMessage({
    required String senderId,
    required String senderAlias,
    required String receiverId,
    required String text,
  }) async {
    try {
      final chatId = getConversationId(senderId, receiverId);
      final msgRef = _firestore
          .collection('direct_chats')
          .doc(chatId)
          .collection('messages')
          .doc();

      final message = DirectMessageModel(
        id: msgRef.id,
        senderId: senderId,
        senderAlias: senderAlias,
        receiverId: receiverId,
        text: text,
        isRead: false,
        timestamp: DateTime.now(),
      );

      await msgRef.set(message.toJson());

      // Update parent chat metadata
      await _firestore.collection('direct_chats').doc(chatId).set({
        'lastMessage': text,
        'updatedAt': FieldValue.serverTimestamp(),
        'participants': [senderId, receiverId],
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('MessagingService Error sending message: $e');
      rethrow;
    }
  }
}
