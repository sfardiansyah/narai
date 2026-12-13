import 'package:seikai/features/llm/domain/llm.dart';

/// Records requests and answers with [text]; set [error] to fail instead.
class FakeLlmClient implements LlmClient {
  FakeLlmClient(this.text);

  final String text;
  Object? error;
  LlmRequest? last;
  final List<LlmRequest> requests = [];

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    last = request;
    requests.add(request);
    if (error case final failure?) throw failure;
    return LlmResponse(text: text, model: 'fake');
  }
}
