import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/messaging_model.dart';

class ConversationPreview {
  final String id;
  final List<String> participants;
  final Map<String, String> participantAliases;
  final String lastMessage;
  final String lastSenderId;
  final DateTime updatedAt;

  ConversationPreview({
    required this.id,
    required this.participants,
    required this.participantAliases,
    required this.lastMessage,
    required this.lastSenderId,
    required this.updatedAt,
  });

  factory ConversationPreview.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    final rawAliases = (data['participantAliases'] as Map?) ?? {};
    return ConversationPreview(
      id: doc.id,
      participants: List<String>.from(data['participants'] ?? []),
      participantAliases: rawAliases.map((k, v) => MapEntry(k.toString(), v.toString())),
      lastMessage: data['lastMessage'] ?? '',
      lastSenderId: data['lastSenderId'] ?? '',
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class MessagingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static String getConversationId(String userA, String userB) {
    return userA.compareTo(userB) < 0 ? '${userA}_$userB' : '${userB}_$userA';
  }

  /// Verify that both users are accepted friends before allowing direct chat.
  Future<bool> areFriends(String userA, String userB) async {
    final doc = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userA)
        .collection(AppConstants.friendsSubcollection)
        .doc(userB)
        .get();
    return doc.exists;
  }

  Stream<List<ConversationPreview>> getConversationsStream(String currentUserId) {
    return _firestore
        .collection(AppConstants.directChatsCollection)
        .where('participants', arrayContains: currentUserId)
        .limit(40)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => ConversationPreview.fromFirestore(d))
          .toList();
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    });
  }

  Stream<List<DirectMessageModel>> getMessagesStream(
    String currentUserId,
    String targetUserId,
  ) {
    final chatId = getConversationId(currentUserId, targetUserId);
    return _firestore
        .collection(AppConstants.directChatsCollection)
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .limit(100)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => DirectMessageModel.fromFirestore(doc))
            .toList());
  }

  Future<void> markConversationRead(
    String currentUserId,
    String targetUserId,
  ) async {
    final chatId = getConversationId(currentUserId, targetUserId);
    final unread = await _firestore
        .collection(AppConstants.directChatsCollection)
        .doc(chatId)
        .collection('messages')
        .where('receiverId', isEqualTo: currentUserId)
        .where('isRead', isEqualTo: false)
        .get();
    if (unread.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> sendMessage({
    required String senderId,
    required String senderAlias,
    required String receiverId,
    required String receiverAlias,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final chatId = getConversationId(senderId, receiverId);
    final chatRef =
        _firestore.collection(AppConstants.directChatsCollection).doc(chatId);
    final msgRef = chatRef.collection('messages').doc();

    final message = DirectMessageModel(
      id: msgRef.id,
      senderId: senderId,
      senderAlias: senderAlias,
      receiverId: receiverId,
      text: trimmed,
      isRead: false,
      timestamp: DateTime.now(),
    );

    final batch = _firestore.batch();
    batch.set(
      chatRef,
      {
        'participants': [senderId, receiverId],
        'participantAliases': {
          senderId: senderAlias,
          receiverId: receiverAlias,
        },
        'lastMessage': trimmed,
        'lastSenderId': senderId,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    batch.set(msgRef, {
      ...message.toJson(),
      'timestamp': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
}
