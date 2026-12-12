# R34 Client 交付说明

项目路径：`/home/workdir/artifacts/r34_client`

当前容器没有 Flutter/Dart SDK，因此这里不产出 APK；Android 包由 GitHub Actions 构建（`workflow_dispatch` 或 `v*` 标签）。

## 本次改动

- 数据源改为真实页面解析，删除 8 条模拟数据与「模拟/真实」切换。
- 新增 `lib/data/sources/r34_parser.dart`：纯 HTML 解析，便于单测。
- `R34Api` 负责分页请求、错误归类（403/404/超时/验证页）。
- 首页、搜索、标签支持无限滚动与下拉刷新；失败显示原因与重试。
- 详情页解析 JSON-LD、flashvars 清晰度、标签、上传者、作者、简介。
- 播放器从 IJK 换成 `video_player`（ExoPlayer），支持清晰度切换；播放前重新请求详情页，拿到最新令牌。
- Android 工程补齐 `gradlew`、`gradle-wrapper.jar`，升级到 AGP 8.1.0 / Gradle 8.3 / Java 11，匹配 Flutter 3.24。
- 新增解析单测与真实 HTML fixture（`test/fixtures/`）。

## 已验证

在容器内直接请求站点并核对结构：

- `/latest-updates/` 返回 200，24 张卡片，字段与选择器一致。
- `/latest-updates/2/`、`/most-popular/2/`、`/top-rated/2/`、`/search/overwatch/`、`/search/overwatch/2/`、`/tags/feminization/2/` 均 200，24 条。
- `/search/big+tits/` 200；`/search/big%20tits/` 403，因此搜索词按 `+` 拼接。
- 详情页返回 JSON-LD `VideoObject` 与 `flashvars`，`video_url` 360p，`video_alt_url` 480p，`video_alt_url2` 720p，`video_alt_url3` 1080p。
- 带令牌的播放地址跟随 302 到 CDN 返回 206 `video/mp4`；去掉令牌返回 403，因此必须实时解析。
- 页面结构片段已固化为 fixture，`flutter test` 会校验字段与清晰度顺序（需在 CI 执行）。

未验证项：本机无法运行 `flutter analyze` / `flutter test` / `flutter build`，编译与测试结果以 Actions 日志为准。

## 构建

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```

产物目录：`build/app/outputs/flutter-apk/`。

签名 Secrets（可选）：`KEYSTORE_BASE64`、`KEYSTORE_PASSWORD`、`KEY_ALIAS`、`KEY_PASSWORD`；未配置时用 debug 签名，可安装但不宜作为长期更新通道。
