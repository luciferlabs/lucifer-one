import 'package:material_ui/material_ui.dart';

import 'core/database/app_database.dart';
import 'core/database/conversation_repository.dart';
import 'core/intelligence/ai_contracts.dart';
import 'core/intelligence/intelligence_gateway.dart';
import 'core/intelligence/providers/mock_ai_provider.dart';
import 'features/talk/widgets/conversation_history_panel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final database = AppDatabase();
  final repository = ConversationRepository(database);
  final gateway = LuciferIntelligenceGateway(provider: MockAiProvider());

  runApp(LuciferOneApp(repository: repository, gateway: gateway));
}

const ink = Color(0xFF292820);
const muted = Color(0xFF817E73);
const cream = Color(0xFFF8F7F2);
const gold = Color(0xFFB18B55);
const line = Color(0xFFECEAE3);

class LuciferOneApp extends StatelessWidget {
  const LuciferOneApp({
    super.key,
    required this.repository,
    required this.gateway,
  });

  final ConversationRepository repository;
  final LuciferIntelligenceGateway gateway;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Lucifer One',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(seedColor: gold),
        fontFamily: 'Arial',
      ),
      home: LuciferHome(repository: repository, gateway: gateway),
    );
  }
}

class LuciferHome extends StatefulWidget {
  const LuciferHome({
    super.key,
    required this.repository,
    required this.gateway,
  });

  final ConversationRepository repository;
  final LuciferIntelligenceGateway gateway;

  @override
  State<LuciferHome> createState() => _LuciferHomeState();
}

class _LuciferHomeState extends State<LuciferHome> {
  int selectedIndex = 0;

  final sections = [
    'Home',
    'Talk',
    'Think',
    'Learn',
    'Vital',
    'Do',
    'My Journey',
  ];

  final icons = [
    Icons.home_outlined,
    Icons.chat_bubble_outline,
    Icons.psychology_outlined,
    Icons.lightbulb_outline,
    Icons.favorite_border,
    Icons.task_alt,
    Icons.auto_stories_outlined,
  ];

