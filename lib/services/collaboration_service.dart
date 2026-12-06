import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/collaboration_model.dart';

class CollaborationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static final List<BrainstormRoomModel> _defaultRooms = [
    BrainstormRoomModel(
      id: 'room_ai_lab',
      title: 'AI & Generative Agents Lab',
      topic: 'Exploring local LLM orchestration and autonomous AppFunctions on Android/Flutter.',
      category: 'Technology',
      ownerId: 'owner_1',
      ownerAlias: 'Cosmic Pioneer #802',
      activeMemberCount: 12,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    BrainstormRoomModel(
      id: 'room_startup_hub',
      title: 'Zero-Capital Startup Ideation',
      topic: 'Brainstorming lean B2B SaaS concepts for micro-entrepreneurs.',
      category: 'Business',
      ownerId: 'owner_2',
      ownerAlias: 'Silent Creator #419',
      activeMemberCount: 8,
      createdAt: DateTime.now().subtract(const Duration(hours: 5)),
    ),
  ];

  Stream<List<BrainstormRoomModel>> getRoomsStream() async* {
    yield _defaultRooms;

    try {
      await for (var snapshot in _firestore.collection('collaboration_rooms').snapshots()) {
        final rooms = snapshot.docs.map((doc) => BrainstormRoomModel.fromFirestore(doc)).toList();
        final Map<String, BrainstormRoomModel> merged = {};
        for (var r in _defaultRooms) {
          merged[r.id] = r;
        }
        for (var r in rooms) {
          merged[r.id] = r;
        }
        yield merged.values.toList();
      }
    } catch (e) {
      debugPrint('CollaborationService Error streaming rooms: $e');
      yield _defaultRooms;
    }
  }

  Stream<List<StickyNoteModel>> getStickyNotesStream(String roomId) {
    return _firestore
        .collection('collaboration_rooms')
        .doc(roomId)
        .collection('sticky_notes')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => StickyNoteModel.fromFirestore(doc)).toList());
  }

  Future<void> addStickyNote({
    required String roomId,
    required String authorAlias,
    required String text,
    int colorHex = 0xFFFEF3C7,
  }) async {
    try {
      final docRef = _firestore
          .collection('collaboration_rooms')
          .doc(roomId)
          .collection('sticky_notes')
          .doc();

      final note = StickyNoteModel(
        id: docRef.id,
        roomId: roomId,
        authorAlias: authorAlias,
        text: text,
        colorHex: colorHex,
        upvotes: 0,
        createdAt: DateTime.now(),
      );

      await docRef.set(note.toJson());
    } catch (e) {
      debugPrint('Error adding sticky note: $e');
      rethrow;
    }
  }

  Future<void> createRoom({
    required String title,
    required String topic,
    required String category,
    required String ownerId,
    required String ownerAlias,
  }) async {
    try {
      final docRef = _firestore.collection('collaboration_rooms').doc();
      final room = BrainstormRoomModel(
        id: docRef.id,
        title: title,
        topic: topic,
        category: category,
        ownerId: ownerId,
        ownerAlias: ownerAlias,
        activeMemberCount: 1,
        createdAt: DateTime.now(),
      );

      await docRef.set(room.toJson());
    } catch (e) {
      debugPrint('Error creating room: $e');
      rethrow;
    }
  }
}
