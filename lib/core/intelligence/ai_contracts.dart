class AiMessage {
  AiMessage({required this.role, required this.content}) {
    const allowed = {'system', 'user', 'assistant'};
    if (!allowed.contains(role)) {
      throw ArgumentError('Unsupported AI message role: $role');
    }
    if (content.trim().isEmpty) {
      throw ArgumentError('AI message content cannot be empty.');
    }
  }

  final String role;
  final String content;
}

class AiRequest {
  AiRequest({required List<AiMessage> messages, this.temperature = 0.7})
    : messages = List.unmodifiable(messages) {
    if (messages.isEmpty ||
        !messages.any((message) => message.role == 'user')) {
      throw ArgumentError('An AI request must contain a user message.');
    }
    if (temperature < 0 || temperature > 2) {
      throw ArgumentError('Temperature must be between 0 and 2.');
    }
  }

  final List<AiMessage> messages;
  final double temperature;
}

abstract interface class AiProvider {
  String get id;

  Stream<String> generate(AiRequest request);
}

class AiProviderException implements Exception {
  const AiProviderException(this.message, {this.providerId});

  final String message;
  final String? providerId;

  @override
  String toString() =>
      'AiProviderException(${providerId ?? 'unknown'}): $message';
}
