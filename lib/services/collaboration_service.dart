import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/collaboration_model.dart';

class CollaborationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<BrainstormRoomModel>> getRoomsStream({String? category}) {
    Query<Map<String, dynamic>> query =
        _firestore.collection(AppConstants.roomsCollection).limit(40);
    if (category != null && category != 'All') {
      query = query.where('category', isEqualTo: category);
    }
    return query.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => BrainstormRoomModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<BrainstormRoomModel?> getRoomStream(String roomId) {
    return _firestore
        .collection(AppConstants.roomsCollection)
        .doc(roomId)
        .snapshots()
        .map((doc) => doc.exists ? BrainstormRoomModel.fromFirestore(doc) : null);
  }

  Future<String> createRoom({
    required String title,
    required String topic,
    required String category,
    required String ownerId,
    required String ownerAlias,
    bool isPublic = true,
  }) async {
    if (title.trim().length < 3) {
      throw ArgumentError('Room title must be at least 3 characters.');
    }
    final docRef = _firestore.collection(AppConstants.roomsCollection).doc();
    final room = BrainstormRoomModel(
      id: docRef.id,
      title: title.trim(),
      topic: topic.trim(),
      category: category,
      ownerId: ownerId,
      ownerAlias: ownerAlias,
      memberIds: [ownerId],
      moderatorIds: [ownerId],
      activeMemberCount: 1,
      isPublic: isPublic,
      createdAt: DateTime.now(),
    );
    await docRef.set({
      ...room.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  Future<void> joinRoom(String roomId, String userId) async {
    final ref = _firestore.collection(AppConstants.roomsCollection).doc(roomId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final members = List<String>.from(snap.data()?['memberIds'] ?? []);
      if (!members.contains(userId)) {
        members.add(userId);
        tx.update(ref, {
          'memberIds': members,
          'activeMemberCount': members.length,
        });
      }
    });
  }

  Future<void> leaveRoom(String roomId, String userId) async {
    final ref = _firestore.collection(AppConstants.roomsCollection).doc(roomId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final members = List<String>.from(snap.data()?['memberIds'] ?? []);
      if (members.remove(userId)) {
        tx.update(ref, {
          'memberIds': members,
          'activeMemberCount': members.length,
        });
      }
    });
  }

  Stream<List<StickyNoteModel>> getStickyNotesStream(String roomId) {
    return _firestore
        .collection(AppConstants.roomsCollection)
        .doc(roomId)
        .collection('sticky_notes')
        .limit(80)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => StickyNoteModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> addStickyNote({
    required String roomId,
    required String authorId,
    required String authorAlias,
    required String text,
    int colorHex = 0xFFFEF3C7,
    double posX = 40,
    double posY = 40,
  }) async {
    if (text.trim().isEmpty) return;
    final docRef = _firestore
        .collection(AppConstants.roomsCollection)
        .doc(roomId)
        .collection('sticky_notes')
        .doc();

    final note = StickyNoteModel(
      id: docRef.id,
      roomId: roomId,
      authorId: authorId,
      authorAlias: authorAlias,
      text: text.trim(),
      colorHex: colorHex,
      posX: posX,
      posY: posY,
      upvotes: 0,
      upvotedUserIds: const [],
      createdAt: DateTime.now(),
    );

    await docRef.set({
      ...note.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateStickyPosition({
    required String roomId,
    required String noteId,
    required double posX,
    required double posY,
  }) async {
    await _firestore
        .collection(AppConstants.roomsCollection)
        .doc(roomId)
        .collection('sticky_notes')
        .doc(noteId)
        .update({'posX': posX, 'posY': posY});
  }

  Future<void> toggleStickyVote({
    required String roomId,
    required String noteId,
    required String userId,
  }) async {
    final ref = _firestore
        .collection(AppConstants.roomsCollection)
        .doc(roomId)
        .collection('sticky_notes')
        .doc(noteId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final voters = List<String>.from(snap.data()?['upvotedUserIds'] ?? []);
      if (voters.contains(userId)) {
        voters.remove(userId);
      } else {
        voters.add(userId);
      }
      tx.update(ref, {
        'upvotedUserIds': voters,
        'upvotes': voters.length,
      });
    });
  }

  Future<void> deleteStickyNote({
    required String roomId,
    required String noteId,
  }) async {
    await _firestore
        .collection(AppConstants.roomsCollection)
        .doc(roomId)
        .collection('sticky_notes')
        .doc(noteId)
        .delete();
  }
}
