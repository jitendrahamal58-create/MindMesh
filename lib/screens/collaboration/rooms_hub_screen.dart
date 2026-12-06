import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/collaboration_model.dart';
import '../../services/auth_service.dart';
import '../../services/collaboration_service.dart';
import '../../widgets/design_system/empty_state.dart';
import '../../widgets/design_system/mindmesh_shell.dart';
import '../../widgets/glass_card.dart';

class RoomsHubScreen extends StatefulWidget {
  const RoomsHubScreen({super.key});

  @override
  State<RoomsHubScreen> createState() => _RoomsHubScreenState();
}

class _RoomsHubScreenState extends State<RoomsHubScreen> {
  String _selectedCategory = 'All';

  void _showCreateRoomModal(BuildContext context) {
    final titleCtrl = TextEditingController();
    final topicCtrl = TextEditingController();
    String category = AppConstants.categories.first;
    bool isPublic = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setMState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Create Collaborative Brainstorming Room',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Room Title',
                  hintText: 'e.g., Campus Sustainability Sprint',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: AppConstants.categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setMState(() => category = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: topicCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Brainstorming Topic / Goal',
                  alignLabelWithHint: true,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Public Room', style: TextStyle(fontSize: 13.5)),
                subtitle: const Text(
                  'Allow any signed-in anonymous creator to discover and join.',
                  style: TextStyle(fontSize: 12),
                ),
                value: isPublic,
                onChanged: (v) => setMState(() => isPublic = v),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () async {
                  final auth = Provider.of<AuthService>(context, listen: false);
                  final collab = Provider.of<CollaborationService>(context,
                      listen: false);
                  final u = auth.currentUser;
                  if (u == null || titleCtrl.text.trim().length < 3) return;
                  final roomId = await collab.createRoom(
                    title: titleCtrl.text.trim(),
                    topic: topicCtrl.text.trim(),
                    category: category,
                    ownerId: u.uid,
                    ownerAlias: u.anonymousAlias,
                    isPublic: isPublic,
                  );
                  await auth.awardAchievement('brainstorming_partner', 80);
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  if (!mounted) return;
                  this.context.push('/room/$roomId');
                },
                child: const Text('Launch Room & Open Whiteboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final collab = Provider.of<CollaborationService>(context, listen: false);
    final user = auth.currentUser;

    return MindMeshShell(
      activeRoute: '/rooms',
      pageTitle: 'Collaborative Brainstorming Rooms',
      appBarActions: [
        ElevatedButton.icon(
          onPressed: () => _showCreateRoomModal(context),
          icon: const Icon(Icons.add_rounded, size: 17),
          label: const Text('Create Room'),
        ),
        const SizedBox(width: 10),
      ],
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: ['All', ...AppConstants.categories].map((cat) {
                      final sel = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(cat),
                          selected: sel,
                          selectedColor: AppTheme.primary,
                          labelStyle: TextStyle(
                            color: sel ? Colors.white : AppTheme.textMain,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedCategory = cat),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: StreamBuilder<List<BrainstormRoomModel>>(
                    stream: collab.getRoomsStream(category: _selectedCategory),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.primary),
                        );
                      }
                      final rooms = snap.data ?? [];
                      if (rooms.isEmpty) {
                        return MindMeshEmptyState(
                          icon: Icons.dashboard_customize_outlined,
                          title: 'No Brainstorming Rooms Yet',
                          subtitle:
                              'Create a live whiteboard room where anonymous thinkers can post sticky notes, vote on ideas, and co-design solutions in real time.',
                          actionLabel: 'Create First Room',
                          onAction: () => _showCreateRoomModal(context),
                        );
                      }

                      return ListView.separated(
                        itemCount: rooms.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, i) {
                          final r = rooms[i];
                          final joined =
                              user != null && r.memberIds.contains(user.uid);
                          final col = AppConstants.colorForCategory(r.category);
                          return PremiumGlassCard(
                            onTap: () => context.push('/room/${r.id}'),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: col.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Icon(
                                    AppConstants.iconForCategory(r.category),
                                    color: col,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              r.title,
                                              style: const TextStyle(
                                                fontSize: 16.5,
                                                fontWeight: FontWeight.w800,
                                                color: AppTheme.deepIndigo,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: AppTheme.background,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                  color: AppTheme.divider),
                                            ),
                                            child: Text(
                                              r.isPublic ? 'Public' : 'Private',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.textMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        r.topic,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          color: AppTheme.textMuted,
                                          height: 1.4,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Text(
                                            'Host: ${r.ownerAlias} · ${r.activeMemberCount} members',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.textSubtle,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const Spacer(),
                                          ElevatedButton.icon(
                                            onPressed: () async {
                                              if (user != null && !joined) {
                                                await collab.joinRoom(
                                                    r.id, user.uid);
                                                await auth.awardAchievement(
                                                    'brainstorming_partner', 80);
                                              }
                                              if (!context.mounted) return;
                                              context.push('/room/${r.id}');
                                            },
                                            icon: const Icon(
                                                Icons.open_in_new_rounded,
                                                size: 16),
                                            label: Text(joined
                                                ? 'Enter Whiteboard'
                                                : 'Join Room'),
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
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
