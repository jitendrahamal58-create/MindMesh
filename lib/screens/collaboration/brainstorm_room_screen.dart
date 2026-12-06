import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/collaboration_service.dart';
import '../../models/collaboration_model.dart';
import '../../core/theme/app_theme.dart';

class BrainstormRoomScreen extends StatefulWidget {
  final String roomId;
  const BrainstormRoomScreen({super.key, required this.roomId});

  @override
  State<BrainstormRoomScreen> createState() => _BrainstormRoomScreenState();
}

class _BrainstormRoomScreenState extends State<BrainstormRoomScreen> {
  final _noteController = TextEditingController();

  static const List<int> _noteColors = [
    0xFFFEF3C7, // Warm Amber/Yellow
    0xFFE0E7FF, // Soft Indigo
    0xFFD1FAE5, // Mint Green
    0xFFFCE7F3, // Soft Pink
  ];

  int _selectedColor = 0xFFFEF3C7;

  void _addStickyNote(BuildContext context) async {
    if (_noteController.text.trim().isEmpty) return;

    final authService = Provider.of<AuthService>(context, listen: false);
    final collabService = Provider.of<CollaborationService>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    final user = authService.currentUser;

    await collabService.addStickyNote(
      roomId: widget.roomId,
      authorAlias: user?.anonymousAlias ?? 'Cosmic Thinker #408',
      text: _noteController.text.trim(),
      colorHex: _selectedColor,
    );

    _noteController.clear();
    messenger.showSnackBar(
      const SnackBar(content: Text('Sticky note added to live whiteboard! 📌')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final collabService = Provider.of<CollaborationService>(context, listen: false);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text('📌 ', style: TextStyle(fontSize: 20)),
            Text('Collaborative Whiteboard'),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Live Sticky Notes Grid
            Expanded(
              child: StreamBuilder<List<StickyNoteModel>>(
                stream: collabService.getStickyNotesStream(widget.roomId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
                  }

                  final notes = snapshot.data ?? [];

                  if (notes.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Text('📌', style: TextStyle(fontSize: 48)),
                          SizedBox(height: 12),
                          Text('No sticky notes on this whiteboard yet.', style: TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.bold)),
                          SizedBox(height: 6),
                          Text('Type a thought below to post the first digital sticky note!', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                        ],
                      ),
                    );
                  }

                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.1,
                    ),
                    itemCount: notes.length,
                    itemBuilder: (context, index) {
                      final note = notes[index];
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Color(note.colorHex),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              note.authorAlias,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.textMain),
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: Text(
                                note.text,
                                style: const TextStyle(fontSize: 13, height: 1.3, color: AppTheme.textMain),
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: const [
                                Icon(Icons.push_pin_rounded, size: 14, color: AppTheme.textMuted),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // Input Bar for Posting Notes
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: _noteColors.map((c) {
                      final isSelected = _selectedColor == c;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedColor = c),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: Color(c),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? AppTheme.primary : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _noteController,
                          decoration: const InputDecoration(
                            hintText: 'Post a digital sticky note to room...',
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          onSubmitted: (_) => _addStickyNote(context),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () => _addStickyNote(context),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(50, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Icon(Icons.send_rounded, size: 20),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
