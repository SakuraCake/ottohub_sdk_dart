# OTTOhub API 调查

调查日期：2026-12-15（Asia/Shanghai）

### 2026-12-27 消息与自动回复复核

本次对照[主站](https://www.ottohub.cn/)加载的 index-BZ8SJwhI.js、MessageView-CfO6eXgM.js、SettingsFollowingView-D1SF5AyJ.js 和 videoStaffApi-BM5KDgOf.js。以下为网页端调用记录，未用真实账号写入。

- 关注自动回复 GET、PUT、DELETE 返回 configured、enabled、message。PUT 提交 token、数字 enabled（0 或 1）和 message。官网允许停用时保留原文，启用时要求非空，最多 222 个 UTF-16 代码单元。DELETE 只提交 token。
- 评论通知支持 kind、content_type、is_read，提及支持 context_type、content_type、is_read。两类均有单条和全部已读 PATCH。未观察到独立的获赞通知列表或计数。
- 会话列表、私信详情和审核日志只观察到 GET，无法确认读取是否影响服务端未读状态。旧版 SDK 的会话 PATCH 方法保留兼容，未找到官网调用依据。
- 参演邀请用 invite_list 和 total_count，条目含 id、vid、video_title、role、invited_at、owner_uid、owner_username 和 owner_avatar_url。

### 2026-12-18 消息接口复核

登录态只读实测：会话列表 `num=20`、`24` 返回 HTTP 400，`num=5`、`12` 成功；官网使用 12。会话详情 `GET /api/im/conversations/{uid}/messages` 支持每页 20 条，返回 `data.message_list`，条目包含 `msg_id`、`sender`、`receiver`、`sender_name`、`sender_avatar_url`、`receiver_name`、`receiver_avatar_url`、`content`、`time`、`is_read`。会话列表包含 UID 0；其详情 HTTP 200、样本发送方均为 0，SDK 将其作为系统通知会话。当前官网使用 `POST /api/im/messages` 发送消息，该路径的 GET 不可用。以下旧记录保留原调查时的观测。

## 范围与证据

调查对象是 OTTOhub 当前公开网页使用的 API，而不是服务器端源码或正式 OpenAPI/Swagger 规范。主站的部署版 JavaScript 资源中没有发现可供第三方客户端直接使用的 OpenAPI 文档。以下路径、请求方法和参数来自网页当前加载的 API 模块及调用点。页面会随发布更新，因此它们代表本次调查时观测到的客户端契约。

我从主站脚本入口和路由懒加载模块收集并检查了 137 个 JavaScript 文件，用于提取 `/api/...` 路径模板。静态 API 路径前缀交叉检查共识别出 22 个根路径，报告中均有对应 API 家族条目。2026-12-15 复核官网初始 HTML 时，其中有 10 个不同的 JavaScript `src`/`href` 资源引用。主入口与 21 个 API 模块 bundle 的规范化内容和已收集版本一致，比较时忽略了行尾格式差异。使用表单替换输入后，在隔离浏览器会话成功登录，并通过站点页面验证了部分认证态只读接口。只记录方法、路径、状态码和字段结构，没有保存 token 或个人数据值。没有提交发帖、评论、点赞、收藏、删除、审核或上传等内容变更操作。

对 API 主机的文档发现检查中，`GET /`、`/robots.txt`、`/openapi.json`、`/swagger.json`、`/api/openapi.json` 与 `/api/docs` 均返回 HTTP 404。该检查不能排除其他未公开或需认证的文档位置。

## 服务主机

| 主机 | 用途 | 认证形式 |
| --- | --- | --- |
| `https://api.ottohub.cn` | 主站账号、视频、动态、用户、频道、评论、素材、创作、通知和管理功能 | 前端通常把 `token` 放在查询参数或 JSON 请求体。不要把它误认为统一 Bearer Token |
| `https://api-chat.ottohub.cn` | 聊天室 HTTP API 与 WebSocket | HTTP 使用 `Authorization: Bearer <chat_token>`。WebSocket 使用 `/ws?room=...&token=...` |
| `https://seiga.ottohub.cn` | 静画区网页 | 前端在该主机展示静画页面。API 请求仍通过主 API `https://api.ottohub.cn/api/seiga/...`，token 放查询参数 |
| `https://download.ottohub.cn` | 下载中心与移动端版本信息 | APK 引用 `/api/data`、`/api/legal`。`GET /api/data` 匿名实测返回平台版本、下载链接、强制升级版本、更新日志和法律文件 URL 的分组 JSON |

上传流程会再向预签名地址发送文件数据，存储域名由接口响应返回，不固定为 `api.ottohub.cn`。

## 通用协议

- 主 API 的 JSON 响应常见外层为 `status` 和 `data`。错误响应常见 `status: "error"` 与 `message`。也有接口在顶层直接返回字段，客户端应兼容两种形式。
- 主 API 的默认分页字段常见 `offset`、`num`。频道列表使用 `page`、`limit`。聊天历史使用 `limit`、`before_id`。
- GET 查询参数由前端 URL helper 编码。写请求通常带 `Content-Type: application/json`，并将 token 与业务字段放入 JSON body。
- token 可能因接口而放在 URL 查询串或 body。请求 URI 和日志都可能因此暴露凭据，第三方客户端应避免记录完整 URL。
- 前端会识别 HTTP 400、401、403、404、405、408、429、500、502、503、504、524，并处理 `too_many_request`。限流阈值和各接口的严格类型约束没有公开文档。

## otoo.live 第三方直播平台扩展

调查日期：2026-12-15（Asia/Shanghai）。据项目维护者说明，`otoo.live` 是由 OTTOhub 认可的第三方直播平台，并非 OTTOhub 官方平台。该站 API 使用独立的 `https://otoo.live` 主机，与 `api.ottohub.cn` 的 token 分开管理。

| 方法 | 路径 | 已确认的请求与响应 |
| --- | --- | --- |
| POST | `/api/auth/login` | JSON `uid_email`, `pw`。本次登录验证返回 HTTP 200，响应顶层含 `status`, `session_token`, `user` |
| GET | `/api/auth/me` | 携带 `Authorization: Bearer <session_token>` 返回 HTTP 200。顶层含 `status`, `user`, `room`, `live_state` 及用户偏好字段 |
| GET | `/api/live/list` | 匿名返回 HTTP 200，顶层含 `status`, `list`。列表项含房间、主播、直播状态、播放流与标签字段，本次返回 25 项且没有分页元数据 |
| GET | `/api/live/play-lines` | 匿名返回 HTTP 200，顶层含 `status`, `lines`，线路项含 `name`, `base` |
| GET | `/api/site/settings` | 匿名返回 HTTP 200，顶层含 `status`, `settings`。设置包括公告、站点信息、直播申请开关与相关链接 |

登录只验证了认证请求和 `/api/auth/me`。已确认的流程需要该平台独立的 UID/邮箱和密码登录，调查中没有发现主站 token 换取直播站 token 的接口。工作室写操作、申请审核与管理员接口没有通过此账号验证。SDK 将其余路由保留给 `client.raw.request(host: ApiHost.live, ...)`，不据此推断权限或请求字段。

## 主站接口目录

下表列出部署版网页代码中观察到的接口家族。`GET`/`POST` 等方法按调用代码记录。标注“常见”的字段来自具体调用点，不能据此推断服务端拒绝其他字段。

### 登录、账号与个人资料

| 方法 | 路径 | 前端观察到的参数或用途 |
| --- | --- | --- |
| POST | `/api/auth/login` | JSON `uid_email`, `pw`。成功响应含 `uid`, `token` 及头像、封面、邮箱字段 |
| POST | `/api/auth/register` | 注册表单对象 |
| POST | `/api/auth/register/verification-code` | JSON `email` |
| POST | `/api/auth/password-reset` | 重置表单对象 |
| POST | `/api/auth/password-reset/verification-code` | JSON `email` |
| POST | `/api/auth/sign-in` | JSON `token`，用于将 token 登录态确认/登记 |
| GET | `/api/user/{uid}` | 用户资料 |
| GET | `/api/user/search` | 查询用户列表。调用使用 `search_term`, `offset`, `num` |
| GET | `/api/user/username-match` | `match`, `num`，用于用户名联想 |
| GET | `/api/profile` | `token`，获取当前用户资料 |
| PATCH | `/api/profile` | JSON `token` 加被修改的资料字段，可能返回 `new_token` |
| POST | `/api/profile/avatar` | 更换头像上传/资源字段 |
| POST | `/api/profile/cover-h` | 更换横版封面 |
| POST | `/api/profile/cover-v` | 更换竖版封面 |
| GET | `/api/profile/is-audit` | `token`，读取当前账号审核状态 |

### 视频

| 方法 | 路径 | 前端观察到的参数或用途 |
| --- | --- | --- |
| GET | `/api/video/new` | `offset`, `num`, `type`。页面用 `type=2` 取投稿视频、`type=1` 取转载视频 |
| GET | `/api/video/popular` | `time_limit`, 可选 `time_start`, `offset`, `num`, 可选 `token` |
| GET | `/api/video/recommend` | `offset`, `num`, `token`。未认证请求实测为 HTTP 401 |
| GET | `/api/video/random` | `num`，主页也向此路径传递随机排除集合参数 |
| GET | `/api/video/category/{type}` | 分类列表，主页调用传 `num` 和可选 token |
| GET | `/api/video/search` | `search_term`, `offset`, `num`，搜索筛选还会传排序、用户、类型等字段 |
| GET | `/api/video/{vid}` | 视频详情，可带 `token` 与 `no_history=1` |
| DELETE | `/api/video/{vid}` | 删除自己的视频，JSON `token` |
| GET | `/api/video/related/{vid}` | `offset`, `num` |
| GET | `/api/video/user/{uid}` | 用户投稿列表，`offset`, `num`, 可选 token 与排序字段 |
| POST | `/api/video/like/{vid}` | JSON `token` |
| POST | `/api/video/favorite/{vid}` | JSON `token` |
| GET | `/api/video/favorite-list` | `token`, `offset`, `num` |
| GET | `/api/video/history-list` | `token` |
| POST | `/api/video/history-delete` | JSON `token` 加 `vids` 或 `clear_all` |
| POST | `/api/video/watch-history` | JSON `token`, `vid`, `last_watch_second` |
| GET | `/api/video/manage-list` | `token`, `offset`, `num`，可带排序字段 |
| GET/POST/PUT/DELETE | `/api/video/draft` | 获取、创建、更新、删除视频草稿。写请求以 JSON body 传 `token` 与草稿字段 |
| POST | `/api/video/draft/publish` | 发布视频草稿 |
| GET | `/api/video/staff/{vid}` | 获取视频参演名单，可带 token |
| PUT | `/api/video/{vid}/staff` | JSON `token`, `staff` |
| PUT | `/api/video/staff/{inviteId}/accept` | JSON `token` |
| PUT | `/api/video/staff/{inviteId}/reject` | JSON `token` |
| PUT | `/api/video/staff/{inviteId}/reinvite` | JSON `token`，可带 `role` |
| GET | `/api/video/staff/invites` | `token`, `offset`, `num`，获取参演邀请列表 |

### 动态

| 方法 | 路径 | 前端观察到的参数或用途 |
| --- | --- | --- |
| GET | `/api/blog/latest` | `offset`, `num`，可选 token 与 `is_gore` |
| GET | `/api/blog/popular` | `time_limit`, 可选 `time_start`, `offset`, `num`, token 与年龄筛选 |
| GET | `/api/blog/recommend` | `offset`, `num`, 可选 token 与 `is_gore` |
| GET | `/api/blog/random` | `num`，可带 token 与 `is_gore` |
| GET | `/api/blog/search` | `search_term`, `offset`, `num`，还可带排序、用户与年龄筛选 |
| GET | `/api/blog/{bid}/detail` | 动态详情，可带 token |
| DELETE | `/api/blog/{bid}` | 删除自己的动态，JSON `token` |
| GET | `/api/blog/users/{uid}/blogs` | 用户动态列表，可带排序、token、`offset`, `num` |
| POST | `/api/blog/like/{bid}` | JSON `token` |
| POST | `/api/blog/favorite/{bid}` | JSON `token` |
| GET | `/api/blog/favorite-list` | `token`, `offset`, `num` |
| GET | `/api/blog/history-list` | `token` |
| POST | `/api/blog/history-delete` | JSON `token` 加 `bids` 或 `clear_all` |
| POST | `/api/blog/load` | `application/x-www-form-urlencoded` 表单中的 `token`，用于载入编辑内容 |
| POST | `/api/blog/save` | 保存动态草稿 |
| POST | `/api/blog/submit` | 提交动态 |
| GET | `/api/blog/manage-list` | `token`, `offset`, `num`，可带排序字段 |

### 频道、关注与屏蔽

| 方法 | 路径 | 前端观察到的参数或用途 |
| --- | --- | --- |
| GET | `/api/channel` | `page`, `limit`, `sort`, `order`, `keyword` |
| GET | `/api/channel/search` | `keyword`, `owner_uid`, `offset`, `num`，可选 token |
| GET | `/api/channel/{channelId}` | 频道详情 |
| GET | `/api/channel/{channelId}/sections` | 频道分区，可带 token |
| GET | `/api/channel/{channelId}/content` | 频道内容列表 |
| GET | `/api/channel/{channelId}/content/{type}/{contentId}` | 频道内容条目 |
| POST/DELETE | `/api/channel/{channelId}/members`, `/members/me` | 申请加入频道、退出频道 |
| GET | `/api/channel/{channelId}/members` | `page`, `limit`, `status`, 可选 `role`，频道成员列表 |
| GET | `/api/channel/{channelId}/members/pending` | 分页读取待审核加入申请 |
| PUT/DELETE | `/api/channel/{channelId}/members/{uid}`, `/members/{uid}/role` | 通过/拒绝/移除成员与修改角色，部分操作可带 `reason` 或 `verification_code` |
| POST/DELETE | `/api/channel/{channelId}/follow` | 关注/取消关注频道 |
| GET/POST/DELETE | `/api/channel/{channelId}/blacklist`, `/blacklist/{uid}` | 频道黑名单与原因 |
| GET/POST/PUT/DELETE | `/api/channel/{channelId}/sections`, `/sections/{sectionId}` | 频道分区管理，字段包括 `section_name`, `description`, `icon_url`, `sort_order` |
| GET/POST/DELETE/PUT | `/api/channel/{channelId}/notices`, `/notices/{id}`, `/notices/{id}/sort` | 频道公告管理 |
| GET/POST/DELETE/PUT | `/api/channel/{channelId}/pins`, `/pins/{type}/{contentId}`, `/pins/{type}/{contentId}/sort` | 频道内容置顶与排序 |
| PUT | `/api/channel/{channelId}` | 修改频道资料 |
| POST | `/api/channel/{channelId}/transfer_verification_code` | 申请频道转让验证码 |
| GET | `/api/channel/my/channels` | `token`, `page`, `limit` |
| GET | `/api/channel/following` | `token`, `page`, `limit` |
| POST | `/api/channel/create` | 创建频道 |
| GET | `/api/following/list/{uid}` | 关注列表，`offset`, `num`, 可选 token |
| GET | `/api/following/fans/{uid}` | 粉丝列表，`offset`, `num`, 可选 token |
| GET | `/api/following/active/{uid}` | 最近活跃的关注作者列表，`data.user_list`。`offset`, `num` |
| GET | `/api/following/timeline` | 关注流，`offset`, `num`, `token` |
| GET | `/api/following/timeline/{uid}` | 按作者筛选的混合时间线，`data.timeline_list`，`offset`, `num` |
| POST | `/api/following/follow/{uid}` | 关注状态变更 |
| GET | `/api/following/status/{uid}` | 关注状态 |
| GET/PUT/DELETE | `/api/following/auto_reply` | 获取、保存、删除关注自动回复配置。写入 JSON 含 `token` 与配置字段 |
| GET | `/api/block/status/{uid}` | 查询主站用户屏蔽状态，token 放查询参数 |
| POST | `/api/block` | 屏蔽用户，JSON `token`, `blocked_id`, `reason`, `reason_visible` |
| DELETE | `/api/block/{uid}` | 取消屏蔽用户，JSON `token` |

### 评论、弹幕与静画

| 方法 | 路径 | 前端观察到的参数或用途 |
| --- | --- | --- |
| GET/POST | `/api/comment/blogs/{bid}` | 动态评论列表/发表评论。GET 实测需要 `parent_bcid`，通常传 `0` 读取顶层评论，并传 `offset`, `num`；也支持 `cid_asc`, `include_pinned`, `token`。POST body 含 `token`, `parent_bcid`, `content` |
| POST/DELETE/PUT | `/api/comment/blog-comments/{commentId}/pin`, `/pin/sort` | 置顶、取消置顶、调整 `pin_order` |
| DELETE | `/api/comment/blog-comments/{commentId}` | 删除动态评论 |
| GET/POST | `/api/comment/videos/{vid}` | 视频评论列表/发表评论。GET 实测需要 `parent_vcid`，通常传 `0` 读取顶层评论；POST body 使用 `parent_vcid` |
| POST/DELETE/PUT | `/api/comment/video-comments/{commentId}/pin`, `/pin/sort` | 置顶、取消置顶、调整排序 |
| DELETE | `/api/comment/video-comments/{commentId}` | 删除视频评论 |
| GET | `/api/danmaku/{vid}` | 获取弹幕 |
| POST | `/api/danmaku` | JSON `token`, `vid`, `text`, `time`, `mode`, `color`, `font_size`, `render` |
| DELETE | `/api/danmaku/{danmakuId}` | JSON `token` |
| POST | `/api/moderation/danmakus/{id}/report` | JSON `token`, `reason` |
| GET | `/api/seiga/new` | `offset`, `num`, `is_gore`，请求发往主 API |
| GET | `/api/seiga/{sid}` | 静画详情与分页原图/预览图，可带 token |

### 合集、素材、上传与创作

| 方法 | 路径 | 前端观察到的参数或用途 |
| --- | --- | --- |
| GET | `/api/collection/videos/collections`, `/api/collection/blogs/collections` | `uid`，用户合集列表 |
| GET | `/api/collection/videos/collections/items`, `/api/collection/blogs/collections/items` | `uid`, `collection`，合集内容 |
| GET/POST | `/api/collection/videos/{id}/collection`, `/api/collection/blogs/{id}/collection` | 查询/设置内容所属合集 |
| PUT | `/api/collection/videos/{id}/collection-sort-order`, `/api/collection/blogs/{id}/collection-sort-order` | JSON token 与合集排序字段 |
| POST | `/api/media/manage` | JSON `token`, `offset`, `num`，可带 `search_term` 或素材排序字段 |
| GET | `/api/media/search` | 素材搜索 |
| POST | `/api/media/directory_list` | JSON `token`, `type`, `object_key`，读取素材目录树；素材收藏界面传 `type=favorite`。前端解析 `object_key`, `directories`, `files`，文件条目字段包含 `media_id`, `name`, `extension`, `file_size`，可选 `created_at`, `audit_status` |
| POST | `/api/media/{mediaId}/set_object_key` | JSON `token`, `type`, `object_key`，设置素材目录；素材收藏界面传 `type=favorite` |
| GET/DELETE | `/api/media/{mediaId}` | 素材详情与删除，可选 token 用于详情读取 |
| POST | `/api/media/{mediaId}/favorite`, `/api/media/{mediaId}/report` | 收藏素材或举报素材 |
| POST | `/api/media/{mediaId}/update`, `/api/media/{mediaId}/appeal` | 素材编辑与申诉。编辑字段包括 `title`, `intro`, `tag`, `cover_url` |
| GET | `/api/media/audit` | 素材审核列表，`token`, `offset`, `num` |
| POST | `/api/media/{mediaId}/approve`, `/reject` | 素材审核通过或驳回，JSON token |
| GET | `/api/video/video-presigned`, `/api/video/video-presigned-multipart` | 获取视频单段/分段上传地址，参数包括 token、extension，分段接口还接收 `part_count` |
| POST | `/api/video/multipart-complete` | JSON `token`, `file_name`, `upload_id`, `parts` |
| GET | `/api/video/cover-presigned` | 获取视频封面上传地址 |
| GET | `/api/video/update-cover-presigned`, `/api/video/update-video-presigned`, `/api/video/update-video-presigned-multipart` | 获取替换封面/视频的上传地址 |
| POST | `/api/video/update-r2/{vid}` | 完成视频替换后的存储路径更新 |
| POST | `/api/video/draft`, `/api/video/draft/publish` | 视频草稿保存与发布 |
| GET | `/api/media/presigned`, `/api/media/presigned_multipart`, `/api/media/cover-presigned`, `/api/media/replace-presigned`, `/api/media/replace-presigned-multipart`, `/api/media/update-cover-presigned` | 获取素材上传、换源、封面上传的签名地址。查询参数带 token、extension，换源与分段请求还带 `media_id`, `part_count` 等 |
| POST | `/api/media/multipart_complete` | JSON `token`, `file_name`, `upload_id`, `parts`，合并素材分段 |
| POST | `/api/media/upload` | 提交素材元数据，JSON body 来自素材表单 |
| POST | `/api/media/{mediaId}/replace-source` | JSON `token`, `media_url`, `file_size`，完成素材换源 |
| POST | `/api/image/upload` | multipart/form-data：`token`、`file_img`（JPEG/PNG/GIF/WebP）；读取 `data.image_url` 或 `image_url` |

上传总体流程是客户端先向 API 申请签名地址，再直传对象存储，最后调用完成/更新端点。签名响应、分段大小与合并字段应按 API 响应驱动，不能从静态 URL 假设。

### 审核、申诉、通知与站点信息

| 方法 | 路径 | 前端观察到的参数或用途 |
| --- | --- | --- |
| GET | `/api/moderation/videos`, `/blogs`, `/seigas`, `/avatars`, `/covers`, `/covers-h`, `/covers-v`, `/danmakus`, `/video-comments`, `/blog-comments`, `/seiga-comments` | 审核列表，常见 `token`, `offset`, `num`, 可选 `include_voted=1` |
| PUT | `/api/moderation/{kind}/{id}/approve`, `/reject` | 审核决策。JSON `token`，reject 可带 `reason` |
| POST | `/api/moderation/videos/{id}/report`, `/blogs/{id}/report`, `/video-comments/{id}/report`, `/blog-comments/{id}/report`, `/avatars/{uid}/report`, `/covers-h/{uid}/report`, `/covers-v/{uid}/report` | 举报，JSON `token`, `reason` |
| POST | `/api/moderation/{video,blog,video-comment,blog-comment,danmaku,avatar,cover,cover-h,cover-v}/{id}/appeal` | 对审核结果申诉，常见 `token`，部分页面也传 `reason` |
| GET | `/api/moderation/logs`, `/api/moderation/logs/unread-count` | 审核通知，列表查询带 `token`, `offset`, `num`, `audit_type`, `action`, `is_read` |

`client.moderation` 的审核队列与决定方法按官网前端路由、参数和响应列表键建模。当前可用账号不具备审核员权限，队列读取实测返回 HTTP 403 `not_reviewer`，所以成功队列响应及批准、驳回操作均未实测。审核通知日志和未读计数的认证态只读响应已确认。队列与决定方法的字段仍以官网前端观察为依据，服务端成功响应尚待审核员账号验证。

| GET | `/api/im/conversations`, `/api/im/conversations/{uid}/messages`, `/api/im/unread-count` | 私信会话列表、会话消息和未读数 |
| POST/DELETE | `/api/im/messages`, `/api/im/messages/{id}` | 发送与删除指定消息。删除时 JSON body 含 `token` |
| GET/PATCH | `/api/im/comment-replies`, `/api/im/comment-replies/unread-count`, `/api/im/comment-replies/{id}/read`, `/api/im/comment-replies/read-all` | 评论回复通知和已读状态 |
| GET/PATCH | `/api/im/mentions`, `/api/im/mentions/unread-count`, `/api/im/mentions/{id}/read`, `/api/im/mentions/read-all` | @提及通知和已读状态 |
| GET | `/api/system/legal-documents` | 法律文件 URL 清单 |
| GET | `/api/slideshow/active` | 首页启用的轮播列表 |
| GET | `/api/slideshow` | 管理列表，token、`sort_by`, `order`，未认证实测 HTTP 401 |
| POST | `/api/slideshow` | 创建轮播，JSON token 与轮播字段 |
| PUT/DELETE | `/api/slideshow/{id}` | 更新或删除轮播 |
| PUT | `/api/slideshow/reorder` | JSON token 与 `items` 排序表 |

## 聊天室服务

聊天室的 REST helper 默认使用 GET，JSON 写请求可显式指定方法。token 放在 `Authorization: Bearer ...`。主站 token 先经 `POST /api/auth/exchange` 的 JSON `main_token` 换成聊天室 token。网页将聊天 token 保存到浏览器本地存储。

| 方法 | 路径 | 用途 |
| --- | --- | --- |
| POST | `/api/auth/exchange` | 主站 token 换取 `chat_token` |
| GET | `/api/auth/me` | 查询聊天身份、管理员状态与禁言状态 |
| POST | `/api/auth/logout` | 聊天室登出 |
| GET | `/api/rooms/{room}/messages` | `limit`, `before_id`，返回消息和置顶公告 |
| GET | `/api/user/username-match` | `match`, `num`，聊天室用户名联想 |
| GET/POST/DELETE | `/api/blocks`, `/api/blocks/{uid}` | 获取、新增与移除聊天室黑名单 |
| DELETE | `/api/messages/{id}` | 删除自己的消息 |
| DELETE | `/api/admin/messages/{id}` | 管理员删除消息 |
| GET/POST/DELETE | `/api/admin/sensitive-words`, `/api/admin/sensitive-words/{id}` | 管理敏感词 |
| GET/POST/DELETE | `/api/admin/mutes`, `/api/admin/mutes/{id}` | 查询、新增与解除禁言 |
| PUT/DELETE | `/api/admin/rooms/{room}/announcement` | 设置或清除聊天室公告 |
| WebSocket | `wss://api-chat.ottohub.cn/ws?room={room}&token={chat_token}` | 消息实时通道。客户端发 `message`、`ping` 类型 JSON，message 可带 `reply_to`。前端每 25 秒 ping，并在断线后退避重连 |

前端聊天错误码中可见 300 字消息长度限制、空消息拒绝、限流、敏感词、禁言、账号停用、回复目标无效等错误名。具体服务端配置与 websocket 事件全集没有从客户端资源完全确定。

## 历史查询式接口线索

除当前网页使用的 `/api/...` REST 风格路径外，一个公开的第三方 Flutter 客户端还封装了旧式查询接口，直接请求 `https://api.ottohub.cn/?module={module}&action={action}&...`。该仓库的 `LegacyApiService` 将所有参数放入 GET 查询串，且其代码注释和实现来自第三方维护者，不是 OTTOhub 官方规范。以下内容用于兼容性排查，尚未对服务端逐项实测，也不能确认当前仍受支持。

| module | action（第三方客户端代码中出现） | 主要用途 |
| --- | --- | --- |
| `user` | `get_user_detail` | 用户资料 |
| `video` | `user_video_list` | 用户投稿列表 |
| `blog` | `user_blog_list`, `new_blog_list`, `popular_blog_list`, `get_blog_detail`, `related_blog_list` | 动态列表与详情 |
| `comment` | `video_comment_list`, `comment_video`, `delete_video_comment`, `blog_comment_list`, `comment_blog`, `delete_blog_comment` | 视频与动态评论 |
| `following` | `follow_status`, `following_list`, `follow` | 关注状态、列表与关注操作 |
| `engagement` | `like_blog`, `favorite_blog`, `like_video`, `favorite_video` | 点赞与收藏 |
| `profile` | `history_video_list`, `favorite_video_list`, `favorite_blog_list`, `user_profile`, `manage_video_list` | 个人资料、历史、收藏和投稿管理 |
| `manage` | `delete_video` | 删除视频 |
| `im` | `new_message_num`, `read_message_list`, `unread_message_list`, `sent_message_list`, `send_message`, `read_message`, `read_all_system_message`, `delete_message`, `friend_list`, `friend_message` | 站内消息、好友列表与私信 |

这些 action 名称与当前 REST 路由存在功能重叠，但请求方法、参数位置、响应字段和鉴权方式不同。特别是第三方实现把包含 token 的 URL 及完整响应正文写入调试日志，不能视为安全范例。除非运行时实测，否则应优先按当前网页实际调用方式封装。

该第三方客户端还调用 `POST /api/video/submit` 与 `POST /api/video/update/{vid}`。当前网页资源中观察到的是草稿与预签名上传流程，没有发现这两个提交路径，因此将它们记为第三方客户端的待核验兼容线索。由于请求会改变内容，未发送探测请求。

## 官方 Android 客户端 APK 静态线索

2026-12-15 从官网下载页当前链接的 GitCode release 下载 Android v3.0.4 APK。该站将 GitCode 项目标注为 APP 分发仓库，仓库本身没有 Dart 源码。没有安装或运行 APK；只抽取 APK 中 Flutter AOT 的 `libapp.so` 并扫描可打印字符串。以下路径字符串在移动客户端二进制中出现，但静态字符串本身不能证明其对应代码仍可到达、当前版本会调用或路径仍被服务端支持。请求方法、字段、认证方式和返回结构均未由这一步确认。

| 路径字符串族 | 二进制中的候选路径 |
| --- | --- |
| 帖子/动态 | `/api/posts/latest`, `/api/posts/recommend`, `/api/posts/popular`, `/api/posts/random`, `/api/posts/search`, `/api/posts/related`, `/api/posts/feed`, `/api/posts/user/…` |
| 静画 | `/api/seiga/popular`, `/api/seiga/tags/popular`, `/api/seiga/clips`, `/api/seiga/clips/public`, `/api/seiga/ranking`, `/api/seiga/following/timeline`, `/api/seiga/user/…`, `/api/seiga/manage-list`, `/api/seiga/publish`, `/api/seiga/search`, `/api/seiga/related`, `/api/seiga/hall`, `/api/seiga/history-list` |
| 其他 | `/api/translate`, `/api/translate/stream`, `/api/system/launch-screen`, `/api/media/random`, `/api/media/new`, `/api/auth/email-code`, `/api/auth/email-code/verification-code`, `/api/block/list`, `/api/block/blocked/list`, `/api/video/feed`, `/api/video/video-presigned2`, `/api/channel/following/timeline` |

`/api/posts/...` 与网页端 `/api/blog/...` 并存，可能是移动客户端使用的另一套路由或历史兼容层。`/api/seiga/...` 的移动端覆盖明显超过本次网页端验证到的 `/api/seiga/new` 与详情查询。上述候选尚未主动请求，尤其发布、邮件验证码、翻译流和上传地址等路径不应依据字符串扫描直接调用。

APK 的可打印字符串还包含 `cdn.ottohub.cn`、`file.ottohub.cn/media/`、`oss.ottohub.cn/media/` 与 `img.ottohub.cn` 等静态资源/媒体域名候选。二进制字符串不能确定各域名的现行分工或请求签名方式。

## 下载中心只读实测

2026-12-15 对下载中心 API 做匿名 GET 核验。响应只记录字段结构，不记录实际下载地址或法律文档 URL。

| 请求 | 结果 |
| --- | --- |
| `GET https://download.ottohub.cn/api/data` | HTTP 200，JSON 顶层分组 `android`, `ios`, `ottomedia`, `legal`, `jinghua`。平台对象包含 `version`, `url`, `size`, `forceMinVersion`, `changelog` 等字段 |
| `GET https://download.ottohub.cn/api/legal` | 无查询参数时 HTTP 400，JSON 错误对象含 `error` 字段。参数格式和用途尚未确认 |

## Android v3.0.4 移动端接口只读实测

2026-12-15 对 APK 中识别出的候选路由进行匿名、低分页 GET 验证。此项验证只确认给定方法和 URL 形状在当前服务端的响应，不代表完整字段契约或移动端全部调用行为。成功响应的记录项只检查字段名与类型，不保留内容值。

| 请求 | 结果 |
| --- | --- |
| `GET /api/posts/latest?offset=0&num=1` | HTTP 200，`data.post_list` 为 array。列表项包含 `bid`, `uid`, `title`, `content`, `time`, `like_count`, `favorite_count`, `view_count`, `username`, `avatar_url`, `comment_count`, `thumbnails`, `attached_vid`, `is_gore`, `blog_type`, `forward_bid`, `forward`, `attached_video`, `content_type` |
| `GET /api/posts/popular?offset=0&num=1&time_limit=7`、`GET /api/posts/random?num=1`、`GET /api/posts/feed?offset=0&num=1`、`GET /api/posts/user/1?offset=0&num=1` | 均 HTTP 200，`data.post_list` 为 array |
| `GET /api/posts/search?search_term=otto&offset=0&num=1` | HTTP 200，`data.post_list` 为 array，另含 `total_count` |
| `GET /api/posts/recommend?offset=0&num=1` | HTTP 401。该路径需要认证或其他上下文 |
| `GET /api/posts/{从公开列表取得的 bid}` 与 `/api/posts/{bid}/detail` | 均 HTTP 404。当前未确定帖子详情的正确路由 |
| `GET /api/seiga/popular?offset=0&num=1`、`GET /api/seiga/hall?offset=0&num=1`、`GET /api/seiga/search?search_term=otto&offset=0&num=1`、`GET /api/seiga/related/1?offset=0&num=1`、`GET /api/seiga/user/1?offset=0&num=1` | 均 HTTP 200，`data.seiga_list` 为 array |
| `GET /api/seiga/tags/popular?num=5` | HTTP 200，`data.tag_list` 为 array |
| `GET /api/seiga/clips/public?offset=0&num=1` | HTTP 200，`data.clip_list` 为 array |
| `GET /api/seiga/ranking?offset=0&num=1` | HTTP 200，`data` 含 `span` 与 `seiga_list` |
| `GET /api/seiga/{sid}` | HTTP 200，返回单张静画详情，含静画尺寸、分页、标签、分级、作者与收藏状态等字段 |
| `GET /api/media/random?num=1`、`GET /api/media/new?offset=0&num=1` | 均 HTTP 200，`data.media_list` 为 array。素材列表项含 `media_id`, `uid`, `extension`, `title`, `tag`, `original_source`, `media_type`, `copyright_type`, `file_size`, `created_at`, `cover_url`, `username`, `avatar_url` |
| `GET /api/video/feed?offset=0&num=1` | HTTP 200，`data.video_list` 为 array |
| `GET /api/system/launch-screen` | HTTP 200，`data` 含 `launch_screen_url`, `dark_launch_screen_url` |
| `GET /api/seiga/clips`、`/api/seiga/following/timeline`、`/api/seiga/manage-list`、`/api/seiga/history-list` | 均 HTTP 401，当前匿名请求无法确认其成功响应结构 |
| `GET /api/channel/following/timeline`、`/api/block/list`、`/api/block/blocked/list`、`/api/block/status/1` | 均 HTTP 401 |
| `GET /api/seiga/hallf`、`/api/video/video-presigned2`、`/api/media/favorite`、`/api/posts/related/1` | 均 HTTP 404，说明这组猜测的 GET 路径形状未命中当前服务端资源；不能据此证明 APK 常量无效，可能是方法、参数或路径组合不完整 |

帖子列表中的 `bid` 是字符串；直接拼接到猜测的帖子详情路径仍返回 404，因此暂不把 APK 中 `/api/posts/related` 解释为 path parameter。`/api/posts/feed` 的匿名 GET 返回列表，额外传入猜测的 `type=following` 时响应数据形状不同，具体参数契约未确认。

APK manifest 显示包名 `cn.ottohub.stc`，版本名 `3.0.4`，`versionCode=2026014010`，`minSdkVersion=26`、`targetSdkVersion=36`。声明了联网、网络状态、媒体读取、相机、通知、媒体播放前台服务及画中画相关能力。权限声明只说明应用可能使用相应系统功能，不证明这些权限与 API 调用有关。二进制还含 Android APK 内建静画区、投稿/收藏/历史等页面代码路径与深链 `ottohub://blog/`、`ottohub://user/`。

## 公开只读实测

2026-12-14 至 2026-12-15 对少量 GET 端点做验证，结果符合前端用法。数据只用于判断响应是否可读，没有完整保存或复制个人记录。

| 请求 | 结果 |
| --- | --- |
| `GET /api/video/new?offset=0&num=2&type=2` | HTTP 200，`status=success`，列表在 `data.video_list` |
| `GET /api/video/random?num=1` | HTTP 200，`status=success`，列表在 `data.video_list` |
| `GET /api/video/popular?offset=0&num=2` | HTTP 200，`status=success` |
| `GET /api/video/search?search_term=otto&offset=0&num=2` | HTTP 200，`status=success` |
| `GET /api/video/{现有 vid}` | HTTP 200，返回完整视频详情字段 |
| `GET /api/video/related/{现有 vid}?offset=0&num=1` | HTTP 200，列表在 `data.video_list` |
| `GET /api/user/{现有 uid}` | HTTP 200，返回用户资料及公开统计 |
| `GET /api/user/search?search_term=otto&offset=0&num=2` | HTTP 200，列表在 `data.user_list` |
| `GET /api/user/username-match?match=otto&num=1` | HTTP 200，列表在 `data.user_list` |
| `GET /api/channel/search?keyword=otto&offset=0&num=2` | HTTP 200，列表在 `data.channels`，同时含 `total_count` 与 `pagination` |
| `GET /api/channel/{现有 channelId}` | HTTP 200，详情在 `data`，包含频道资料与权限状态字段 |
| `GET /api/channel/{现有 channelId}/sections` | HTTP 200，包含 `data.sections` 与 `data.total_count` |
| `GET /api/channel/{现有 channelId}/content?offset=0&num=1` | HTTP 200，包含 `data.content` 与 `data.pagination` |
| `GET /api/comment/videos/{现有 vid}?parent_vcid=0&offset=0&num=2` | HTTP 200，评论列表在 `data.comment_list` |
| `GET /api/comment/blogs/{现有 bid}?parent_bcid=0&offset=0&num=2` | HTTP 200，评论列表在 `data.comment_list` |
| `GET /api/danmaku/{现有 vid}` | HTTP 200，包含 `status`, `code`, `data` |
| `GET /api/system/legal-documents` | HTTP 200，法律文档清单在 `data.documents` |
| `GET /api/slideshow/active` | HTTP 200，首页轮播列表在 `data.slides` |
| `GET /api/collection/videos/collections?uid=1` | HTTP 200，返回顶层 `collection_list`，未使用 `data` 包装 |
| `GET /api/media/search?offset=0&num=1` | HTTP 200，返回 `data.media_list` 与 `data.total_count` |
| `GET /api/media/{现有 mediaId}` | HTTP 200，响应在 `data.media_list` 中返回素材记录 |
| `GET /api/blog/latest?offset=0&num=2&is_gore=0` | HTTP 200，`status=success` |
| `GET /api/blog/popular?time_limit=7&offset=0&num=2&is_gore=0` | HTTP 200，`status=success` |
| `GET /api/channel?page=1&limit=2&sort=follower_count&order=desc` | HTTP 200，`status=success` |
| `GET /api/seiga/new?offset=0&num=2&is_gore=0` | HTTP 200，`status=success` |
| 未带 token 的 `GET /api/video/recommend` | HTTP 401 |
| 未带 token 的 `GET /api/slideshow` | HTTP 401 |
| 未带 token 的 `GET /api/profile` | HTTP 401，`message=error_token` |
| 未带 token 的 `GET /api/video/favorite-list?offset=0&num=1` | HTTP 401，`message=error_token` |
| 未带 token 的 `GET /api/channel/my/channels?page=1&limit=1` | HTTP 401，`message=Token required` |
| 未带 token 的 `GET /api/im/conversations` | HTTP 401，`message=error_token` |
| 未带审核员凭据的 `GET /api/moderation/videos?offset=0&num=1` | HTTP 403，`message=not_reviewer` |
| 未带凭据的 `GET https://api-chat.ottohub.cn/api/auth/me` | HTTP 401 |

一个重要兼容点是不同接口的错误处理不完全一致。有的错误返回 HTTP 401，有的在 HTTP 200 的 JSON 中返回 `status: "error"`。客户端应同时检查 HTTP 状态和响应体状态。

## 认证态只读实测

以下请求由已登录网页实际发出，token 位于查询参数中。字段记录仅保留 JSON 键名与类型，没有保存 token、个人字段值或历史记录内容。

| 请求 | 结果 |
| --- | --- |
| `GET /api/profile?token=…` | HTTP 200，外层 `status/data`；`data` 含 `uid`, `email`, `phone`, `qq`, `username`, `time`, `sex`, `intro`, `honour`, `experience`, `is_admin`, `is_audit`, `show_seiga_gore`, `allow_password_login` |
| `GET /api/profile/is-audit?token=…` | HTTP 200，`data.is_audit` 为 number |
| `GET /api/video/history-list?token=…` | HTTP 200，`data.video_list` 为 array |
| `GET /api/blog/history-list?token=…` | HTTP 200，`data.blog_list` 为 array |
| `GET /api/im/unread-count?token=…` | HTTP 200，`data.new_message_num` 为 string |
| `GET /api/im/comment-replies/unread-count?token=…` | HTTP 200，`data.unread_count` 为 number |
| `GET /api/im/mentions/unread-count?token=…` | HTTP 200，`data.unread_count` 为 number |
| `GET /api/moderation/logs/unread-count?token=…` | HTTP 200，`data` 含 `unread_count`, `unread_approved`, `unread_rejected`，均为 number |
| `GET /api/slideshow?token=…` | HTTP 403，已登录普通账号没有该管理列表权限 |
| `POST /api/auth/sign-in` | HTTP 200，网页登录后调用 token 登录态登记接口 |

## 通知、聊天室、合集、预签名与审核响应实测

2026-12-15 使用已授权账号进行登录态只读 GET、聊天室 token 交换和签名 URL 申请。登录态查询仅记录键名与 JSON 类型，不保留账号字段值、token、对象存储地址或签名查询串。token 交换是取得聊天室 Bearer token 所需的认证步骤，未通过 WebSocket 发送事件，也未调用已读、消息删除、审核决定、上传或分片合并操作。

| 接口 | HTTP 与实际响应结构 |
| --- | --- |
| `GET /api/im/conversations?offset=0&num=5` | HTTP 200，顶层 `status: string`、`data.user_list: array`。用户条目含 `uid: int`, `username: string`, `avatar_url: string`, `intro: string`, `last_message: string`, `last_time: string`, `new_message_num: int`。之前服务层按 `conversations` 解码，与本次实测不符 |
| `GET /api/im/comment-replies?offset=0&num=5` | HTTP 200，`data.list: array`, `data.total: int`。本次当前账号无通知，数组为空，非空项目的结构由官网前端映射确认 |
| `GET /api/im/mentions?offset=0&num=5` | HTTP 200，`data.list: array`, `data.total: int`。本次数组为空，非空项目的结构由官网前端映射确认 |
| `GET /api/im/comment-replies/unread-count`、`GET /api/im/mentions/unread-count` | 均 HTTP 200，分别返回 `data.unread_count: int` |
| `GET /api/im/unread-count` | HTTP 200，`data.new_message_num: string`，数值字段以字符串形式返回 |
| `GET /api/im/messages?offset=0&num=5` | HTTP 404 且响应非 JSON，与当前前端引用的 `/api/im/messages` 路径一致。该路由的成功响应结构未能确认 |
| 聊天室 `POST /api/auth/exchange` | HTTP 200，`data.chat_token: string`, `uid: int`, `username: string`, `is_admin: int` |
| 聊天室 `GET /api/auth/me` | HTTP 200，`data.uid: int`, `username: string`, `is_admin: int`, `mute: null`。仅本次账号的 `mute` 值为空，不能据此排除有禁言记录时返回对象 |
| 聊天室 `GET /api/rooms/main/messages?limit=5` | HTTP 200，`data.room: string`, `data.message_list: array`, `data.pinned_announcement: object`。消息含 `id: int`, `room: string`, `uid: int`, `username: string`, `content: string`, `created_at: string`, `reply: null`。本次样本的 `reply` 均为 null。公告含 `room: string`, `content: string`, `pinned: bool`, `updated_at: string`, `updated_by: int`。带 `before_id` 的历史查询也返回同一结构 |
| 聊天室 `GET /api/blocks` | HTTP 200，`data.block_list: array`。本次为空 |
| `GET /api/collection/videos/collections?uid=…` 与博客对应路径 | HTTP 200，顶层 `status: string`, `collection_list: array<string>`，无 `data` 包装。空合集也返回 `collection_list: []` |
| `GET /api/collection/videos/collections/items` | HTTP 200，顶层 `status`, `video_list: array<object>`。实测条目包含 `vid`, `uid`, `collection_sort_order`, `like_count`, `favorite_count`, `view_count` 整数，及 `username`, `avatar_url`, `title`, `cover_url`, `time` 字符串 |
| `GET /api/collection/blogs/collections/items` | HTTP 200，顶层 `status`, `blog_list: array<object>`。实测条目包含 `bid`, `uid`, `collection_sort_order`, `attached_vid`, `blog_type`, `forward_bid`, `like_count`, `favorite_count`, `comment_count`, `view_count` 整数；`attached_video` 和 `forward` 在本次样本为 null；`thumbnails` 为字符串数组；`username`, `avatar_url`, `title`, `content`, `time` 为字符串 |
| `GET /api/collection/videos/{id}/collection` | HTTP 200，顶层 `status`, `collection: string`, `video_list`，视频条目结构与合集项目列表相同 |
| `GET /api/collection/blogs/{id}/collection` | HTTP 200，顶层 `status`, `collection: string`, `blog_list`，博客条目结构与合集项目列表相同 |
| `GET /api/video/video-presigned` 与封面签名路径 | HTTP 200，`data.url`, `file_name`, `path` 为字符串，`max_file_size`, `video_index` 为整数。申请封面签名时未传 `video_index`，服务端仍返回该字段 |
| `GET /api/media/presigned` 与素材封面签名路径 | HTTP 200，`data.url`, `file_name`, `path` 为字符串，`max_file_size`, `media_index` 为整数 |
| `GET /api/video/video-presigned-multipart?part_count=2` | HTTP 200，`data.upload_id`, `file_name`, `path` 为字符串；`video_index`, `max_file_size`, `part_count`, `min_part_size` 为整数；`parts` 是数组，每项含 `part_number: int`, `url: string` |
| `GET /api/media/presigned_multipart?part_count=2` | HTTP 200，字段与视频分段响应类似，索引字段为 `media_index: int` |
| `GET` 视频/素材替换分段预签名，使用不存在或非本人拥有的 ID | 分别 HTTP 403，`status: "error"`，`message` 分别为 `video_not_found_or_not_owned`、`media_not_owned`。替换成功响应因此未实测 |
| `GET /api/moderation/logs?offset=0&num=5` | HTTP 200，`data.role: string`, `is_admin: int`, `is_audit: int`, `offset: int`, `num: int`, `logs: array`。日志样本含 `log_id`, `action`, `is_decisive`, `is_read`, `is_unread`, `operator_uid`, `owner_uid` 整数；`audit_type`, `created_at`, `operator_username`, `owner_username`, `view_role` 字符串；`target_id` 与 `reject_reason` 可以为 null；`target_detail` 是对象，其样本字段有 `type: string`, `uid: int`, `cover_url: string`, `target_id: null` |
| `GET /api/moderation/logs/unread-count` | HTTP 200，`data.unread_count`, `unread_approved`, `unread_rejected` 均为整数 |
| 普通账号读取视频、动态、静画、头像、封面、弹幕及评论审核队列和素材审核队列 | 均 HTTP 403。多数返回 `status: "error", message: "not_reviewer"`。弹幕和评论队列也返回 403，但本次未记录具体 `message` 值。队列成功响应无法用此账号实测；前端实现确认各列表键分别包括 `video_list`, `blog_list`, `seiga_list`, `avatar_list`, `cover_list`, `danmaku_list`, `comment_list`，记录字段见前端类型映射 |

这些结果显示通知列表和聊天会话存在与当前 SDK 解码键不一致的情况。应以成功响应为依据更新类型模型，同时保留接口间顶层对象与 `data` 包装的差异。合集分页参数在请求中传递，但本次部分合集较长，带超大 offset 请求仍返回相同完整长度，故暂不能确认该合集路由实际采用 offset 分页。

## 尚未确认的边界

- 没有服务器端 OpenAPI/Swagger 文档，以上目录是网页客户端覆盖面，不保证包括移动 APP、旧版接口、内部任务或未被当前页面导入的后端路由。
- 公开第三方 Flutter 客户端还列出一组 `module`/`action` 查询式旧接口。其服务端可用性与当前状态未知，不能据此认定它们是官方支持接口。
- 已验证账号登录与个人资料、历史记录、未读计数、会话列表、评论回复与提及通知、审核日志、合集和预签名接口的认证态只读响应。系统私信 `/api/im/messages` 在本次请求中返回 HTTP 404，会话详情消息接口尚未单独实测。实际文件上传、个人收藏、创作管理与内容审核决定仍未执行。素材收藏目录接口只根据部署版前端静态代码记录，未在线调用。
- 除上文列出的匿名 GET 实测项外，Android v3.0.4 APK 中其他 API 路径仍是 Flutter AOT 可打印字符串候选，其方法、参数、活动调用情况与服务端支持状态未确认。
- 下载中心 `/api/data` 已匿名 GET 验证；`/api/legal` 无参数请求返回 HTTP 400，其所需参数未确认。
- Android v3.0.4 移动端专用只读路由已对少数公开列表和详情端点做匿名 GET 验证。仅确认本次请求形状下观察到的状态与字段结构，未穷举参数，也未确认所有 APK 字符串均为活动调用。
- 移动端邮件验证码、登录、发布/编辑、收藏、关注、历史清理、素材目录变更、预签名上传、翻译流、聊天室发消息及审核路由均未调用；这些调用可能发送验证码、写入或改变账号/内容状态。
- 只读取当前网页实际使用的请求体形状，不能据此推断服务端全部可选字段、字段校验和权限矩阵。
- 上传真实文件、发布内容、发表评论、点赞、收藏、关注、屏蔽、删除、申诉、标记通知已读及审核操作都没有执行。
- 未对所有端点发探测请求，以免触发写副作用或账号风控。未测方法和参数应以当前网页资源为准，不能视作稳定的第三方 API 承诺。

## 建议的客户端边界

将 API 主机拆成可配置的主站、聊天与静画服务地址。实现统一响应解析器时保留顶层响应与 `data` 包装两种形态。认证层按接口决定 token 查询参数、body 或 Bearer header。上传层应独立实现预签名流程，并避免把签名 URL 写入日志。公开 GET 可作为首批封装范围，登录与写接口应等登录状态和逐端点契约得到验证后再纳入稳定 API。

## 来源

- [OTTOhub 官网](https://www.ottohub.cn/)
- [站内文章中的接口示例与 token 提示](https://www.ottohub.cn/b/20002)。该文主体是经验指南，不是 API 规范。文末展示旧式动态详情查询 URL，并提醒不要滥用 API URL，token 有时效且不要泄露。
- [CyaniAgent/piliotto 中的 Ottohub API 服务代码](https://github.com/CyaniAgent/piliotto/tree/main/lib/ottohub/api/services)。其中 `legacy_api_service.dart` 与 `message_service.dart` 展示了旧式 `module`/`action` 调用，作为第三方实现线索引用，未作官方性或在线可用性背书。
- [OTTOhub 下载中心](https://download.ottohub.cn/)。调查时展示 Android v3.0.4（2026-12-10）安装包，并链接至 [OTTOhub_App 分发仓库](https://gitcode.com/STCaoMei/OTTOhub_App)。仓库 README 将其定位为 APP 分发仓库，未提供客户端源码，因此版本和更新日志可作为移动端功能线索，不能单独用于还原移动端请求契约。
- 官方下载页所链接的 [Android v3.0.4 release APK](https://gitcode.com/STCaoMei/OTTOhub_App/releases/download/3.0.4/3.0.4.apk)。仅静态抽取 Flutter AOT 二进制字符串，没有安装或运行。
- Android APK 的 `AndroidManifest.xml`、`classes.dex` 包信息与 Flutter AOT `libapp.so` 字符串。通过 Android SDK `apkanalyzer` 检查 manifest 与包信息，并仅对 AOT 字符串作静态扫描。移动端匿名 GET 结果由本次调查时对 `api.ottohub.cn` 的请求记录整理。
- [下载中心 `/api/data`](https://download.ottohub.cn/api/data) 与 [`/api/legal`](https://download.ottohub.cn/api/legal) 的匿名 GET 响应。仅记录状态与字段结构。
- 本次查看的站点部署版 JavaScript bundle，包括 `apiResponse`、`videoApi`、`blogApi`、`commentApi`、`creatorApi`、`mediaR2Upload`、`moderationApi` 与聊天室模块。资源由官网首页脚本清单引用。
