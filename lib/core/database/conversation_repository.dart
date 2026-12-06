import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'app_database.dart';

class ConversationRepository {
  ConversationRepository(this._database);

  final AppDatabase _database;
  final Uuid _uuid = const Uuid();

  int _lastActivityMicros = 0;

  int _nextActivityMicros() {
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;

    _lastActivityMicros = now > _lastActivityMicros
        ? now
        : _lastActivityMicros + 1;

    return _lastActivityMicros;
  }

  Future<String> createConversation({String title = 'New conversation'}) async {
    final cleanTitle = title.trim();

    if (cleanTitle.isEmpty || cleanTitle.length > 200) {
      throw ArgumentError('Title must contain between 1 and 200 characters.');
    }

    final now = DateTime.now().toUtc();
    final activity = _nextActivityMicros();
    final id = _uuid.v4();

    await _database
        .into(_database.conversations)
        .insert(
          ConversationsCompanion.insert(
            id: id,
            title: cleanTitle,
            createdAt: now,
            updatedAt: now,
            activityAtMicros: Value(activity),
          ),
        );

    return id;
  }

  Future<List<Conversation>> getConversations({bool includeArchived = false}) {
    final query = _database.select(_database.conversations)
      ..orderBy([
        (table) => OrderingTerm(
          expression: table.activityAtMicros,
          mode: OrderingMode.desc,
        ),
      ]);

    if (!includeArchived) {
      query.where((table) => table.isArchived.equals(false));
    }

    return query.get();
  }

  Future<List<Message>> getMessages(String conversationId) {
    return (_database.select(_database.messages)
          ..where((table) => table.conversationId.equals(conversationId))
          ..orderBy([
            (table) => OrderingTerm(
              expression: table.createdAtMicros,
              mode: OrderingMode.asc,
            ),
          ]))
        .get();
  }

  Future<String> saveMessage({
    required String conversationId,
    required String role,
    required String content,
    String status = 'complete',
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now().toUtc();
    final activity = _nextActivityMicros();

    await _database.transaction(() async {
      final updated =
          await (_database.update(_database.conversations)..where(
                (table) =>
                    table.id.equals(conversationId) &
                    table.isArchived.equals(false),
              ))
              .write(
                ConversationsCompanion(
                  updatedAt: Value(now),
                  activityAtMicros: Value(activity),
                ),
              );

      if (updated != 1) {
        throw StateError('Conversation does not exist or is archived.');
      }

      await _database
          .into(_database.messages)
          .insert(
            MessagesCompanion.insert(
              id: id,
              conversationId: conversationId,
              role: role,
              content: content,
              createdAt: now,
              createdAtMicros: Value(activity),
              status: Value(status),
            ),
          );
    });

    return id;
  }

  Future<void> renameConversation(String id, String title) async {
    final cleanTitle = title.trim();

    if (cleanTitle.isEmpty || cleanTitle.length > 200) {
      throw ArgumentError('Title must contain between 1 and 200 characters.');
    }

    final updated =
        await (_database.update(
          _database.conversations,
        )..where((table) => table.id.equals(id))).write(
          ConversationsCompanion(
            title: Value(cleanTitle),
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );

    if (updated != 1) {
      throw StateError('Conversation does not exist.');
    }
  }

  Future<void> archiveConversation(String id) {
    return _setArchived(id, true);
  }

  Future<void> restoreConversation(String id) {
    return _setArchived(id, false);
  }

  Future<void> _setArchived(String id, bool archived) async {
    final updated =
        await (_database.update(_database.conversations)
              ..where((table) => table.id.equals(id)))
            .write(ConversationsCompanion(isArchived: Value(archived)));

    if (updated != 1) {
      throw StateError('Conversation does not exist.');
    }
  }

  Future<void> deleteConversation(String id) async {
    final deleted = await (_database.delete(
      _database.conversations,
    )..where((table) => table.id.equals(id))).go();

    if (deleted != 1) {
      throw StateError('Conversation does not exist.');
    }
  }
}
