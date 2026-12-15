import 'package:ottohub_dart_api/ottohub_dart_api.dart';
import 'package:test/test.dart';

void main() {
  group('ApiObject', () {
    test('reads numeric values and numeric strings consistently', () {
      final model = ApiObject({
        'integer': 12,
        'numeric_string': '13',
        'decimal': 1.5,
        'decimal_string': '2.75',
      });

      expect(model.integer('integer'), 12);
      expect(model.integer('numeric_string'), 13);
      expect(model.number('decimal'), 1.5);
      expect(model.number('decimal_string'), 2.75);
      expect(model.decimal('decimal_string'), 2.75);
    });

    test('returns null for missing or invalid numeric fields', () {
      final model = ApiObject({
        'invalid_integer': '12x',
        'invalid_number': 'x',
      });

      expect(model.integer('missing'), isNull);
      expect(model.integer('invalid_integer'), isNull);
      expect(model.number('invalid_number'), isNull);
    });

    test('strict parsing rejects mismatched declared fields', () {
      expect(
        () => Seiga({'sid': '42'}, parsingMode: JsonParsingMode.strict),
        throwsA(isA<FormatException>()),
      );
    });

    test('lenient parsing converts known numeric strings', () {
      final seiga = Seiga({'sid': '42', 'page_count': '3'});

      expect(seiga.id, 42);
      expect(seiga.pageCount, 3);
    });

    test('preserves unknown fields while interpreting boolean encodings', () {
      final model = ApiObject({
        'enabled': 'TRUE',
        'disabled': 0,
        'future_field': {'value': 1},
      });

      expect(model.boolean('enabled'), isTrue);
      expect(model.boolean('disabled'), isFalse);
      expect(model['future_field'], {'value': 1});
      expect(model.toJson()['future_field'], {'value': 1});
    });
  });

  test('shared numeric readers handle nullable and invalid values', () {
    expect(readApiInt(4.8), 4);
    expect(readApiInt('21'), 21);
    expect(readApiInt('unknown'), isNull);
    expect(readApiNum('3.25'), 3.25);
    expect(readApiNum(null), isNull);
  });
}
