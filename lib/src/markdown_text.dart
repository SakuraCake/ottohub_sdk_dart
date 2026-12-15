import 'package:markdown/markdown.dart' as markdown;

/// A Markdown source string returned by OTTOhub.
///
/// The source remains available through [source]. [toHtml] converts the
/// source to HTML using common formatting extensions while escaping inline
/// HTML. Applications that insert the result into a browser DOM should still
/// apply their HTML sanitization policy.
class MarkdownText {
  /// Creates Markdown content from its original source.
  const MarkdownText(this.source);

  /// Original Markdown source returned by the API.
  final String source;

  /// Converts this source to HTML using the SDK's Markdown extension set.
  String toHtml({bool inlineOnly = false}) => markdown.markdownToHtml(
    source,
    extensionSet: _extensionSet,
    inlineOnly: inlineOnly,
    encodeHtml: true,
    withDefaultBlockSyntaxes: false,
  );

  static final markdown.ExtensionSet _extensionSet = markdown.ExtensionSet(
    const [
      markdown.EmptyBlockSyntax(),
      markdown.SetextHeaderSyntax(),
      markdown.HeaderSyntax(),
      markdown.FencedCodeBlockSyntax(),
      markdown.CodeBlockSyntax(),
      markdown.BlockquoteSyntax(),
      markdown.HorizontalRuleSyntax(),
      markdown.UnorderedListSyntax(),
      markdown.OrderedListSyntax(),
      markdown.LinkReferenceDefinitionSyntax(),
      markdown.TableSyntax(),
      markdown.UnorderedListWithCheckboxSyntax(),
      markdown.OrderedListWithCheckboxSyntax(),
      markdown.ParagraphSyntax(),
    ],
    [markdown.StrikethroughSyntax(), markdown.AutolinkExtensionSyntax()],
  );

  @override
  String toString() => source;
}
