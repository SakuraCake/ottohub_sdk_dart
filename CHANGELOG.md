# 1.3.0

* Add typed following auto-replies and validate the website's message format in following.setAutoReply.
* Decode video staff invitations as typed records and support reply and mention filters.

# 1.2.2

* Fix danmaku submission by encoding the mode, RGB color, font size and renderer in the API's wire format. Decode bare danmaku lists as typed items.
* Include known danmaku error identifiers in SDK error events when the response omits a code.

# 1.2.1

* Document the public services, models, pagination, and client lifecycle.
* Add runnable examples for the public video feed, offline pagination, and streaming image uploads.

# 1.2.0

* Add `MessageService.sendMessage` and `recallMessage`. Read system notices through conversation 0, use the supported inbox page size and accept both current and legacy message list keys.
* Add `following.activeUsers` and `following.timelineForUser`. Handle both `timeline_list` and `content_list` on the following timeline.
* Add `UserLevel` and `ApiObject.userLevel` for experience tiers. Decoded responses hide the exact 吉吉国民 title by default. Set `OttohubOptions.ignoreDefaultHonour` to `false` to retain it. Raw payloads and outgoing edits are unchanged.
* Add `uploads.uploadImage` for cancellable multipart uploads without automatic replay. Deprecate `requestImageUpload` in favor of the streaming API.
* Add `OttohubOptions.uploadTimeout` for multipart and presigned transfers. It defaults to `requestTimeout`.
* Accept both a single video draft and the legacy `draft_list` response.

# 1.1.0

* Breaking change: remove `MarkdownText.toHtml()`. Use `MarkdownText.source` with an application Markdown renderer.
* Bound API and presigned-upload response reads with a configurable 32 MiB default limit.
* Breaking change: require `maxAge`, `maxEntries`, and `maxBytes` when constructing `MemoryOttohubResponseCache`.
* Hash cache keys, skip credential-bearing and presigned requests, and prevent invalidated in-flight requests from repopulating the cache.
* Reuse immutable accumulated-item snapshots in offset and cursor pagers.
* Replace raw transport exception text with credential-safe HTTP and upload failure messages.
* Clear rejected session tokens only when the failed validation belongs to the current session generation.
* Honor HTTP freshness headers and revalidate stale responses with ETag or Last-Modified.

* Add `client.otooLive` and `OtooLiveService` names, keeping `client.live` and `LiveService` as compatibility aliases.
* Add saved-token session restoration and local session clearing for the third-party live platform.
* Add explicit `loginWithPassword` methods while retaining existing `login` methods.
* Clear derived chat credentials and response caches when the main-site account token changes.
* Clarify that `otoo.live` is an OTTOhub-recognized third-party platform with independent authentication.

## 1.0.0

* Publish the package as `ottohub_sdk_dart` with a stable 1.0.0 API.
* Add the separate `otoo.live` service with login, account state, live rooms, playback lines, and site settings.
* Add independent live-site base URI and in-memory bearer-token handling.
* Add generated live response models and document the verified live-site API contract.
* Add first-class Markdown source and cross-platform HTML conversion for API text fields.
* Expand generated response models for mobile posts, profile data, media files, channel records, and download metadata.
* Add typed profile, channel-section, and media update request models.
* Add code-generated mappings for documented post-feed fields.
* Centralize integer and numeric-string parsing for model fields and pagination metadata.
* Add generated mappings for typed models while preserving unknown response fields.
* Add configurable strict and lenient validation for paged response JSON shapes.
* Add `ApiPager` for accumulated offset-based pagination, refresh, and infinite loading.
* Cover confirmed top-level collection responses without a `data` envelope.
* Decode collection names as strings and expose typed video and blog collection items.
* Match conversation, notification, chat-history, block-list, presigned-upload, and moderation-log response keys and fields.
* Add typed chat history metadata, notification entries, multipart upload parts, and moderation responses.
* Replace the starter license placeholder with the MIT License.

## 0.0.1

* Replace the starter template with a cross-platform OTTOhub Dart SDK.
* Add typed services, models, unified exceptions, configurable retries, HTTP transport injection, chat, and presigned uploads.
* Include package tests for request mapping, errors, and retry behavior.
