import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../services/gemini_service.dart';
import '../../services/ai_chat_service.dart';
import '../../services/auth_service.dart';
import '../../core/theme/app_theme.dart';

class AiBrainstormScreen extends StatefulWidget {
  const AiBrainstormScreen({super.key});

  @override
  State<AiBrainstormScreen> createState() => _AiBrainstormScreenState();
}

class _AiBrainstormScreenState extends State<AiBrainstormScreen> {
  final _promptController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AiChatService _aiChatService = AiChatService();

  final List<Map<String, String>> _messages = [];
  String _selectedMode = 'general';
  String? _activeConversationId;
  bool _isLoading = false;

  final Map<String, Map<String, dynamic>> _modes = {
    'general': {'label': 'General Chat', 'icon': '💬', 'color': AppTheme.primary},
    'generate': {'label': 'Generate Ideas', 'icon': '💡', 'color': Color(0xFFF59E0B)},
    'improve': {'label': 'Improve Idea', 'icon': '🔧', 'color': AppTheme.secondary},
    'project': {'label': 'Project Plan', 'icon': '🚀', 'color': Color(0xFF8B5CF6)},
    'challenge': {'label': 'Challenge Thinking', 'icon': '🛡️', 'color': Color(0xFFEF4444)},
  };

  final List<String> _suggestedPrompts = [
    'How can I improve this idea?',
    'What are the potential risks?',
    'Turn this into a project plan.',
    'Give me another creative angle.',
  ];

  @override
  void initState() {
    super.initState();
    _initConversation();
  }

  Future<void> _initConversation() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user != null) {
      _activeConversationId = await _aiChatService.createConversation(user.uid, 'Brainstorm Session');
    }
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final userMessage = text.trim();
    setState(() {
      _messages.add({'role': 'user', 'text': userMessage});
      _isLoading = true;
    });
    _promptController.clear();
    _scrollToBottom();

    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;

    if (user != null && _activeConversationId != null) {
      await _aiChatService.saveMessage(user.uid, _activeConversationId!, 'user', userMessage);
    }

    final response = await GeminiService.generateBrainstormResponse(
      history: _messages.sublist(0, _messages.length - 1),
      currentPrompt: userMessage,
      mode: _selectedMode,
    );

    if (!mounted) return;
    setState(() {
      _messages.add({'role': 'model', 'text': response});
      _isLoading = false;
    });
    _scrollToBottom();

    if (user != null && _activeConversationId != null) {
      await _aiChatService.saveMessage(user.uid, _activeConversationId!, 'model', response);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _promptController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Row(
          children: [
            const Text('🤖 ', style: TextStyle(fontSize: 20)),
            const Text('MindMesh AI'),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.success.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text('Online', style: TextStyle(color: AppTheme.success, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'New Conversation',
            onPressed: () async {
              setState(() {
                _messages.clear();
              });
              await _initConversation();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Unique AI Mode Selector Cards
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: _modes.entries.map((entry) {
                final isSelected = _selectedMode == entry.key;
                final modeData = entry.value;
                final color = modeData['color'] as Color;

                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Material(
                    color: isSelected ? color : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    elevation: isSelected ? 4 : 1,
                    shadowColor: color.withOpacity(0.4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        setState(() {
                          _selectedMode = entry.key;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        child: Row(
                          children: [
                            Text(modeData['icon'] as String, style: const TextStyle(fontSize: 16)),
                            const SizedBox(width: 8),
                            Text(
                              modeData['label'] as String,
                              style: TextStyle(
                                color: isSelected ? Colors.white : AppTheme.textMain,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1),

          // Chat Messages List
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppTheme.primary, AppTheme.deepIndigo],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primary.withOpacity(0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: const Center(child: Text('✨', style: TextStyle(fontSize: 40))),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Your Intelligent Brainstorming Partner',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textMain),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Select a mode above, share your concept or question, and let AI help you innovate and plan with context awareness.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.textMuted, fontSize: 14, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final isUser = msg['role'] == 'user';
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Row(
                          mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!isUser) ...[
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppTheme.primary,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Center(child: Text('🤖', style: TextStyle(fontSize: 16))),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  gradient: isUser
                                      ? const LinearGradient(
                                          colors: [AppTheme.primary, AppTheme.primaryDark],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        )
                                      : null,
                                  color: isUser ? null : Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      msg['text']!,
                                      style: TextStyle(
                                        color: isUser ? Colors.white : AppTheme.textMain,
                                        fontSize: 15,
                                        height: 1.45,
                                      ),
                                    ),
                                    if (!isUser) ...[
                                      const SizedBox(height: 10),
                                      Align(
                                        alignment: Alignment.bottomRight,
                                        child: InkWell(
                                          onTap: () {
                                            Clipboard.setData(ClipboardData(text: msg['text']!));
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(content: Text('Copied to clipboard! 📋'), duration: Duration(seconds: 1)),
                                            );
                                          },
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: const [
                                              Icon(Icons.copy_rounded, size: 13, color: AppTheme.textMuted),
                                              SizedBox(width: 4),
                                              Text('Copy', style: TextStyle(fontSize: 11, color: AppTheme.textMuted, fontWeight: FontWeight.w600)),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            if (isUser) ...[
                              const SizedBox(width: 8),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppTheme.deepIndigo,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Center(child: Text('👤', style: TextStyle(fontSize: 16))),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // Typing Indicator
          if (_isLoading)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)],
                    ),
                    child: Row(
                      children: const [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primary),
                        ),
                        SizedBox(width: 8),
                        Text('MindMesh AI is thinking...', style: TextStyle(color: AppTheme.textMuted, fontSize: 13, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Suggested Follow-up Chips
          if (_messages.isNotEmpty && !_isLoading)
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: _suggestedPrompts.map((suggestion) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(suggestion, style: const TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.w600)),
                      backgroundColor: Colors.white,
                      elevation: 1,
                      shadowColor: AppTheme.primary.withOpacity(0.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: AppTheme.primary.withOpacity(0.2), width: 1),
                      ),
                      onPressed: () => _sendMessage(suggestion),
                    ),
                  );
                }).toList(),
              ),
            ),

          // Premium Input Bar
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.divider),
                    ),
                    child: TextField(
                      controller: _promptController,
                      maxLines: null,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Ask MindMesh AI anything...',
                        border: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                      onSubmitted: (value) => _sendMessage(value),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Material(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _sendMessage(_promptController.text),
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
