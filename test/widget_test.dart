import 'package:flutter/widgets.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucifer_one/core/database/app_database.dart';
import 'package:lucifer_one/core/database/conversation_repository.dart';
import 'package:lucifer_one/core/intelligence/intelligence_gateway.dart';
import 'package:lucifer_one/core/intelligence/providers/mock_ai_provider.dart';
import 'package:lucifer_one/main.dart';

void main() {
  testWidgets('Lucifer One launches without errors', (
    WidgetTester tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    final repository = ConversationRepository(database);

    await tester.pumpWidget(
      LuciferOneApp(
        repository: repository,
        gateway: LuciferIntelligenceGateway(provider: MockAiProvider()),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await database.close();
  });
}
