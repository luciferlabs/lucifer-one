import 'package:flutter_test/flutter_test.dart';
import 'package:lucifer_one/core/intelligence/ai_contracts.dart';
import 'package:lucifer_one/core/intelligence/intelligence_gateway.dart';
import 'package:lucifer_one/core/intelligence/providers/mock_ai_provider.dart';

void main() {
  group('Lucifer Intelligence Gateway', () {
    test('exposes the selected provider identity', () {
      final gateway = LuciferIntelligenceGateway(provider: MockAiProvider());

      expect(gateway.activeProviderId, 'lucifer-mock');
    });

    test('streams a response from the mock provider', () async {
      final gateway = LuciferIntelligenceGateway(provider: MockAiProvider());

      final request = AiRequest(
        messages: [AiMessage(role: 'user', content: 'Hello Lucifer')],
      );

      final chunks = await gateway.streamResponse(request).toList();
      final response = chunks.join();

      expect(chunks.length, greaterThan(1));
      expect(response, contains('Hello Lucifer'));
      expect(response, contains('simulated response'));
    });

    test('rejects requests without a user message', () {
      expect(
        () => AiRequest(
          messages: [
            AiMessage(role: 'system', content: 'You are Lucifer One.'),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('rejects unsupported message roles', () {
      expect(
        () => AiMessage(role: 'tool', content: 'Result'),
        throwsArgumentError,
      );
    });
  });
}
