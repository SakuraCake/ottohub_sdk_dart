# ottohub_sdk_dart

Cross-platform Dart SDK for the OTTOhub website API and confirmed official Android API routes. It supports Dart VM, Flutter mobile and desktop, and Flutter Web. The API is observed from client applications and can change independently of this package.

## Install

Add `ottohub_sdk_dart: ^1.1.0` to the application's dependencies. The package uses `package:http` for HTTP, `web_socket_channel` for chat sockets, and generated JSON mappings for typed models.

## Initialize

Timeout and retry behavior must be explicitly configured. The default retry policy sends each request once.

```dart
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

final client = OttohubClient(
  options: OttohubOptions(
    requestTimeout: const Duration(seconds: 20),
    retryPolicy: const RetryPolicy.none(),
    jsonParsingMode: JsonParsingMode.strict,
  ),
);

final videos = await client.videos.listNew(limit: 10, type: 2);
for (final video in videos.data.items) {
  print('${video.id}: ${video.title}');
}

client.close();
```

The request timeout covers sending the request, reading its response, and configured retry delays. Transient HTTP statuses and recognized `package:http` client failures can be retried according to the configured policy. `Retry-After` delta-seconds are honored for retryable responses. Unexpected local errors are surfaced without retrying. The retry policy sets total attempts, transient HTTP status codes, backoff, and whether non-idempotent methods may be retried. Write retries are disabled unless `retryUnsafeRequests` is explicitly enabled. The SDK does not persist credentials. Assign `client.token` or `client.chatToken` after obtaining them, and store them in the application if persistence is needed.

## Multiple accounts

Each OttohubClient holds one main-site token, one chat token, and one independent live-platform token. Create one client per concurrently active account to keep credentials and caches isolated. Store tokens using the application secure-storage facilities and close each client when its account session ends. Close that account active chat connections as well. Each client owns its default HTTP transport, so give each account its own client instead of sharing one client-owned transport.

```dart
OttohubClient createAccountClient(String token) => OttohubClient(
  options: OttohubOptions(
    requestTimeout: const Duration(seconds: 20),
    retryPolicy: const RetryPolicy.none(),
  ),
  token: token,
);

final firstAccount = createAccountClient(firstSavedToken);
final secondAccount = createAccountClient(secondSavedToken);
```



`OttohubOptions.jsonParsingMode` controls JSON validation. It defaults to `JsonParsingMode.lenient`, which converts common scalar mismatches such as numeric IDs and skips non-object list entries. Set it to `JsonParsingMode.strict` to reject mismatched typed fields, missing or incorrectly shaped lists, malformed list entries, pagination metadata, and total counts with `OttohubFormatException`.

Known fields on typed models use generated `json_serializable` mappings. Models also retain unrecognized response fields in `ApiObject.json` and `toJson()`.

## Markdown text

Text fields are returned with their original Markdown source. Models expose markdownContent, markdownIntro, or markdownDescription for common content fields. ApiObject.markdown(field_name) wraps any string field, including fields added by the server after this SDK version. MarkdownText preserves that source for your application Markdown renderer.

```dart
final post = response.data.items.first;
final markdownSource = post.markdownContent?.source;
final anyMarkdownSource = response.data.items.first.markdown('summary')?.source;
```

For Flutter, pass the source to the Markdown widget used by the application.

## Pagination and infinite loading

Paged service methods accept `offset` and `limit`. `ApiPager` accumulates those pages and exposes immutable `items`, `hasMore`, initial/loading-more states, and `error`. It supports refresh, retry, concurrent-call coalescing, optional stable-key deduplication, custom end detection, and threshold-based `loadIfNeeded()`. Call `dispose()` when its owning view or search is removed. Disposal invalidates in-flight results and prevents later loads. The underlying request can continue because cancellation is loader-dependent. A failed request updates `error` and rethrows to the awaiting caller.

```dart
final videoPager = ApiPager<Video>(
  pageSize: 20,
  loader: ({required offset, required limit}) async {
    final response = await client.videos.listNew(
      offset: offset,
      limit: limit,
    );
    return response.data;
  },
  onChanged: () => setState(() {}),
);

await videoPager.loadNextPage();
// Call again when the user scrolls near the end.
await videoPager.loadNextPage();
// Pull-to-refresh can start over from the first page.
await videoPager.refresh();
```

