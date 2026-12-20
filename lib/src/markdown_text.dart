/// A Markdown source string returned by OTTOhub.
///
/// Render [source] with the application's Markdown renderer.
class MarkdownText {
  /// Creates Markdown content from its original source.
  const MarkdownText(this.source);

  /// Original Markdown source returned by the API.
  final String source;

  /// Returns the Markdown [source].
  @override
  String toString() => source;
}
