import 'package:flutter_test/flutter_test.dart';
import 'package:lucifer_one/main.dart';

void main() {
  testWidgets('Lucifer One launches without errors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LuciferOneApp());
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
