# ottohub_sdk_dart

Cross-platform Dart SDK for the OTTOhub website API and confirmed official Android API routes. Supports Dart VM, Flutter mobile and desktop, and Flutter Web. The API may change independently of this package.

## Install

```yaml
dependencies:
  ottohub_sdk_dart: ^1.3.0
```

## Quick start

Set a request timeout and retry policy when creating a client. This example reads the public video feed without credentials.

```dart
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

Future<void> main() async {
  final client = OttohubClient(
    options: OttohubOptions(
      requestTimeout: const Duration(seconds: 20),
      retryPolicy: const RetryPolicy.none(),
    ),
  );

  try {
    final response = await client.videos.listNew(limit: 10, type: 2);
    for (final video in response.data.items) {
      print('${video.id}: ${video.title}');
    }
  } finally {
    client.close();
  }
}
```

Run the examples from the repository root after `dart pub get`.

| Example | Command | Requirements |
| --- | --- | --- |
| [Read the public video feed](https://github.com/SakuraCake/ottohub_sdk_dart/blob/main/example/example.dart) | `dart run example/example.dart` | Network access |
| [Load successive pages using a mocked HTTP client](https://github.com/SakuraCake/ottohub_sdk_dart/blob/main/example/pagination.dart) | `dart run example/pagination.dart` | Runs offline |
| [Stream a local image to OTTOhub](https://github.com/SakuraCake/ottohub_sdk_dart/blob/main/example/upload_image.dart) | `dart run example/upload_image.dart path/to/image.png` | Set `OTTOHUB_TOKEN` in the environment to a valid main-site token |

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
- Configure new-follower messages with `following.setAutoReply(enabled: true, message: 'Welcome!')`. Set `enabled` to false to keep a disabled reply or call `following.deleteAutoReply()` to remove it.
- Filter `messages.commentReplies` and `messages.mentions` by read status or content type. Read staff invitations with `videos.staffInvites`.
- Stream JPEG, PNG, GIF or WebP images with `uploads.uploadImage`. Set `OttohubOptions.uploadTimeout` to give uploads a separate time budget.
- Read `ApiObject.userLevel` when experience is available. Set `OttohubOptions.ignoreDefaultHonour` to `false` to keep the default 吉吉国民 title in decoded data.
- Markdown fields are returned as source text for rendering in your application.

Observed routes and response formats are documented in the [API survey](https://github.com/SakuraCake/ottohub_sdk_dart/blob/main/API_SURVEY.md).

## Pagination

Call `loadNextPage()` for the initial load and read the accumulated records from `items`. Call `loadIfNeeded(remainingItems: ...)` from the view as it approaches the end, and call `refresh()` to reload from the first page. Dispose the pager when the view closes. If a load fails, the future throws and the failure is also available through `error`. Use `retry()` to retry that page.

Use `client.videos.newPager()` for offset-based video feeds, `client.channels.listPager()` for the one-based channel listing, or `client.chat.roomMessagesPager(...)` for cursor-based chat history.

## Sessions and chat

The SDK keeps credentials in memory. Persist them in your application's secure storage. Use one `OttohubClient` per concurrently active account, and close each client when its session ends. Main-site and chat credentials are separate, and changing the main-site token clears the derived chat token and response cache.

`client.auth.loginWithPassword(uidOrEmail: ..., password: ...)` sets the main-site token on success. To restore a saved session, assign the stored value to `client.token` and call `client.auth.restoreSession()` to validate it and fetch the profile. An HTTP 401 clears the rejected in-memory token and throws an `OttohubApiException`.

`client.chat.exchangeToken()` obtains chat credentials. Use `client.chat.connect(room)` for a WebSocket connection and close the returned connection when finished.

`client.otooLive` supports the separately operated `otoo.live` platform, which is recognized by OTTOhub but is not an official OTTOhub platform. It has independent authentication. A main-site session cannot be used to sign in. `client.live` remains as a compatibility alias.

## SemVer and license

This package follows Semantic Versioning. Minor and patch releases preserve compatibility. Breaking API changes require a major release.

Distributed under the MIT License.
