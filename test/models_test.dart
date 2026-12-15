import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  test('parses generated mobile post fields and Markdown content', () {
    final post = Post({
      'bid': 'post-1',
      'uid': 42,
      'title': 'A post',
      'content': '**hello**',
      'like_count': '3',
      'favorite_count': 2,
      'view_count': 9,
      'comment_count': 1,
      'attached_vid': 8,
      'forward_bid': 'post-0',
    });

    expect(post.id, 'post-1');
    expect(post.userId, '42');
    expect(post.likeCount, 3);
    expect(post.attachedVideoId, '8');
    expect(post.markdownContent?.toHtml(), contains('<strong>hello</strong>'));
    expect(post.toJson()['content'], '**hello**');
  });

  test('serializes typed Markdown write requests as source text', () {
    const profile = ProfileUpdateRequest(
      intro: MarkdownText('**about me**'),
      username: 'otto',
    );
    const section = ChannelSectionRequest(
      name: 'Rules',
      description: MarkdownText('- Be kind'),
    );
    const media = MediaUpdateRequest(
      title: 'Media',
      intro: MarkdownText('Description'),
    );

    expect(profile.toJson(), {'username': 'otto', 'intro': '**about me**'});
    expect(section.toJson(), {
      'section_name': 'Rules',
      'description': '- Be kind',
    });
    expect(media.toJson(), {'title': 'Media', 'intro': 'Description'});
  });

  test('parses channel section and member records with Markdown text', () {
    final section = ChannelSection({
      'section_id': 7,
      'section_name': 'News',
      'description': '**Updates**',
      'sort_order': '2',
    });
    final member = ChannelMember({
      'uid': 9,
      'username': 'otto',
      'role': 'member',
      'status': 'active',
    });

    expect(section.id, '7');
    expect(section.sortOrder, 2);
    expect(section.markdownDescription?.toHtml(), contains('<strong>'));
    expect(member.userId, '9');
    expect(member.role, 'member');
  });

  test('parses media directory files as typed records', () {
    final listing = MediaDirectoryListing({
      'object_key': 'favorite',
      'files': [
        {
          'media_id': 12,
          'name': 'Archive',
          'extension': 'zip',
          'file_size': '128',
        },
      ],
    });

    expect(listing.files?.single.mediaId, '12');
    expect(listing.files?.single.fileSize, 128);
  });

  test('parses observed profile and download-center fields', () {
    final profile = Profile({
      'uid': 'u1',
      'username': 'otto',
      'intro': '**hello**',
      'experience': '8',
      'is_admin': 1,
      'is_audit': 0,
      'show_seiga_gore': true,
      'allow_password_login': false,
    });
    final downloads = DownloadMetadata({
      'android': {
        'version': '3.0.4',
        'url': 'https://example.test/app.apk',
        'size': '1200',
        'forceMinVersion': '2.0.0',
        'changelog': '**Updates**',
      },
    });

    expect(profile.experience, 8);
    expect(profile.isAdmin, isTrue);
    expect(profile.isAuditor, isFalse);
    expect(profile.markdownIntro?.toHtml(), contains('<strong>hello</strong>'));
    expect(downloads.android?.version, '3.0.4');
    expect(downloads.android?.size, 1200);
    expect(
      downloads.android?.markdownChangelog?.toHtml(),
      contains('<strong>'),
    );
  });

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
      expect(
        () => ChatMessage({'id': '42'}, parsingMode: JsonParsingMode.strict),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => PresignedUpload({'url': 42}, parsingMode: JsonParsingMode.strict),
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
