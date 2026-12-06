import '../ai_contracts.dart';

class MockAiProvider implements AiProvider {
  @override
  String get id => 'lucifer-mock';

  @override
  Stream<String> generate(AiRequest request) async* {
    final latestUserMessage = request.messages
        .lastWhere((message) => message.role == 'user')
        .content;

    final response =
        'Lucifer One intelligence gateway is connected. '
        'Your message was received: "$latestUserMessage". '
        'This is a simulated response. No external AI provider is connected yet.';

    const chunkSize = 12;

    for (var offset = 0; offset < response.length; offset += chunkSize) {
      final end = (offset + chunkSize).clamp(0, response.length);
      yield response.substring(offset, end);
    }
  }
}