Common feeds also have service factories, for example `client.videos.newPager()`, `client.blogs.latestPager()`, `client.seiga.latestPager()`, `client.auth.searchUsersPager(searchTerm: ...)`, and `client.channels.listPager()`. The channel factory uses `ApiPageNumberPager` for its one-based `page`/`limit` contract. `ApiCursorPager` handles endpoints that provide cursors. For chat history, `roomMessagesPager` requires a cursor extractor because message ordering and cursor fields must come from the response contract used by the application.

Set `preloadThreshold` and call `loadIfNeeded(remainingItems: ...)` from a scroll listener to trigger loading ahead of the end. The package exposes generic callbacks and state, leaving Flutter widget/controller choices to the application. Adjacent capabilities that can complement pagination as service contracts mature include request cancellation, response caching, and batch operations. Upload flows already provide a reusable higher-level workflow.

## API coverage

Typed services are available as `auth`, `videos`, `blogs`, `posts`, `channels`, `following`, `comments`, `seiga`, `media`, `uploads`, `moderation`, `messages`, `chat`, `system`, `collections`, and `otooLive`. Models preserve unrecognized server fields through `ApiObject.json`. Responses expose typed `data` and the original response envelope through `ApiResponse.raw`.

The SDK includes website account, video, blog, channel, following/block, comments/danmaku, media, moderation, messaging, slideshow, and chat APIs. Mobile routes are included where the survey confirmed their read behavior, including typed post feeds, video feed, and seiga discovery. The `client.otooLive` extension covers `otoo.live`, a third-party live platform recognized by OTTOhub. It is independently operated, is not an OTTOhub official platform, and has a separate login and token. `client.live` remains as a compatibility alias. Unknown response fields remain available through `ApiObject.json`. Use `client.raw.request` with `host: ApiHost.live` for additional live-platform routes.

```dart
final login = await client.otooLive.login(
  uidOrEmail: 'user@example.test',
  password: 'password',
);
final rooms = await client.otooLive.listRooms();
final account = await client.otooLive.currentAccount();
```

The live platform currently requires a UID or email and password for its own login. A main-site token cannot be exchanged for a live-platform session through any confirmed API. Persist the live platform separate token with the application secure-storage facilities. Pass it to resumeSession, or provide it as liveToken when creating OttohubClient and call restoreSession(). A rejected HTTP 401 clears the in-memory token only when the failed validation belongs to the current live-platform session. Transient failures preserve the token for retry. clearSession() only clears this client in-memory token because a live-platform server-side logout endpoint has not been confirmed.

```dart
final account = await client.otooLive.resumeSession(savedLiveToken);
// After the user signs out, remove the persisted token in the application.
client.otooLive.clearSession();
```

Use the explicit main-site password login method when a password login is needed. To validate a token loaded from application storage, assign it during OttohubClient construction and call restoreSession(). A rejected HTTP 401 clears the in-memory token only when the failed validation belongs to the current session. Transient failures preserve it for retry. Changing the main-site token clears the derived chat token and response cache. Close active OttohubChatConnection instances before switching accounts because WebSocket connection lifetime remains with the caller.

Use `client.chat.exchangeToken()` to exchange the main-site token, then call chat REST methods or `client.chat.connect(room)`. Chat HTTP uses the chat token as a Bearer token. `OttohubChatConnection` exposes incoming frames, JSON sending, and close operations.

```dart
final result = await client.raw.request(
  method: 'GET',
  path: '/api/example',
  query: {'page': 1},
);
```

HTTP, API, JSON-shape, timeout, cancellation, and oversized-response failures use OttohubException subtypes. maxResponseBytes defaults to 32 MiB and can be lowered or raised in OttohubOptions. The limit is enforced while reading API and presigned-upload responses. OttohubApiException includes HTTP status, API error code when available, and decoded response data. Configure errorLogger to synchronously record sanitized failure events and errorHandler to run asynchronous application handling before the exception is rethrown. Both receive OttohubErrorEvent, which redacts credential-like query parameters and avoids copying response bodies into logs. Exceptions thrown by either callback are isolated from the original request failure.

