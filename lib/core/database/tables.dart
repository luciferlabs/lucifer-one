import 'package:drift/drift.dart';

class Conversations extends Table {
  TextColumn get id => text()();

  TextColumn get title => text().withLength(min: 1, max: 200)();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  IntColumn get activityAtMicros =>
      integer().withDefault(const Constant(0))();

  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Messages extends Table {
  TextColumn get id => text()();

  TextColumn get conversationId =>
      text().references(Conversations, #id, onDelete: KeyAction.cascade)();

  TextColumn get role => text().withLength(min: 1, max: 30)();

  TextColumn get content => text()();

  DateTimeColumn get createdAt => dateTime()();

  IntColumn get createdAtMicros =>
      integer().withDefault(const Constant(0))();

  TextColumn get status => text().withDefault(const Constant('complete'))();

  @override
  Set<Column> get primaryKey => {id};
}
