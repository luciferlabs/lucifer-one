import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

class LuciferDatabaseStorage {
  static Future<Directory> databaseDirectory() async {
    final home = Platform.environment['HOME'] ?? '.';
    final xdgData = Platform.environment['XDG_DATA_HOME'];

    final base = xdgData != null && xdgData.isNotEmpty
        ? xdgData
        : '$home/.local/share';

    final directory = Directory('$base/luciferlabs/lucifer_one');

    await directory.create(recursive: true);
    return directory;
  }

  static Future<String> temporaryDirectory() async {
    final home = Platform.environment['HOME'] ?? '.';
    final xdgCache = Platform.environment['XDG_CACHE_HOME'];

    final base = xdgCache != null && xdgCache.isNotEmpty
        ? xdgCache
        : '$home/.cache';

    final directory = Directory('$base/luciferlabs/lucifer_one/tmp');

    await directory.create(recursive: true);
    return directory.path;
  }
}

@DriftDatabase(tables: [Conversations, Messages])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'lucifer_one',
              native: Platform.isLinux
                  ? DriftNativeOptions(
                      databaseDirectory:
                          LuciferDatabaseStorage.databaseDirectory,
                      tempDirectoryPath:
                          LuciferDatabaseStorage.temporaryDirectory,
                    )
                  : null,
            ),
      );

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.addColumn(conversations, conversations.activityAtMicros);

        await customStatement('''
              UPDATE conversations
              SET activity_at_micros = updated_at * 1000000
              WHERE activity_at_micros = 0
            ''');
      }

      if (from < 3) {
        await migrator.addColumn(messages, messages.createdAtMicros);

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
