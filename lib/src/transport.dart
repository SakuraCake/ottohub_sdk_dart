import 'package:http/http.dart' as http;

/// HTTP transport contract used by the SDK.
///
/// An instance passed to [OttohubOptions.httpTransport] is closed by the
/// [OttohubClient] that uses it. Give each client a dedicated transport unless
/// the implementation supports shared use after [close].
abstract interface class OttohubHttpTransport {
  /// Sends a prepared HTTP request.
  Future<http.StreamedResponse> send(http.BaseRequest request);

  /// Releases transport resources.
  void close();
}

/// Default transport backed by `package:http`.
class PackageHttpTransport implements OttohubHttpTransport {
  /// Uses [client] for requests.
  PackageHttpTransport(this.client, {required this.closeClient});

  /// Underlying HTTP client.
  final http.Client client;

  /// Whether [close] should close the client.
  final bool closeClient;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      client.send(request);

  @override
  void close() {
    if (closeClient) client.close();
  }
}
