import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:lucifer_one/core/database/app_database.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('creates and retrieves a conversation', () async {
    final now = DateTime.utc(2026, 12, 6);

    await database
        .into(database.conversations)
        .insert(
          ConversationsCompanion.insert(
            id: 'conversation-1',
            title: 'My first conversation',
            createdAt: now,
            updatedAt: now,
          ),
        );

    final conversations = await database.select(database.conversations).get();

    expect(conversations, hasLength(1));
    expect(conversations.first.title, 'My first conversation');
  });

  test('saves and retrieves messages in a conversation', () async {
    final now = DateTime.utc(2026, 12, 6);

    await database
        .into(database.conversations)
        .insert(
          ConversationsCompanion.insert(
            id: 'conversation-1',
            title: 'Planning',
            createdAt: now,
            updatedAt: now,
          ),
        );

    await database
        .into(database.messages)
        .insert(
          MessagesCompanion.insert(
            id: 'message-1',
            conversationId: 'conversation-1',
            role: 'user',
            content: 'Help me plan my day.',
            createdAt: now,
          ),
        );

    final messages = await database.select(database.messages).get();

    expect(messages, hasLength(1));
    expect(messages.first.content, 'Help me plan my day.');
    expect(messages.first.role, 'user');
  });

  test('deleting a conversation deletes its messages', () async {
    final now = DateTime.utc(2026, 12, 6);

    await database
        .into(database.conversations)
        .insert(
          ConversationsCompanion.insert(
            id: 'conversation-1',
            title: 'Temporary conversation',
            createdAt: now,
            updatedAt: now,
          ),
        );

    await database
        .into(database.messages)
        .insert(
          MessagesCompanion.insert(
            id: 'message-1',
            conversationId: 'conversation-1',
            role: 'user',
            content: 'This message should be deleted.',
            createdAt: now,
          ),
        );

    await (database.delete(
      database.conversations,
    )..where((table) => table.id.equals('conversation-1'))).go();

    final remainingMessages = await database.select(database.messages).get();

    expect(remainingMessages, isEmpty);
  });
}
