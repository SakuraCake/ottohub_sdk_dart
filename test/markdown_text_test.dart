import 'package:ottohub_dart_api/ottohub_dart_api.dart';
import 'package:test/test.dart';

void main() {
  group('MarkdownText', () {
    test('renders common Markdown without changing its source', () {
      const text = MarkdownText('**bold**\n\n~~removed~~');

      expect(text.source, '**bold**\n\n~~removed~~');
      expect(text.toHtml(), contains('<strong>bold</strong>'));
      expect(text.toHtml(), contains('<del>removed</del>'));
    });

    test('escapes inline HTML while retaining Markdown formatting', () {
      const text = MarkdownText('<script>alert(1)</script> **safe**');

      final html = text.toHtml();
      expect(html, contains('&lt;script&gt;'));
      expect(html, contains('<strong>safe</strong>'));
    });

    test('ApiObject exposes arbitrary text fields as Markdown', () {
      final item = ApiObject({'description': '**formatted**'});

      expect(item.markdown('description')?.toHtml(), contains('<strong>'));
      expect(item.markdown('missing'), isNull);
    });
  });
}
