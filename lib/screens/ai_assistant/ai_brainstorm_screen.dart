import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/ai_chat_service.dart';
import '../../services/auth_service.dart';
import '../../services/gemini_service.dart';
import '../../widgets/design_system/mindmesh_shell.dart';

class AiBrainstormScreen extends StatefulWidget {
  const AiBrainstormScreen({super.key});

  @override
  State<AiBrainstormScreen> createState() => _AiBrainstormScreenState();
}

class _AiBrainstormScreenState extends State<AiBrainstormScreen> {
  final _promptController = TextEditingController();
  final _historySearchController = TextEditingController();
  final _scrollController = ScrollController();
  final _aiChatService = AiChatService();

  final List<Map<String, String>> _messages = [];
  String _selectedMode = 'general';
  String? _activeConversationId;
  String _historyQuery = '';
  bool _isLoading = false;
  String? _lastError;
  String? _lastFailedPrompt;

  static const Map<String, Map<String, dynamic>> _modes = {
    'general': {
      'label': 'General Chat',
      'icon': Icons.chat_bubble_outline_rounded,
      'color': AppTheme.primary,
    },
    'generate': {
      'label': 'Generate Ideas',
      'icon': Icons.lightbulb_outline_rounded,
      'color': Color(0xFFD97706),
    },
    'improve': {
      'label': 'Improve Idea',
      'icon': Icons.tune_rounded,
      'color': AppTheme.secondary,
    },
    'project': {
      'label': 'Project Plan',
      'icon': Icons.rocket_launch_outlined,
      'color': Color(0xFF7C3AED),
    },
    'challenge': {
      'label': 'Challenge Thinking',
      'icon': Icons.gpp_maybe_outlined,
      'color': AppTheme.error,
    },
    'copilot': {
      'label': 'AI Idea Co-Pilot',
      'icon': Icons.auto_awesome_rounded,
      'color': AppTheme.deepIndigo,
    },
    'builder': {
      'label': 'Project Builder',
      'icon': Icons.architecture_rounded,
      'color': Color(0xFF0EA5E9),
    },
  };

  List<String> get _suggestedPrompts {
    switch (_selectedMode) {
      case 'generate':
        return [
          'Generate 3 AI ideas for university student productivity.',
          'Invent a zero-waste campus service under a small budget.',
          'Suggest a social platform feature that encourages honest peer feedback.',
        ];
      case 'copilot':
        return [
          'Evaluate feasibility, risks, and target users for an anonymous peer-review app.',
          'Suggest 3 alternative business models and a 90-day roadmap.',
        ];
      case 'builder':
        return [
          'Generate full project objectives, requirements, architecture, and milestones for my idea.',
          'Break down risks, resources, and expected outcomes for a Flutter + Firebase MVP.',
        ];
      case 'challenge':
        return [
          'What are the biggest blind spots and failure modes of this concept?',
          'Challenge my assumptions about user retention in anonymous networks.',
        ];
      default:
        return [
          'How can I make this idea more unique?',
          'Turn this concept into a phased capstone plan.',
          'Who is the ideal early-adopter audience?',
        ];
    }
  }

  Future<void> _ensureConversation(String firstPrompt) async {
    if (_activeConversationId != null) return;
    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    if (user == null) return;
    final title = firstPrompt.length > 44
        ? '${firstPrompt.substring(0, 44)}...'
        : firstPrompt;
    _activeConversationId = await _aiChatService.createConversation(
      user.uid,
      title,
      mode: _selectedMode,
    );
  }

  Future<void> _sendMessage(String text, {bool isRegenerate = false}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isLoading) return;

    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    final historyBefore = List<Map<String, String>>.from(_messages);

    setState(() {
      if (!isRegenerate) {
        _messages.add({'role': 'user', 'text': trimmed});
      }
      _isLoading = true;
      _lastError = null;
      _lastFailedPrompt = null;
    });
    _promptController.clear();
    _scrollToBottom();

    if (user != null && !isRegenerate) {
      await _ensureConversation(trimmed);
      if (_activeConversationId != null) {
        await _aiChatService.saveMessage(
          user.uid,
          _activeConversationId!,
          'user',
          trimmed,
          titleIfFirst: _messages.length == 1 ? trimmed : null,
        );
      }
    }

    final result = await GeminiService.generateBrainstormResult(
      history: historyBefore,
      currentPrompt: trimmed,
      mode: _selectedMode,
    );

    if (!mounted) return;
    if (result.hasError) {
      setState(() {
        _isLoading = false;
        _lastError = result.errorMessage;
        _lastFailedPrompt = trimmed;
      });
      return;
    }

