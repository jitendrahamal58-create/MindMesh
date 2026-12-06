import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/collaboration_model.dart';
import '../../services/auth_service.dart';
import '../../services/collaboration_service.dart';
import '../../widgets/design_system/empty_state.dart';

class BrainstormRoomScreen extends StatefulWidget {
  final String roomId;
  const BrainstormRoomScreen({super.key, required this.roomId});

  @override
  State<BrainstormRoomScreen> createState() => _BrainstormRoomScreenState();
}

class _BrainstormRoomScreenState extends State<BrainstormRoomScreen> {
  final _noteController = TextEditingController();
  bool _canvasMode = false;

  static const List<int> _noteColors = [
    0xFFFEF3C7, // Soft Amber
    0xFFECEAFF, // Soft Indigo
    0xFFE6F8F5, // Soft Mint
    0xFFFFE4E6, // Soft Rose
  ];
  int _selectedColor = 0xFFFEF3C7;

  Future<void> _addStickyNote() async {
    final text = _noteController.text.trim();
    if (text.isEmpty) return;

    final auth = Provider.of<AuthService>(context, listen: false);
    final collab = Provider.of<CollaborationService>(context, listen: false);
    final user = auth.currentUser;
    if (user == null) return;

    final rand = Random();
    await collab.addStickyNote(
      roomId: widget.roomId,
      authorId: user.uid,
      authorAlias: user.anonymousAlias,
      text: text,
      colorHex: _selectedColor,
      posX: 40 + rand.nextDouble() * 480,
      posY: 40 + rand.nextDouble() * 320,
    );
    _noteController.clear();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final collab = Provider.of<CollaborationService>(context, listen: false);
    final user = auth.currentUser;

    return StreamBuilder<BrainstormRoomModel?>(
      stream: collab.getRoomStream(widget.roomId),
      builder: (context, roomSnap) {
        final room = roomSnap.data;
        final isMember =
            user != null && (room?.memberIds.contains(user.uid) ?? false);

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(room?.title ?? 'Brainstorming Whiteboard'),
                if (room != null)
                  Text(
                    '${room.activeMemberCount} participants · ${room.category}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: _canvasMode
                    ? 'Switch to Grid Board'
                    : 'Switch to Drag-and-Drop Canvas',
                icon: Icon(
                  _canvasMode
                      ? Icons.grid_view_rounded
                      : Icons.open_with_rounded,
                ),
                onPressed: () => setState(() => _canvasMode = !_canvasMode),
              ),
              if (user != null && room != null)
                TextButton(
                  onPressed: () async {
                    if (isMember) {
                      await collab.leaveRoom(widget.roomId, user.uid);
                    } else {
                      await collab.joinRoom(widget.roomId, user.uid);
                    }
                  },
                  child: Text(isMember ? 'Leave' : 'Join'),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: StreamBuilder<List<StickyNoteModel>>(
                  stream: collab.getStickyNotesStream(widget.roomId),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                            color: AppTheme.primary),
                      );
                    }
                    final notes = snap.data ?? [];
                    if (notes.isEmpty) {
                      return const MindMeshEmptyState(
                        icon: Icons.sticky_note_2_outlined,
                        title: 'Whiteboard is ready for ideas',
                        subtitle:
                            'Add a digital sticky note below. Every note syncs live in Firestore and supports drag-and-drop canvas placement and voting.',
                      );
                    }

                    if (_canvasMode) {
                      return InteractiveViewer(
                        boundaryMargin: const EdgeInsets.all(200),
                        minScale: 0.6,
                        maxScale: 2.0,
                        child: Container(
                          width: 1100,
                          height: 760,
                          color: AppTheme.background,
                          child: Stack(
                            children: notes.map((note) {
                              return Positioned(
                                left: note.posX.clamp(12, 860),
                                top: note.posY.clamp(12, 560),
                                child: GestureDetector(
                                  onPanEnd: (_) {},
                                  onPanUpdate: (details) {
                                    collab.updateStickyPosition(
                                      roomId: widget.roomId,
                                      noteId: note.id,
                                      posX: (note.posX + details.delta.dx)
                                          .clamp(12, 860),
                                      posY: (note.posY + details.delta.dy)
                                          .clamp(12, 560),
                                    );
                                  },
                                  child: SizedBox(
                                    width: 220,
                                    height: 170,
                                    child: _StickyCard(
                                      note: note,
                                      currentUserId: user?.uid,
                                      onVote: user == null
                                          ? null
                                          : () => collab.toggleStickyVote(
                                                roomId: widget.roomId,
                                                noteId: note.id,
                                                userId: user.uid,
                                              ),
                                      onDelete: (user != null &&
                                              (user.uid == note.authorId ||
                                                  user.uid == room?.ownerId))
                                          ? () => collab.deleteStickyNote(
                                                roomId: widget.roomId,
                                                noteId: note.id,
                                              )
                                          : null,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final cols = constraints.maxWidth >= 900
                            ? 4
                            : (constraints.maxWidth >= 600 ? 3 : 2);
                        return GridView.builder(
                          padding: const EdgeInsets.all(20),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 1.05,
                          ),
                          itemCount: notes.length,
                          itemBuilder: (context, i) {
                            final note = notes[i];
                            return _StickyCard(
                              note: note,
                              currentUserId: user?.uid,
                              onVote: user == null
                                  ? null
                                  : () => collab.toggleStickyVote(
                                        roomId: widget.roomId,
                                        noteId: note.id,
                                        userId: user.uid,
                                      ),
                              onDelete: (user != null &&
                                      (user.uid == note.authorId ||
                                          user.uid == room?.ownerId))
                                  ? () => collab.deleteStickyNote(
                                        roomId: widget.roomId,
                                        noteId: note.id,
                                      )
                                  : null,
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),

              // Note Composer Bar
              Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  color: AppTheme.surface,
                  border: Border(top: BorderSide(color: AppTheme.divider)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Note Color:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(width: 10),
                        ..._noteColors.map((hex) {
                          final sel = _selectedColor == hex;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedColor = hex),
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: Color(hex),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: sel
                                        ? AppTheme.primary
                                        : AppTheme.divider,
                                    width: sel ? 2.5 : 1,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _noteController,
                            decoration: const InputDecoration(
                              hintText: 'Add a sticky note to the live board...',
                            ),
                            onSubmitted: (_) => _addStickyNote(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: _addStickyNote,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Pin Note'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StickyCard extends StatelessWidget {
  final StickyNoteModel note;
  final String? currentUserId;
  final VoidCallback? onVote;
  final VoidCallback? onDelete;

  const _StickyCard({
    required this.note,
    required this.currentUserId,
    this.onVote,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final voted =
        currentUserId != null && note.upvotedUserIds.contains(currentUserId);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color(note.colorHex),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.deepIndigo.withValues(alpha: 0.1)),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  note.authorAlias,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                    color: AppTheme.deepIndigo,
                  ),
                ),
              ),
              if (onDelete != null)
                InkWell(
                  onTap: onDelete,
                  child: const Icon(Icons.close_rounded,
                      size: 16, color: AppTheme.textMuted),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Text(
              note.text,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: AppTheme.textMain,
              ),
            ),
          ),
          Row(
            children: [
              InkWell(
                onTap: onVote,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: voted
                        ? AppTheme.primary
                        : Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        voted
                            ? Icons.thumb_up_rounded
                            : Icons.thumb_up_outlined,
                        size: 13,
                        color: voted ? Colors.white : AppTheme.deepIndigo,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${note.upvotes}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: voted ? Colors.white : AppTheme.deepIndigo,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              const Icon(Icons.push_pin_outlined,
                  size: 14, color: AppTheme.textMuted),
            ],
          ),
        ],
      ),
    );
  }
}
