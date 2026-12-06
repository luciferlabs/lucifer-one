import 'ai_contracts.dart';

class LuciferIntelligenceGateway {
  LuciferIntelligenceGateway({required this.provider});

  final AiProvider provider;

  String get activeProviderId => provider.id;

  Stream<String> streamResponse(AiRequest request) {
    return provider.generate(request);
  }
}