    setState(() {
      _messages.add({'role': 'model', 'text': result.text});
      _isLoading = false;
    });
    _scrollToBottom();

    if (user != null && _activeConversationId != null) {
      await _aiChatService.saveMessage(
        user.uid,
        _activeConversationId!,
        'model',
        result.text,
      );
    }
  }

  void _regenerateLast() {
    if (_messages.isEmpty || _isLoading) return;
    if (_messages.last['role'] == 'model') {
      _messages.removeLast();
    }
    final lastUser = _messages.lastWhere(
      (m) => m['role'] == 'user',
      orElse: () => {},
    );
    final prompt = lastUser['text'];
    if (prompt != null && prompt.isNotEmpty) {
      _sendMessage(prompt, isRegenerate: true);
    }
  }

  void _startNewConversation() {
    setState(() {
      _activeConversationId = null;
      _messages.clear();
      _lastError = null;
      _lastFailedPrompt = null;
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _promptController.dispose();
    _historySearchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthService>(context).currentUser;

    return MindMeshShell(
      activeRoute: '/ai-assistant',
      pageTitle: 'MindMesh AI Studio',
      appBarActions: [
        Container(
          margin: const EdgeInsets.only(right: 10),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: GeminiService.isBackendConfigured
                ? AppTheme.secondarySoft
                : AppTheme.warningSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            GeminiService.isBackendConfigured
                ? 'Gemini Proxy Connected'
                : 'Backend Proxy Required',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: GeminiService.isBackendConfigured
                  ? const Color(0xFF0F766E)
                  : AppTheme.warning,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: _startNewConversation,
          icon: const Icon(Icons.add_comment_outlined, size: 17),
          label: const Text('New Chat'),
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showHistorySidebar = constraints.maxWidth >= 900 && user != null;
          return Row(
            children: [
              if (showHistorySidebar)
                Container(
                  width: 260,
                  decoration: const BoxDecoration(
                    color: AppTheme.surface,
                    border: Border(right: BorderSide(color: AppTheme.divider)),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: TextField(
                          controller: _historySearchController,
                          onChanged: (v) => setState(
                              () => _historyQuery = v.trim().toLowerCase()),
                          decoration: const InputDecoration(
                            hintText: 'Search sessions...',
                            prefixIcon: Icon(Icons.search_rounded, size: 18),
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                          ),
                        ),
                      ),
                      Expanded(
                        child: StreamBuilder<List<AiConversationSummary>>(
                          stream:
                              _aiChatService.getConversationsStream(user.uid),
                          builder: (context, snap) {
                            final convs = (snap.data ?? [])
                                .where((c) =>
                                    _historyQuery.isEmpty ||
                                    c.title
                                        .toLowerCase()
                                        .contains(_historyQuery))
                                .toList();
                            if (convs.isEmpty) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text(
                                    'No saved AI sessions yet.',
                                    style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textSubtle),
                                  ),
                                ),
                              );
                            }
                            return ListView.builder(
                              itemCount: convs.length,
                              itemBuilder: (context, i) {
                                final c = convs[i];
                                final active = _activeConversationId == c.id;
                                return ListTile(
                                  dense: true,
                                  selected: active,
                                  selectedTileColor: AppTheme.primarySoft,
                                  title: Text(
                                    c.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    c.lastMessage,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 16),
                                    onPressed: () {
                                      _aiChatService.deleteConversation(
                                          user.uid, c.id);
                                      if (active) _startNewConversation();
                                    },
                                  ),
                                  onTap: () async {
                                    final msgs = await _aiChatService
                                        .getMessagesStream(user.uid, c.id)
                                        .first;
                                    if (!mounted) return;
                                    setState(() {
                                      _activeConversationId = c.id;
                                      _selectedMode = _modes.containsKey(c.mode)
                                          ? c.mode
                                          : 'general';
                                      _messages
                                        ..clear()
                                        ..addAll(msgs);
                                    });
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

              // Main AI Studio Pane
              Expanded(
                child: Column(
                  children: [
                    // Mode Selector Strip (5 Core Modes + Co-Pilot + Project Builder)
                    Container(
                      height: 58,
                      color: AppTheme.surface,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: _modes.entries.map((entry) {
                          final selected = _selectedMode == entry.key;
                          final data = entry.value;
                          final col = data['color'] as Color;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              selected: selected,
                              selectedColor: col,
                              backgroundColor: AppTheme.background,
                              avatar: Icon(
                                data['icon'] as IconData,
                                size: 16,
                                color: selected ? Colors.white : col,
                              ),
                              label: Text(data['label'] as String),
                              labelStyle: TextStyle(
                                color:
                                    selected ? Colors.white : AppTheme.textMain,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                              onSelected: (_) =>
                                  setState(() => _selectedMode = entry.key),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const Divider(height: 1),

                    // Messages Area
                    Expanded(
                      child: _messages.isEmpty
                          ? Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(28),
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 620),
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 72,
                                        height: 72,
                                        decoration: BoxDecoration(
                                          gradient: AppTheme.heroGradient,
                                          borderRadius:
                                              BorderRadius.circular(22),
                                        ),
                                        child: const Icon(
                                          Icons.auto_awesome_rounded,
                                          color: Colors.white,
                                          size: 34,
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                      const Text(
                                        'AI Idea Co-Pilot & Project Builder',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 23,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.deepIndigo,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Choose any of the 7 brainstorming modes above to generate concepts, run feasibility analyses, challenge assumptions, or build a complete project plan.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          color: AppTheme.textMuted,
                                          height: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 22),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        alignment: WrapAlignment.center,
                                        children: _suggestedPrompts
                                            .map(
                                              (s) => ActionChip(
                                                backgroundColor:
                                                    AppTheme.surface,
                                                side: const BorderSide(
                                                    color: AppTheme.divider),
                                                label: Text(
                                                  s,
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    color: AppTheme.deepIndigo,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                onPressed: () =>
                                                    _sendMessage(s),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.all(20),
                              itemCount: _messages.length,
                              itemBuilder: (context, i) {
                                final m = _messages[i];
                                final isUser = m['role'] == 'user';
                                return Align(
                                  alignment: isUser
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 720),
                                    child: Container(
                                      margin:
                                          const EdgeInsets.only(bottom: 14),
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: isUser
                                            ? AppTheme.primary
                                            : AppTheme.surface,
                                        borderRadius:
                                            BorderRadius.circular(18),
                                        border: isUser
                                            ? null
                                            : Border.all(
                                                color: AppTheme.divider),
                                        boxShadow: AppTheme.cardShadow,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          SelectableText(
                                            m['text'] ?? '',
                                            style: TextStyle(
                                              color: isUser
                                                  ? Colors.white
                                                  : AppTheme.textMain,
                                              fontSize: 14.5,
                                              height: 1.5,
                                            ),
                                          ),
                                          if (!isUser) ...[
                                            const SizedBox(height: 10),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                TextButton.icon(
                                                  onPressed: () {
                                                    Clipboard.setData(
                                                      ClipboardData(
                                                          text: m['text'] ?? ''),
                                                    );
                                                    ScaffoldMessenger.of(context)
                                                        .showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                            'Copied response.'),
                                                        duration: Duration(
                                                            seconds: 1),
                                                      ),
                                                    );
                                                  },
                                                  icon: const Icon(
                                                      Icons.copy_rounded,
                                                      size: 14),
                                                  label: const Text('Copy',
                                                      style: TextStyle(
                                                          fontSize: 12)),
                                                ),
                                                if (i == _messages.length - 1)
                                                  TextButton.icon(
                                                    onPressed: _regenerateLast,
                                                    icon: const Icon(
                                                        Icons.refresh_rounded,
                                                        size: 14),
                                                    label: const Text(
                                                        'Regenerate',
                                                        style: TextStyle(
                                                            fontSize: 12)),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),

                    // Honest Error Banner with Retry
                    if (_lastError != null)
                      Container(
                        margin: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                        padding: const EdgeInsets.all(13),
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
                                color: AppTheme.error, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _lastError!,
                                style: const TextStyle(
                                  color: AppTheme.error,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (_lastFailedPrompt != null)
                              TextButton(
                                onPressed: () => _sendMessage(
                                  _lastFailedPrompt!,
                                  isRegenerate: true,
                                ),
                                child: const Text('Retry'),
                              ),
                          ],
                        ),
                      ),

                    if (_isLoading)
                      const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.primary,
                              ),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'MindMesh AI is analyzing...',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Input Bar
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(
                        color: AppTheme.surface,
                        border: Border(top: BorderSide(color: AppTheme.divider)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _promptController,
                              maxLines: 3,
                              minLines: 1,
                              decoration: InputDecoration(
                                hintText:
                                    'Describe your idea or ask MindMesh AI (${_modes[_selectedMode]!['label']})...',
                              ),
                              onSubmitted: _sendMessage,
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton.icon(
                            onPressed: _isLoading
                                ? null
                                : () => _sendMessage(_promptController.text),
                            icon: const Icon(Icons.send_rounded, size: 17),
                            label: const Text('Send'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