```dart
final client = OttohubClient(
  options: OttohubOptions(
    requestTimeout: const Duration(seconds: 20),
    retryPolicy: const RetryPolicy.none(),
    errorLogger: (event) => appLogger.warning(
      '${event.method} ${event.uri} failed with ${event.errorType}',
    ),
    errorHandler: (event) async {
      await telemetry.record(event);
    },
  ),
);
```

Set responseCache to enable bounded GET response caching. MemoryOttohubResponseCache requires an explicit maximum age, entry count, and byte budget. The effective lifetime is capped by Cache-Control max-age, Age, and Expires. Responses marked no-store are skipped. Responses marked no-cache, or responses with ETag or Last-Modified validators that have expired, are retained as stale entries and validated before reuse. Conditional requests use ETag and Last-Modified, and a 304 Not Modified response reuses the cached body. Credential-bearing and presigned-URL requests are not cached. Mutating requests and account changes invalidate the cache, including requests that later fail or time out. Use one cache instance per client. Custom caches can implement OttohubValidatingResponseCache to support stale-entry validation. Pass an OttohubCancellationToken to raw requests or use client.withCancellationToken(token, operation) to cancel typed service calls in that operation.

## HTTP customization

The default transport uses `package:http`. Pass an `http.Client` to customize its behavior, or implement `OttohubHttpTransport` and pass it as `httpTransport`. This transport boundary can adapt Dio, a proxy-aware client, or a test transport without changing service code. Do not pass both options. `OttohubClient.close()` closes the default client it created and any supplied `OttohubHttpTransport`. A supplied `http.Client` remains caller-owned and must be closed by its creator.

An adapter implements `send(http.BaseRequest)` by forwarding the request body, headers, and URI to the selected client and returns an `http.StreamedResponse`. Implement `close()` to release resources owned by the adapter. A Dio adapter can translate between Dio's request/response streams and these `package:http` types without adding Dio to this package's dependencies. Import `package:http/http.dart` as `http` in a custom transport implementation. WebSocket setup is separately customizable through `webSocketConnector`.

## Uploads and chat

`client.uploads` exposes presigned URL requests, multipart completion, media submission, and `putPresigned`/`putPresignedBytes` for streaming or in-memory transfers. The storage URL and required headers come from the API response. The SDK does not infer signing fields or log the signed URL.

Single-part requests return `PresignedUpload`, and multipart requests return `MultipartPresignedUpload` with typed part numbers and URLs. Collection names are exposed as `ApiPage<String>`. Use `videoItems()` or `blogItems()` to get typed collection records. `client.messages.conversations()`, `commentReplies()`, and `mentions()` decode their observed response list keys and pagination totals. `client.chat.roomHistory()` includes both typed messages and pinned-announcement metadata.


## Migration from 1.0.0

Version 1.1.0 removes `MarkdownText.toHtml()`. Read `MarkdownText.source` and render it with the application's Markdown renderer. `MemoryOttohubResponseCache` now requires `maxAge`, `maxEntries`, and `maxBytes` when constructed. This release treats the unused 1.0.0 as a transition release. Future minor and patch releases follow SemVer compatibility guarantees.

## Version numbers

This project follows Semantic Versioning. Major releases can include breaking API changes, minor releases add backward-compatible functionality, and patch releases contain backward-compatible fixes.

## Validation

When a verified endpoint response changes, update API_SURVEY.md with the observation and its verification context, then add or update a regression test for the affected model or service mapping. Run build_runner after changing annotated model fields. Then run dart analyze and dart test from the package directory. GitHub Actions runs formatting, generation consistency, analysis, tests, a Dart-to-JavaScript web compilation check, and a package publish dry run for pull requests and release tags. The API survey is in API_SURVEY.md.

This package is distributed under the MIT License.

## Runtime dependencies

The runtime dependencies are crypto for SHA-256 cache-key fingerprints, http for cross-platform HTTP transport, json_annotation for generated model serialization, and web_socket_channel for chat connections. Development dependencies are build_runner, flutter_lints, json_serializable, and test. markdown is intentionally not a dependency. Markdown is returned as source text for rendering by the application.
