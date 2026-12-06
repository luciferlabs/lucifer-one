import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucifer_one/core/database/app_database.dart';
import 'package:lucifer_one/core/database/conversation_repository.dart';

void main() {
  late AppDatabase database;
  late ConversationRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = ConversationRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('creates conversations with unique IDs', () async {
    final first = await repository.createConversation();
    final second = await repository.createConversation();

    expect(first, isNotEmpty);
    expect(second, isNotEmpty);
    expect(first, isNot(second));

    final conversations = await repository.getConversations();
    expect(conversations, hasLength(2));
  });

  test('lists conversations with newest activity first', () async {
    final first = await repository.createConversation(title: 'First');
    await Future.delayed(const Duration(milliseconds: 20));

    final second = await repository.createConversation(title: 'Second');

    final conversations = await repository.getConversations();

    expect(conversations.first.id, second);
    expect(conversations.last.id, first);
  });

  test('saves messages and retrieves them chronologically', () async {
    final conversationId = await repository.createConversation();

    await repository.saveMessage(
      conversationId: conversationId,
      role: 'user',
      content: 'First message',
    );

    await Future.delayed(const Duration(milliseconds: 20));

    await repository.saveMessage(
      conversationId: conversationId,
      role: 'assistant',
      content: 'Second message',
    );

    final messages = await repository.getMessages(conversationId);

    expect(messages, hasLength(2));
    expect(messages[0].content, 'First message');
    expect(messages[1].content, 'Second message');
  });

  test('renames conversations and rejects invalid titles', () async {
    final id = await repository.createConversation();

    await repository.renameConversation(id, '  New title  ');

    final conversations = await repository.getConversations();
    expect(conversations.single.title, 'New title');

    await expectLater(
      repository.renameConversation(id, '   '),
      throwsArgumentError,
    );

    await expectLater(
      repository.renameConversation(id, 'x' * 201),
      throwsArgumentError,
    );
  });

  test('archives conversations and excludes them by default', () async {
    final id = await repository.createConversation(title: 'Archived');
    await repository.archiveConversation(id);

    final active = await repository.getConversations();
    final all = await repository.getConversations(includeArchived: true);

    expect(active, isEmpty);
    expect(all, hasLength(1));
    expect(all.single.isArchived, isTrue);
  });

  test('deletes a conversation and its messages', () async {
    final id = await repository.createConversation();

    await repository.saveMessage(
      conversationId: id,
      role: 'user',
      content: 'This should be deleted',
    );

    await repository.deleteConversation(id);

    expect(await repository.getConversations(includeArchived: true), isEmpty);
    expect(await repository.getMessages(id), isEmpty);
  });
  test('restores an archived conversation', () async {
    final id = await repository.createConversation(title: 'Restore me');

    await repository.archiveConversation(id);
    await repository.restoreConversation(id);

    final conversations = await repository.getConversations();

    expect(conversations, hasLength(1));
    expect(conversations.single.id, id);
    expect(conversations.single.isArchived, isFalse);
  });

  test('rejects messages sent to archived conversations', () async {
    final id = await repository.createConversation();

    await repository.archiveConversation(id);

    await expectLater(
      repository.saveMessage(
        conversationId: id,
        role: 'user',
        content: 'This should not be saved.',
      ),
      throwsStateError,
    );

    expect(await repository.getMessages(id), isEmpty);
  });

  test('rejects operations on nonexistent conversations', () async {
    const missingId = 'conversation-does-not-exist';

    await expectLater(
      repository.renameConversation(missingId, 'New title'),
      throwsStateError,
    );

    await expectLater(
      repository.archiveConversation(missingId),
      throwsStateError,
    );

    await expectLater(
      repository.restoreConversation(missingId),
      throwsStateError,
    );

    await expectLater(
      repository.deleteConversation(missingId),
      throwsStateError,
    );
  });

  test('preserves messages when archiving and restoring', () async {
    final id = await repository.createConversation();

    await repository.saveMessage(
      conversationId: id,
      role: 'user',
      content: 'Preserve this message.',
    );

    await repository.archiveConversation(id);
    await repository.restoreConversation(id);

    final messages = await repository.getMessages(id);

    expect(messages, hasLength(1));
    expect(messages.single.content, 'Preserve this message.');
  });

  test('rejects invalid conversation titles during creation', () async {
    await expectLater(
      repository.createConversation(title: '   '),
      throwsArgumentError,
    );

    await expectLater(
      repository.createConversation(title: 'x' * 201),
      throwsArgumentError,
    );
  });
}
