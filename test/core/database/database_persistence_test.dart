import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucifer_one/core/database/app_database.dart';
import 'package:lucifer_one/core/database/conversation_repository.dart';

void main() {
  test(
    'preserves conversations and messages after reopening database',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'lucifer_one_test_',
      );
      final file = File('${directory.path}/lucifer_one.sqlite');

      final firstDatabase = AppDatabase(NativeDatabase(file));
      final firstRepository = ConversationRepository(firstDatabase);

      String conversationId;

      try {
        conversationId = await firstRepository.createConversation(
          title: 'Persistent conversation',
        );

        await firstRepository.saveMessage(
          conversationId: conversationId,
          role: 'user',
          content: 'Remember this conversation.',
        );

        await firstRepository.saveMessage(
          conversationId: conversationId,
          role: 'assistant',
          content: 'I can retrieve this after reopening.',
        );
      } finally {
        await firstDatabase.close();
      }

      final secondDatabase = AppDatabase(NativeDatabase(file));
      final secondRepository = ConversationRepository(secondDatabase);

      try {
        final conversations = await secondRepository.getConversations();

        final messages = await secondRepository.getMessages(conversationId);

        expect(conversations, hasLength(1));
        expect(conversations.single.title, 'Persistent conversation');

        expect(messages, hasLength(2));
        expect(messages[0].content, 'Remember this conversation.');
        expect(messages[1].content, 'I can retrieve this after reopening.');
      } finally {
        await secondDatabase.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
