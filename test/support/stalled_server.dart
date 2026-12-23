import 'dart:async';
import 'dart:io';

/// Accepts HTTP requests and stalls either before headers or mid-body.
class StalledHttpServer {
  StalledHttpServer._(this._server, this._gate, this._sendHeaders);

  final HttpServer _server;
  final Completer<void> _gate;
  final bool _sendHeaders;
  int requests = 0;
  bool _closed = false;

  static Future<StalledHttpServer> start({bool sendHeaders = false}) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final stalled = StalledHttpServer._(server, Completer<void>(), sendHeaders);
    server.listen(stalled._handle);
    return stalled;
  }

  String get baseUrl => 'http://127.0.0.1:${_server.port}';

  Uri get url => Uri.parse('$baseUrl/stall');

  Future<void> _handle(HttpRequest request) async {
    requests++;
    final response = request.response;
    try {
      if (_sendHeaders) {
        response.headers.contentType = ContentType.json;
        response.write('{"partial":');
        await response.flush();
      }
      await _gate.future;
      await response.close();
    } catch (_) {
      // The client closed the connection after timing out.
    }
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    if (!_gate.isCompleted) _gate.complete();
    await _server.close(force: true);
  }
}
