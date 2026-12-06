import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucifer_one/core/database/app_database.dart';

void main() {
  test('upgrades version 1 database to version 3 without data loss', () async {
    const legacyUpdatedAt = 1796553600;

    final executor = NativeDatabase.memory(
      setup: (database) {
        database.execute('''
          CREATE TABLE conversations (
            id TEXT NOT NULL PRIMARY KEY,
            title TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0
          )
        ''');

        database.execute('''
          CREATE TABLE messages (
            id TEXT NOT NULL PRIMARY KEY,
            conversation_id TEXT NOT NULL
              REFERENCES conversations(id) ON DELETE CASCADE,
            role TEXT NOT NULL,
            content TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            status TEXT NOT NULL DEFAULT 'complete'
          )
        ''');

        database.execute('''
          INSERT INTO conversations (
            id, title, created_at, updated_at, is_archived
          ) VALUES (
            'legacy-1', 'Existing conversation',
            $legacyUpdatedAt, $legacyUpdatedAt, 0
          )
        ''');

        database.execute('''
          INSERT INTO messages (
            id, conversation_id, role, content, created_at, status
          ) VALUES (
            'legacy-message-1', 'legacy-1', 'user',
            'This message must survive migration.',
            $legacyUpdatedAt, 'complete'
          )
        ''');

        database.execute('PRAGMA user_version = 1');
      },
    );

    final database = AppDatabase(executor);

    try {
      final conversations = await database.select(database.conversations).get();

      final messages = await database.select(database.messages).get();

      expect(conversations, hasLength(1));
      expect(conversations.single.title, 'Existing conversation');
      expect(conversations.single.activityAtMicros, legacyUpdatedAt * 1000000);

      expect(messages, hasLength(1));
      expect(messages.single.content, 'This message must survive migration.');
      expect(messages.single.createdAtMicros, legacyUpdatedAt * 1000000);
    } finally {
      await database.close();
    }
  });
}
