# ottohub_sdk_dart

Cross-platform Dart SDK for the OTTOhub website API and confirmed official Android API routes. Supports Dart VM, Flutter mobile and desktop, and Flutter Web. The API may change independently of this package.

## Install

```yaml
dependencies:
  ottohub_sdk_dart: ^1.2.0
```

## Quick start

Timeout and retry policy are required. This example sends each request once and enables strict response parsing.

```dart
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

final client = OttohubClient(
  options: OttohubOptions(
    requestTimeout: const Duration(seconds: 20),
    retryPolicy: const RetryPolicy.none(),
    jsonParsingMode: JsonParsingMode.strict,
  ),
);

final response = await client.videos.listNew(limit: 10, type: 2);
for (final video in response.data.items) {
  print('${video.id}: ${video.title}');
}

client.close();
```

## Features

- Typed services for accounts, videos, blogs, posts, channels, comments, media, collections, messages, chat, moderation, uploads, and more.
- Generated JSON models with lenient or strict parsing. Unknown response fields remain accessible through `ApiObject.json`.
- Offset, page-number, and cursor pagination, including `ApiPager` for refresh and infinite loading.
- Configurable retry, response-size limits, cancellation, error logging, and error handling.
- Optional bounded GET caching with freshness validation. Configure `MemoryOttohubResponseCache` limits explicitly.
- Presigned uploads from bytes or streams, plus multipart upload flows.
- Default `package:http` transport with an adapter interface for Dio and custom transports.
- Read mixed timelines with `following.timeline` or `following.timelineForUser`, and list active creators with `following.activeUsers`.
- Send and recall private messages with `messages.sendMessage` and `messages.recallMessage`. Read system notices with `messages.systemMessages`.
- Stream JPEG, PNG, GIF or WebP images with `uploads.uploadImage`. Set `OttohubOptions.uploadTimeout` to give uploads a separate time budget.
- Read `ApiObject.userLevel` when experience is available. Set `OttohubOptions.ignoreDefaultHonour` to `false` to keep the default 吉吉国民 title in decoded data.
- Markdown fields are returned as source text for rendering in your application.

See the [API survey](API_SURVEY.md) for observed routes and response formats.

## Sessions and chat

The SDK keeps credentials in memory. Persist them in your application's secure storage. Use one `OttohubClient` per concurrently active account, and close each client when its session ends. Main-site and chat credentials are separate, and changing the main-site token clears the derived chat token and response cache.

`client.chat.exchangeToken()` obtains chat credentials. Use `client.chat.connect(room)` for a WebSocket connection and close the returned connection when finished.

`client.otooLive` supports the separately operated `otoo.live` platform, which is recognized by OTTOhub but is not an official OTTOhub platform. It has independent authentication. A main-site session cannot be used to sign in. `client.live` remains as a compatibility alias.

## SemVer and license

This package follows Semantic Versioning. Minor and patch releases preserve compatibility. Breaking API changes require a major release.

Distributed under the MIT License.