  void navigate(int index) {
    setState(() => selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 750;

    return Scaffold(
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              backgroundColor: Colors.white,
              selectedIndex: selectedIndex,
              onDestinationSelected: navigate,
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Icon(Icons.brightness_5_outlined, color: gold, size: 30),
              ),
              destinations: List.generate(
                sections.length,
                (i) => NavigationRailDestination(
                  icon: Icon(icons[i]),
                  label: Text(sections[i]),
                ),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                _topBar(),
                Expanded(
                  child: selectedIndex == 0
                      ? _homeContent()
                      : selectedIndex == 1
                      ? TalkScreen(
                          repository: widget.repository,
                          gateway: widget.gateway,
                        )
                      : _sectionContent(sections[selectedIndex]),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: selectedIndex < 5 ? selectedIndex : 0,
              onDestinationSelected: navigate,
              destinations: List.generate(
                5,
                (i) => NavigationDestination(
                  icon: Icon(icons[i]),
                  label: sections[i],
                ),
              ),
            ),
    );
  }

  Widget _topBar() {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: line)),
      ),
      child: Row(
        children: [
          const Text(
            'LUCIFER ONE',
            style: TextStyle(
              fontSize: 17,
              letterSpacing: 3,
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
          const Spacer(),
          const Icon(Icons.notifications_none, color: muted),
          const SizedBox(width: 22),
          const CircleAvatar(
            radius: 18,
            backgroundColor: Color(0xFFEDE5D7),
            child: Text('S', style: TextStyle(color: ink)),
          ),
        ],
      ),
    );
  }

  Widget _homeContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1050),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 18),
              const Text(
                'A little more clarity. Every day.',
                style: TextStyle(color: muted, fontSize: 15),
              ),
              const SizedBox(height: 8),
              const Text(
                'Welcome to Lucifer One.',
                style: TextStyle(
                  color: ink,
                  fontSize: 34,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0E9DC),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MY AI KNOWS ME.',
                      style: TextStyle(
                        color: gold,
                        fontSize: 12,
                        letterSpacing: 3,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'An Intelligence for Life.',
                      style: TextStyle(
                        color: ink,
                        fontSize: 29,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'A space to think, learn, reflect and move forward.',
                      style: TextStyle(color: muted, fontSize: 15),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: () => navigate(1),
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('Start a conversation'),
                      style: FilledButton.styleFrom(
                        backgroundColor: ink,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 34),
              const Text(
                'Your spaces',
                style: TextStyle(
                  color: ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth > 700 ? 3 : 2;
                  return GridView.count(
                    crossAxisCount: columns,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 2.0,
                    children: [
                      _spaceCard(
                        'Talk',
                        'Conversations that understand',
                        Icons.forum_outlined,
                        1,
                      ),
                      _spaceCard(
                        'Think',
                        'Explore ideas and decisions',
                        Icons.psychology_outlined,
                        2,
                      ),
                      _spaceCard(
                        'Learn',
                        'Discover something new',
                        Icons.menu_book_outlined,
                        3,
                      ),
                      _spaceCard(
                        'Vital',
                        'Your health and wellbeing',
                        Icons.favorite_border,
                        4,
                      ),
                      _spaceCard(
                        'Do',
                        'Turn intentions into action',
                        Icons.task_alt,
                        5,
                      ),
                      _spaceCard(
                        'My Journey',
                        'Your goals and milestones',
                        Icons.auto_stories_outlined,
                        6,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: line),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.auto_awesome_outlined, color: gold, size: 27),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your journey starts here',
                            style: TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'A personal intelligence, shaped around what matters to you.',
                            style: TextStyle(color: muted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _spaceCard(String title, String subtitle, IconData icon, int index) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => navigate(index),
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: gold, size: 25),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                color: ink,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: muted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionContent(String section) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icons[selectedIndex], color: gold, size: 48),
          const SizedBox(height: 18),
          Text(
            section,
            style: const TextStyle(
              color: ink,
              fontSize: 28,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'This space is being prepared.',
            style: TextStyle(color: muted, fontSize: 15),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () => navigate(0),
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }
}

class TalkScreen extends StatefulWidget {
  const TalkScreen({
    super.key,
    required this.repository,
    required this.gateway,
  });

  final ConversationRepository repository;
  final LuciferIntelligenceGateway gateway;

  @override
  State<TalkScreen> createState() => _TalkScreenState();
}

class _TalkScreenState extends State<TalkScreen> {
  final TextEditingController controller = TextEditingController();
  final ScrollController scrollController = ScrollController();

  final List<Map<String, String>> messages = [];

  String? _activeConversationId;
  bool _isLoading = true;
  bool _isSending = false;
  int _historyRefreshToken = 0;

  @override
  void initState() {
    super.initState();
    _loadLatestConversation();
  }

  Future<void> _loadLatestConversation() async {
    try {
      final conversations = await widget.repository.getConversations();

      if (!mounted) return;

      if (conversations.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      await _loadConversation(conversations.first.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Could not load your saved conversations.');
    }
  }

  Future<void> _loadConversation(String id) async {
    if (_isSending) return;

    setState(() {
      _isLoading = true;
      messages.clear();
    });

    try {
      final savedMessages = await widget.repository.getMessages(id);

      if (!mounted) return;

      setState(() {
        _activeConversationId = id;
        messages.addAll(
          savedMessages.map(
            (message) => {'role': message.role, 'text': message.content},
          ),
        );
        _isLoading = false;
      });

      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Could not open this conversation.');
    }
  }

  void _startNewConversation() {
    if (_isSending || _isLoading) return;

    setState(() {
      _activeConversationId = null;
      messages.clear();
      controller.clear();
    });
  }

  String _titleFromMessage(String text) {
    final clean = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.length <= 60) return clean;

    final shortened = clean.substring(0, 60);
    final lastSpace = shortened.lastIndexOf(' ');

    return '${shortened.substring(0, lastSpace > 30 ? lastSpace : 60)}…';
  }

  Future<void> sendMessage() async {
    final text = controller.text.trim();

    if (text.isEmpty || _isSending || _isLoading) return;

    setState(() => _isSending = true);

    String? newlyCreatedConversationId;
    late final String conversationId;

    // First: save the user's message. It must survive provider failures.
    try {
      final existingId = _activeConversationId;

      if (existingId == null) {
        conversationId = await widget.repository.createConversation(
          title: _titleFromMessage(text),
        );
        newlyCreatedConversationId = conversationId;
      } else {
        conversationId = existingId;
      }

      await widget.repository.saveMessage(
        conversationId: conversationId,
        role: 'user',
        content: text,
      );
    } catch (_) {
      if (newlyCreatedConversationId != null) {
        try {
          await widget.repository.deleteConversation(
            newlyCreatedConversationId,
          );
        } catch (_) {
          // Preserve the original save error.
        }
      }

      if (!mounted) return;
      setState(() => _isSending = false);
      _showMessage('Your message could not be saved. Please try again.');
      return;
    }

    if (!mounted) return;

    final assistantMessage = <String, String>{'role': 'assistant', 'text': ''};

    setState(() {
      _activeConversationId = conversationId;
      messages.add({'role': 'user', 'text': text});
      messages.add(assistantMessage);
      _historyRefreshToken++;
    });

    controller.clear();
    _scrollToBottom();

    // Second: send the saved conversation context to the intelligence gateway.
    try {
      final savedMessages = await widget.repository.getMessages(conversationId);

      final request = AiRequest(
        messages: savedMessages
            .map(
              (message) =>
                  AiMessage(role: message.role, content: message.content),
            )
            .toList(),
      );

      final response = StringBuffer();

      await for (final chunk in widget.gateway.streamResponse(request)) {
        response.write(chunk);

        if (!mounted) return;

        setState(() {
          assistantMessage['text'] = response.toString();
        });

        _scrollToBottom();
      }

      final completedResponse = response.toString().trim();

      if (completedResponse.isEmpty) {
        throw const AiProviderException(
          'The provider returned an empty response.',
        );
      }

      // Third: persist the completed assistant response.
      await widget.repository.saveMessage(
        conversationId: conversationId,
        role: 'assistant',
        content: completedResponse,
      );

      if (!mounted) return;

      setState(() {
        assistantMessage['text'] = completedResponse;
        _isSending = false;
        _historyRefreshToken++;
      });

      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;

      setState(() {
        messages.remove(assistantMessage);
        _isSending = false;
      });

      _showMessage(
        'Your message is saved, but Lucifer could not complete a response. Please try again.',
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openMobileHistory() {
    if (_isSending || _isLoading) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.7,
            child: ConversationHistoryPanel(
              repository: widget.repository,
              activeConversationId: _activeConversationId,
              refreshToken: _historyRefreshToken,
              onNewConversation: () {
                Navigator.pop(sheetContext);
                _startNewConversation();
              },
              onConversationRemoved: (id) {
                Navigator.pop(sheetContext);
                if (_activeConversationId == id) {
                  _startNewConversation();
                }
              },
              onSelectConversation: (id) {
                Navigator.pop(sheetContext);
                _loadConversation(id);
              },
            ),
          ),
        );
      },
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 900;

    final conversationArea = Column(
      children: [
        if (!wide)
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: line)),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Conversation history',
                  onPressed: _openMobileHistory,
                  icon: const Icon(Icons.menu, color: ink),
                ),
                const Expanded(
                  child: Text(
                    'Talk',
                    style: TextStyle(color: ink, fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  tooltip: 'New conversation',
                  onPressed: _startNewConversation,
                  icon: const Icon(Icons.add, color: ink),
                ),
              ],
            ),
          ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : messages.isEmpty
              ? _welcome()
              : ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 28,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return _messageBubble(
                      message['text']!,
                      message['role'] == 'user',
                    );
                  },
                ),
        ),
        _composer(),
      ],
    );

    if (!wide) return conversationArea;

    return Row(
      children: [
        ConversationHistoryPanel(
          repository: widget.repository,
          activeConversationId: _activeConversationId,
          refreshToken: _historyRefreshToken,
          onNewConversation: _startNewConversation,
          onConversationRemoved: (id) {
            if (_activeConversationId == id) {
              _startNewConversation();
            }
          },
          onSelectConversation: _loadConversation,
        ),
        Expanded(child: conversationArea),
      ],
    );
  }

  Widget _welcome() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 66,
                width: 66,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0E9DC),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.brightness_5_outlined,
                  color: gold,
                  size: 34,
                ),
              ),
              const SizedBox(height: 25),
              const Text(
                'A conversation begins here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ink,
                  fontSize: 27,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Ask a question, explore an idea, share a thought or simply talk.',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 15, height: 1.6),
              ),
              const SizedBox(height: 30),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  _suggestion('Help me think clearly'),
                  _suggestion('Teach me something new'),
                  _suggestion('Help me plan my day'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _suggestion(String text) {
    return ActionChip(
      label: Text(text),
      backgroundColor: Colors.white,
      side: const BorderSide(color: line),
      labelStyle: const TextStyle(color: ink, fontSize: 12),
      onPressed: _isSending || _isLoading
          ? null
          : () {
              controller.text = text;
              sendMessage();
            },
    );
  }

  Widget _messageBubble(String text, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: isUser ? const Color(0xFFEDE5D7) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: line),
        ),
        child: Text(
          text,
          style: const TextStyle(color: ink, fontSize: 15, height: 1.5),
        ),
      ),
    );
  }

  Widget _composer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: line)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Write something to Lucifer One...',
                        hintStyle: const TextStyle(color: muted),
                        filled: true,
                        fillColor: cream,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    onPressed: _isSending || _isLoading ? null : sendMessage,
                    icon: const Icon(Icons.arrow_upward),
                    style: IconButton.styleFrom(
                      backgroundColor: ink,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(52, 52),
                    ),
                    tooltip: 'Send message',
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                _isSending
                    ? 'Lucifer is thinking...'
                    : 'Connected · Simulated intelligence',
                style: const TextStyle(color: muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
