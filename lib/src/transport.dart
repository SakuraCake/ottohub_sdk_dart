import 'package:http/http.dart' as http;

/// HTTP transport contract used by the SDK.
///
/// An instance configured through `OttohubOptions.httpTransport` is closed by
/// its `OttohubClient`. Give each client a dedicated transport unless
/// the implementation supports shared use after [close].
abstract interface class OttohubHttpTransport {
  /// Sends a prepared HTTP request and returns the streamed response.
  ///
  /// Preserve abort support from abortable requests when the underlying
  /// transport can cancel network I/O.
  Future<http.StreamedResponse> send(http.BaseRequest request);

  /// Releases transport resources.
  void close();
}

/// Default transport backed by `package:http`.
class PackageHttpTransport implements OttohubHttpTransport {
  /// Uses [client] for requests and closes it on [close] if [closeClient] is
  /// true.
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
