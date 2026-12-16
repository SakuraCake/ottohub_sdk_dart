import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  group('MarkdownText', () {
    test('preserves Markdown source without rendering it', () {
      const text = MarkdownText('**bold**\n\n~~removed~~');

      expect(text.source, '**bold**\n\n~~removed~~');
      expect(text.toString(), text.source);
    });

    test('ApiObject exposes arbitrary text fields as Markdown', () {
      final item = ApiObject({'description': '**formatted**'});

      expect(item.markdown('description')?.source, '**formatted**');
      expect(item.markdown('missing'), isNull);
    });
  });
}
