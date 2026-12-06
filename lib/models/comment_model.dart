import 'package:cloud_firestore/cloud_firestore.dart';

class CommentModel {
  final String id;
  final String ideaId;
  final String authorId;
  final String anonymousAlias;
  final String content;
  final String? parentCommentId;
  final DateTime createdAt;

  CommentModel({
    required this.id,
    required this.ideaId,
    required this.authorId,
    required this.anonymousAlias,
    required this.content,
    this.parentCommentId,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ideaId': ideaId,
      'authorId': authorId,
      'anonymousAlias': anonymousAlias,
      'content': content,
      'parentCommentId': parentCommentId,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory CommentModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return CommentModel(
      id: doc.id,
      ideaId: data['ideaId'] ?? '',
      authorId: data['authorId'] ?? '',
      anonymousAlias: data['anonymousAlias'] ?? 'Anonymous Contributor',
      content: data['content'] ?? '',
      parentCommentId: data['parentCommentId'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
