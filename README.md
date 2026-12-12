# R34 Client

Flutter (Android) 客户端：直接请求站点公开页面并解析 HTML，列表、搜索、标签、详情、清晰度全部来自线上，不带任何本地样例数据或测试视频。

## 真实解析链路

| 页面 | 请求 | 解析来源 |
| --- | --- | --- |
| 首页最新 | `/latest-updates/<page>/` | `div.item.thumb` 卡片 |
| 最多观看 | `/most-popular/<page>/` | 同上 |
| 最高评分 | `/top-rated/<page>/` | 同上 |
| 搜索 | `/search/<关键词>/<page>/`（空格转 `+`） | 同上 |
| 标签 | `/tags/<slug>/<page>/` | 同上 |
| 详情 | 列表卡片里的 `detailUrl` | JSON-LD `VideoObject` + `var flashvars` + `.tag_item` |

卡片字段：`data-video-card-id`、`a.th[href]`、`img[src|data-rd-src|data-rd-jpg]`、`.thumb_title`、`.time`、`.quality`、`.video-views-count`、`.video-comments-count`、`.rating`、`.added` 以及 `.img` 下的题材角标。

详情字段：JSON-LD 的 `name`、`description`、`thumbnailUrl`、`uploadDate`、`duration`、`interactionStatistic`；`flashvars` 里的 `video_url` / `video_url_text` / `video_alt_url*` 组成清晰度列表；`.vp-credits` 取上传者与作者；`.tag_item` 取标签。播放地址带时效令牌，所以播放页每次重新请求详情页。

## 已实现

- 18+ 年龄确认门（SharedPreferences）
- 首页三种排序 + 无限滚动 + 下拉刷新
- 关键词搜索、热门标签、搜索结果分页
- 搜索可按标签筛选：包含标签并入搜索词（站点 AND），排除标签逐条读取后剔除
- 详情页：封面、观看数、时长、日期、上传者、作者、简介、标签、清晰度列表
- 收藏（本地 JSON 持久化）
- `video_player`（ExoPlayer）播放，支持 360p/480p/720p/1080p 切换、进度条、断点续播
- 失败态统一显示原因并可重试，不做静默回退
- GitHub Actions 构建 APK

## 目录

```
lib/
  data/models/      FeedQuery / VideoModel / VideoDetail
  data/sources/     r34_api.dart（HTTP）、r34_parser.dart（纯解析）
  providers/        Riverpod：feed 分页、详情、收藏、年龄
  presentation/     首页 / 搜索 / 详情 / 播放器 / 收藏 / 我的
test/
  r34_parser_test.dart
  fixtures/         站点真实 HTML 片段
```

## 构建

本机：

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```

产物：`build/app/outputs/flutter-apk/`。

GitHub Actions：`.github/workflows/build-android.yml`，`workflow_dispatch` 或推送 `v*` 标签触发；流程为 `pub get` → `analyze` → `test` → `build apk --split-per-abi` → 上传 Artifact，打标签时附加到 Release。

可选 Secrets（没有则 debug 签名，可安装但不能长期更新）：

- `KEYSTORE_BASE64`
- `KEYSTORE_PASSWORD`
- `KEY_ALIAS`
- `KEY_PASSWORD`

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
base64 -w 0 upload-keystore.jks
```

仓库需要包含 `android/gradlew`、`android/gradle/wrapper/gradle-wrapper.jar`（已随项目提供）；缺失时 CI 会在 `Make gradlew executable` 之前失败。

## 已知限制

- 解析依赖站点当前 HTML 结构，改版即失效；改动集中在 `r34_parser.dart`。
- 站点由 DDoS-Guard 前置，部分地区或高频请求会返回 403 或验证页；客户端会显示具体错误，不伪造数据。
- 播放地址为带时效的签名链接，过期需重新进入详情页。
- 站点不认任何排除类参数（`-tag`、`tags_exclude`、逗号拼接均被忽略），所以排除标签由客户端在每页加载后逐条读取 `popup-video` 取标签再剔除，首屏会慢一些；单页被全部过滤时会自动向后翻页，最多连续 5 页。
- 此类客户端无法上架 Google Play / App Store，只能侧载；仓库应保持私有。
- 仅限 18+ 个人使用；抓取公开页面可能违反站点 ToS，风险由使用者承担。
