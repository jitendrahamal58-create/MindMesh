import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/idea_model.dart';
import '../../services/auth_service.dart';
import '../../services/idea_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/mindmesh_avatar.dart';

class CreateIdeaScreen extends StatefulWidget {
  final IdeaModel? editingIdea;
  final IdeaModel? remixParent;

  const CreateIdeaScreen({
    super.key,
    this.editingIdea,
    this.remixParent,
  });

  @override
  State<CreateIdeaScreen> createState() => _CreateIdeaScreenState();
}

class _CreateIdeaScreenState extends State<CreateIdeaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagsController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _remixSummaryController = TextEditingController();

  String _selectedCategory = AppConstants.categories.first;
  bool _isSubmitting = false;
  String? _publishError;

  static const _draftTitleKey = 'idea_draft_title_v3';
  static const _draftDescKey = 'idea_draft_desc_v3';
  static const _draftTagsKey = 'idea_draft_tags_v3';
  static const _draftImgKey = 'idea_draft_img_v3';

  bool get _isEditMode => widget.editingIdea != null;
  bool get _isRemixMode => widget.remixParent != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      final idea = widget.editingIdea!;
      _titleController.text = idea.title;
      _descriptionController.text = idea.description;
      _tagsController.text = idea.tags.join(', ');
      _imageUrlController.text = idea.imageUrl ?? '';
      _selectedCategory = AppConstants.categories.contains(idea.category)
          ? idea.category
          : AppConstants.categories.first;
    } else if (_isRemixMode) {
      final parent = widget.remixParent!;
      _titleController.text = '${parent.title} (Remix)';
      _descriptionController.text = parent.description;
      _tagsController.text = parent.tags.join(', ');
      _selectedCategory = AppConstants.categories.contains(parent.category)
          ? parent.category
          : AppConstants.categories.first;
    } else {
      _loadDraft();
    }
  }

  Future<void> _loadDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final t = prefs.getString(_draftTitleKey) ?? '';
      final d = prefs.getString(_draftDescKey) ?? '';
      final g = prefs.getString(_draftTagsKey) ?? '';
      final img = prefs.getString(_draftImgKey) ?? '';
      if ((t.isNotEmpty || d.isNotEmpty) && mounted) {
        setState(() {
          _titleController.text = t;
          _descriptionController.text = d;
          _tagsController.text = g;
          _imageUrlController.text = img;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_draftTitleKey, _titleController.text);
    await prefs.setString(_draftDescKey, _descriptionController.text);
    await prefs.setString(_draftTagsKey, _tagsController.text);
    await prefs.setString(_draftImgKey, _imageUrlController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Draft saved locally.')),
    );
  }

  Future<void> _clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_draftTitleKey);
    await prefs.remove(_draftDescKey);
    await prefs.remove(_draftTagsKey);
    await prefs.remove(_draftImgKey);
  }

  List<String> _parsedTags() {
    return _tagsController.text
        .split(',')
        .map((t) => t.trim().replaceAll('#', ''))
        .where((t) => t.isNotEmpty)
        .toSet()
        .take(8)
        .toList();
  }

  void _showPreview() {
    if (!_formKey.currentState!.validate()) return;
    final auth = Provider.of<AuthService>(context, listen: false);
    final alias = auth.currentUser?.anonymousAlias ?? 'Anonymous Thinker';
    final tags = _parsedTags();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Preview Before Publishing',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 12),
            PremiumGlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      MindMeshAvatar(seed: alias, radius: 15),
                      const SizedBox(width: 8),
                      Text(alias,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Text(
                        _selectedCategory,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: AppConstants.colorForCategory(_selectedCategory),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _titleController.text.trim(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.deepIndigo,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _descriptionController.text.trim(),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textMuted,
                      height: 1.5,
                    ),
                  ),
                  if (tags.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      children: tags
                          .map((t) => Chip(
                                label: Text('#$t',
                                    style: const TextStyle(
                                        fontSize: 11, color: AppTheme.primary)),
                              ))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _submitIdea();
                    },
                    child: Text(_isEditMode ? 'Save Changes' : 'Publish to MindMesh'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitIdea() async {
    if (_isSubmitting) return; // Duplicate-submit guard
    if (!_formKey.currentState!.validate()) return;

    final authService = Provider.of<AuthService>(context, listen: false);
    final ideaService = Provider.of<IdeaService>(context, listen: false);
    final fbUser = fb.FirebaseAuth.instance.currentUser;
    final profile = authService.currentUser;

    if (fbUser == null) {
      setState(() {
        _publishError =
            'You must be signed in with Firebase Authentication to publish an idea.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _publishError = null;
    });

    try {
      final tags = _parsedTags();
      final imageUrl = _imageUrlController.text.trim().isEmpty
          ? null
          : _imageUrlController.text.trim();

      if (_isEditMode) {
        await ideaService.updateIdea(
          ideaId: widget.editingIdea!.id,
          currentUserId: fbUser.uid,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          category: _selectedCategory,
          tags: tags,
          imageUrl: imageUrl,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Idea updated in Firestore.'),
            backgroundColor: AppTheme.success,
          ),
        );
        context.pop(true);
        return;
      }

      final newIdea = IdeaModel(
        id: const Uuid().v4(),
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory,
        authorId: fbUser.uid,
        anonymousAlias: profile?.anonymousAlias ?? AuthService.generateAnonymousAlias(),
        tags: tags,
        upvotes: 0,
        upvotedUserIds: const [],
        commentCount: 0,
        imageUrl: imageUrl,
        parentIdeaId: widget.remixParent?.id,
        parentIdeaTitle: widget.remixParent?.title,
        parentAuthorAlias: widget.remixParent?.anonymousAlias,
        remixSummary: _isRemixMode ? _remixSummaryController.text.trim() : null,
        isRemix: _isRemixMode,
        createdAt: DateTime.now(),
      );

      await ideaService.createIdea(newIdea);
      await _clearDraft();
      await authService.awardAchievement(
        _isRemixMode ? 'idea_innovator' : 'first_idea',
        _isRemixMode ? 120 : 50,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isRemixMode
              ? 'Remix published to Firestore!'
              : 'Idea published to Firestore!'),
          backgroundColor: AppTheme.success,
        ),
      );
      context.pop(newIdea);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _publishError = 'Firestore write failed: $e';
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _tagsController.dispose();
    _imageUrlController.dispose();
    _remixSummaryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final alias = auth.currentUser?.anonymousAlias ?? 'Loading anonymous alias...';

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(
          _isEditMode
              ? 'Edit Idea'
              : (_isRemixMode ? 'Remix Idea' : 'Share an Idea'),
        ),
        actions: [
          if (!_isEditMode && !_isRemixMode)
            TextButton.icon(
              onPressed: _saveDraft,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Save Draft'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_isRemixMode) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.secondarySoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.secondary.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.alt_route_rounded,
                                color: AppTheme.secondary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Remixing "${widget.remixParent!.title}" by ${widget.remixParent!.anonymousAlias}. Attribution will be linked automatically.',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF0F766E),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Anonymous identity confirmation bar
                    PremiumGlassCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          MindMeshAvatar(seed: alias, radius: 18),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Publishing Anonymously As',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSubtle,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  alias,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.verified_user_outlined,
                            color: AppTheme.secondary,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (_publishError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.errorSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.error.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: AppTheme.error),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _publishError!,
                                style: const TextStyle(
                                  color: AppTheme.error,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    PremiumGlassCard(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _titleController,
                            maxLength: 120,
                            decoration: const InputDecoration(
                              labelText: 'Idea Title',
                              hintText:
                                  'e.g., Peer-verified campus study room matching network',
                              prefixIcon: Icon(Icons.title_rounded,
                                  color: AppTheme.primary),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().length < 3) {
                                return 'Enter a clear title (at least 3 characters).';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedCategory,
                            decoration: const InputDecoration(
                              labelText: 'Category',
                              prefixIcon: Icon(Icons.category_outlined,
                                  color: AppTheme.primary),
                            ),
                            items: AppConstants.categories.map((cat) {
                              return DropdownMenuItem(
                                value: cat,
                                child: Row(
                                  children: [
                                    Icon(
                                      AppConstants.iconForCategory(cat),
                                      size: 16,
                                      color: AppConstants.colorForCategory(cat),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(cat),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _selectedCategory = v);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _descriptionController,
                            maxLines: 6,
                            maxLength: 2000,
                            decoration: const InputDecoration(
                              labelText: 'Description',
                              hintText:
                                  'Explain the problem, how your idea works, and who benefits...',
                              alignLabelWithHint: true,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().length < 10) {
                                return 'Please describe your idea in at least 10 characters.';
                              }
                              return null;
                            },
                          ),
                          if (_isRemixMode) ...[
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _remixSummaryController,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'What did you improve in this remix?',
                                hintText:
                                    'Summarize what makes this branch new or stronger...',
                                prefixIcon: Icon(Icons.alt_route_rounded,
                                    color: AppTheme.secondary),
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _tagsController,
                            decoration: const InputDecoration(
                              labelText: 'Tags (comma separated)',
                              hintText: 'ai, sustainability, campus, mobile',
                              prefixIcon:
                                  Icon(Icons.tag_rounded, color: AppTheme.primary),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _imageUrlController,
                            decoration: const InputDecoration(
                              labelText: 'Cover Image URL (optional)',
                              hintText: 'https://...',
                              prefixIcon: Icon(Icons.image_outlined,
                                  color: AppTheme.primary),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return null;
                              final uri = Uri.tryParse(v.trim());
                              if (uri == null ||
                                  !(uri.isScheme('http') || uri.isScheme('https'))) {
                                return 'Enter a valid http(s) image URL or leave blank.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _isSubmitting ? null : _showPreview,
                                  icon: const Icon(Icons.visibility_outlined,
                                      size: 18),
                                  label: const Text('Preview'),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                flex: 2,
                                child: ElevatedButton.icon(
                                  onPressed: _isSubmitting ? null : _submitIdea,
                                  icon: _isSubmitting
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.publish_rounded,
                                          size: 18),
                                  label: Text(
                                    _isEditMode
                                        ? 'Save Changes'
                                        : (_isRemixMode
                                            ? 'Publish Remix'
                                            : 'Publish Idea'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
