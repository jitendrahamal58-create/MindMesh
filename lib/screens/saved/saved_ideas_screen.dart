import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/idea_service.dart';
import '../../models/idea_model.dart';
import '../../core/theme/app_theme.dart';

class SavedIdeasScreen extends StatefulWidget {
  const SavedIdeasScreen({super.key});

  @override
  State<SavedIdeasScreen> createState() => _SavedIdeasScreenState();
}

class _SavedIdeasScreenState extends State<SavedIdeasScreen> {
  int _currentIndex = 3;

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final ideaService = Provider.of<IdeaService>(context, listen: false);
    final user = authService.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Saved Bookmarks'),
      ),
      body: SafeArea(
        child: user == null || user.bookmarkedIdeaIds.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(child: Text('🔖', style: TextStyle(fontSize: 40))),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'No saved ideas yet',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textMain),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Tap the bookmark icon on any idea card to save it here for quick inspiration.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.textMuted, fontSize: 14, height: 1.4),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () => context.go('/explore'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(180, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text('Explore Ideas'),
                      ),
                    ],
                  ),
                ),
              )
            : StreamBuilder<List<IdeaModel>>(
                stream: ideaService.getIdeasStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
                  }
                  final ideas = snapshot.data ?? [];
                  final savedIdeas = ideas.where((idea) => user.bookmarkedIdeaIds.contains(idea.id)).toList();

                  if (savedIdeas.isEmpty) {
                    return const Center(child: Text('No saved ideas found.', style: TextStyle(color: AppTheme.textMuted)));
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: savedIdeas.length,
                    itemBuilder: (context, index) {
                      final idea = savedIdeas[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.deepIndigo.withOpacity(0.06),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => context.push('/idea-detail', extra: idea),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primary.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(idea.category, style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 12)),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        icon: const Icon(Icons.bookmark_rounded, color: AppTheme.primary),
                                        onPressed: () => ideaService.toggleBookmark(user.uid, idea.id),
                                        tooltip: 'Remove Bookmark',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(idea.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textMain)),
                                  const SizedBox(height: 6),
                                  Text(idea.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.textMuted, fontSize: 14)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: AppTheme.primary,
        unselectedItemColor: AppTheme.textMuted,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          if (index == 0) context.go('/home');
          if (index == 1) context.go('/explore');
          if (index == 2) context.go('/community');
          if (index == 3) context.go('/saved');
          if (index == 4) context.go('/profile');
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.explore_rounded), label: 'Explore'),
          BottomNavigationBarItem(icon: Icon(Icons.people_alt_rounded), label: 'Community'),
          BottomNavigationBarItem(icon: Icon(Icons.bookmark_outline_rounded), label: 'Saved'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
