import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/conversation_repository.dart';

const ink = Color(0xFF292820);
const muted = Color(0xFF817E73);
const cream = Color(0xFFF8F7F2);
const gold = Color(0xFFB18B55);
const line = Color(0xFFECEAE3);

class ConversationHistoryPanel extends StatefulWidget {
  const ConversationHistoryPanel({
    super.key,
    required this.repository,
    required this.activeConversationId,
    required this.onSelectConversation,
    required this.onNewConversation,
    required this.onConversationRemoved,
    this.refreshToken = 0,
  });

  final ConversationRepository repository;
  final String? activeConversationId;
  final ValueChanged<String> onSelectConversation;
  final VoidCallback onNewConversation;
  final ValueChanged<String> onConversationRemoved;
  final int refreshToken;

  @override
  State<ConversationHistoryPanel> createState() =>
      _ConversationHistoryPanelState();
}

class _ConversationHistoryPanelState extends State<ConversationHistoryPanel> {
  List<Conversation> _active = [];
  List<Conversation> _archived = [];
  bool _isLoading = true;
  bool _showArchived = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  @override
  void didUpdateWidget(covariant ConversationHistoryPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _loadConversations();
    }
  }

  Future<void> _loadConversations() async {
    if (mounted) setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        widget.repository.getConversations(),
        widget.repository.getConversations(includeArchived: true),
      ]);

      if (!mounted) return;

      setState(() {
        _active = results[0];
        _archived = results[1]
            .where((conversation) => conversation.isArchived)
            .toList();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _notify('Could not load conversation history.');
    }
  }

  List<Conversation> get _visibleConversations {
    final source = _showArchived ? _archived : _active;
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) return source;

    return source
        .where(
          (conversation) => conversation.title.toLowerCase().contains(query),
        )
        .toList();
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _rename(Conversation conversation) async {
    final controller = TextEditingController(text: conversation.title);

    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename conversation'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 200,
          decoration: const InputDecoration(
            labelText: 'Conversation title',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (title == null || title.trim().isEmpty) return;

    try {
      await widget.repository.renameConversation(conversation.id, title);
      await _loadConversations();
      _notify('Conversation renamed.');
    } catch (_) {
      _notify('Could not rename this conversation.');
    }
  }

  Future<bool> _confirm(
    String title,
    String message, {
    String confirmLabel = 'Confirm',
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: Colors.red.shade700)
                : null,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );

    return result == true;
  }

  Future<void> _archive(Conversation conversation) async {
    final confirmed = await _confirm(
      'Archive conversation?',
      '"${conversation.title}" will be moved to Archived. You can restore it later.',
      confirmLabel: 'Archive',
    );

    if (!confirmed) return;

    try {
      await widget.repository.archiveConversation(conversation.id);
      if (!mounted) return;
      if (widget.activeConversationId == conversation.id) {
        widget.onConversationRemoved(conversation.id);
      }
      await _loadConversations();
      _notify('Conversation archived.');
    } catch (_) {
      _notify('Could not archive this conversation.');
    }
  }

  Future<void> _restore(Conversation conversation) async {
    try {
      await widget.repository.restoreConversation(conversation.id);
      await _loadConversations();
      _notify('Conversation restored.');
    } catch (_) {
      _notify('Could not restore this conversation.');
    }
  }

  Future<void> _delete(Conversation conversation) async {
    final confirmed = await _confirm(
      'Delete permanently?',
      '"${conversation.title}" and all its messages will be permanently deleted. This cannot be undone.',
      confirmLabel: 'Delete permanently',
      destructive: true,
    );

    if (!confirmed) return;

    try {
      await widget.repository.deleteConversation(conversation.id);
      if (!mounted) return;
      if (widget.activeConversationId == conversation.id) {
        widget.onConversationRemoved(conversation.id);
      }
      await _loadConversations();
      _notify('Conversation permanently deleted.');
    } catch (_) {
      _notify('Could not delete this conversation.');
    }
  }

  Widget _conversationTile(Conversation conversation) {
    final selected = conversation.id == widget.activeConversationId;

    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          dense: true,
          selected: selected,
          selectedTileColor: cream,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          leading: Icon(
            _showArchived ? Icons.archive_outlined : Icons.chat_bubble_outline,
            size: 17,
            color: selected ? gold : muted,
          ),
          title: Text(
            conversation.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: ink,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          onTap: _showArchived
              ? null
              : () => widget.onSelectConversation(conversation.id),
          trailing: PopupMenuButton<String>(
            tooltip: 'Conversation actions',
            icon: const Icon(Icons.more_vert, size: 18, color: muted),
            onSelected: (action) {
              switch (action) {
                case 'rename':
                  _rename(conversation);
                case 'archive':
                  _archive(conversation);
                case 'restore':
                  _restore(conversation);
                case 'delete':
                  _delete(conversation);
              }
            },
            itemBuilder: (context) => [
              if (!_showArchived) ...[
                const PopupMenuItem(
                  value: 'rename',
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Rename'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'archive',
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.archive_outlined),
                    title: Text('Archive'),
                  ),
                ),
              ],
              if (_showArchived)
                const PopupMenuItem(
                  value: 'restore',
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.unarchive_outlined),
                    title: Text('Restore'),
                  ),
                ),
              const PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.delete_outline, color: Colors.red),
                  title: Text('Delete permanently'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conversations = _visibleConversations;

    return Container(
      width: 270,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 12, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Conversations',
                    style: TextStyle(
                      color: ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh history',
                  onPressed: _loadConversations,
                  icon: const Icon(Icons.refresh, color: muted),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: FilledButton.icon(
              onPressed: widget.onNewConversation,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New conversation'),
              style: FilledButton.styleFrom(
                backgroundColor: ink,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Active')),
                ButtonSegment(value: true, label: Text('Archived')),
              ],
              selected: {_showArchived},
              onSelectionChanged: (selection) {
                setState(() => _showArchived = selection.first);
              },
              showSelectedIcon: false,
              style: const ButtonStyle(
                textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 11)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Search conversations',
                hintStyle: const TextStyle(color: muted, fontSize: 12),
                prefixIcon: const Icon(Icons.search, size: 19, color: muted),
                filled: true,
                fillColor: cream,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Text(
              _showArchived ? 'ARCHIVED' : 'RECENT',
              style: const TextStyle(
                color: muted,
                fontSize: 10,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : conversations.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        _showArchived
                            ? 'No archived conversations.'
                            : _searchQuery.isEmpty
                            ? 'Your conversations will appear here.'
                            : 'No matching conversations found.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: muted,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: conversations.length,
                    itemBuilder: (context, index) =>
                        _conversationTile(conversations[index]),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              _showArchived
                  ? '${_archived.length} archived'
                  : '${_active.length} conversations',
              style: const TextStyle(color: muted, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
