import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Conversations, Messages])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'lucifer_one'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          if (from < 2) {
            await migrator.addColumn(
              conversations,
              conversations.activityAtMicros,
            );

            await customStatement('''
              UPDATE conversations
              SET activity_at_micros = updated_at * 1000000
              WHERE activity_at_micros = 0
            ''');
          }

          if (from < 3) {
            await migrator.addColumn(
              messages,
              messages.createdAtMicros,
            );

            await customStatement('''
              UPDATE messages
              SET created_at_micros = created_at * 1000000
              WHERE created_at_micros = 0
            ''');
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
