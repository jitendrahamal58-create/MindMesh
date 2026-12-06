import 'package:cloud_firestore/cloud_firestore.dart';

class DirectMessageModel {
  final String id;
  final String senderId;
  final String senderAlias;
  final String receiverId;
  final String text;
  final bool isRead;
  final DateTime timestamp;

  DirectMessageModel({
    required this.id,
    required this.senderId,
    required this.senderAlias,
    required this.receiverId,
    required this.text,
    required this.isRead,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'senderId': senderId,
      'senderAlias': senderAlias,
      'receiverId': receiverId,
      'text': text,
      'isRead': isRead,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory DirectMessageModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return DirectMessageModel(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      senderAlias: data['senderAlias'] ?? 'Anonymous Thinker',
      receiverId: data['receiverId'] ?? '',
      text: data['text'] ?? '',
      isRead: data['isRead'] ?? false,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
