# 更新日志

版本号每次 +0.2，`versionCode` 每次 +1。所有版本均通过 GitHub Actions 构建并发布三个 ABI 的 APK。

---

## v4.0.0 — 浏览历史

- 新增浏览历史：打开详情页即记录，同一视频只有一条，重复打开会移到最前并更新时间
- 历史保存在本地 `SharedPreferences`（`history_json`），只存卡片字段，不存播放地址
- 上限 200 条，超出自动淘汰最旧记录
- 历史页：「我的」→ 浏览历史，显示缩略图、标题、相对时间（刚刚 / N 分钟前 / N 小时前 / N 天前 / 日期）、时长
- 每行右侧 × 删除单条；右上角「清空」需二次确认
- 设置页「数据」分组新增清空历史入口
- 新增 `/history` 路由与历史条目 JSON 序列化单测

## v3.8.0 — 设置与个性化

- 新增设置页：「我的」→ 设置，卡片式分组
- 个性化：每行卡片数（2 / 3），首页、搜索、收藏三处网格同步生效
- 个性化：默认排序（最新 / 播放量 / 评分 / 时长 / 随机），进入搜索页时套用
- 播放：打开即播放、优先最高清晰度、横滑调进度、默认倍速（0.75x–2x）
- 数据：恢复默认设置、清空本地收藏、清空浏览历史、重置年龄确认
- 关于：版本信息与已知限制
- 设置统一序列化为 JSON 存于 `app_settings_json`，解析失败回退默认值
- 修复：列表视图改为 `ConsumerStatefulWidget` 后 `createState` 返回值类型不匹配导致编译失败

## v3.6.0 — 播放器横屏

- 播放页改为横竖屏自适应布局
- 横屏：视频铺满全屏，标题与返回键浮在左上，控制条叠在底部渐变遮罩上
- 竖屏：保持原布局
- 顶栏新增旋转按钮，可在竖屏与横屏间手动切换
- 离开播放页恢复竖屏优先，避免详情页停在横屏

## v3.4.0 — 搜索排序

- 搜索页新增排序下拉：最新、播放量、评分、时长、随机
- 对应原站参数 `sort_by=post_date|video_viewed|rating|duration|pseudo_rand`
- 排序与分页、标签/分类/作者筛选可叠加，已逐项实测
- 说明：原站没有按收藏数排序，最接近的语义是「评分」

## v3.2.0 — 分页修复

- 修复搜索结果翻页 404：原站分页有两种互斥形态，混用即 404
  - 有关键词：`/search/<词>/<页>/?q=`（`q=` 必须存在且为空）
  - 只有筛选：`/search/?tag_ids=...&from_videos=<偏移>`
- 修复翻页后仍停在原滚动位置：列表视图改为持有 `ScrollController`，页码变化时回到顶部
- 修复 `_footer` 中误用旧字段 `paged` 导致的 `Undefined name` 编译错误

## v3.0.0 — 分页

- 搜索页支持分页，每页 24 条，与原站一致
- 底部页码条：上一页 / 第 X / Y 页 / 下一页，中间显示结果总数
- 点击页码可输入跳转，超出范围自动夹取
- 搜索页关闭滚动到底自动加载，避免两种翻页方式互相打断
- 新增总数解析 `parseTotalResults`，状态层记录总页数并支持 `goToPage`

## v2.8.0 — 分类排除

- 分类栏支持排除：与标签栏一致的「−」开关，已选项以红色排除态显示
- 标签与分类共用一次 `popup-video` 请求，不因多一个维度让首屏请求翻倍
- 新增 `parseCategorySlugs`，移除无调用方的 `parsePopupTags`

## v2.6.0 — 详情页重构

- 详情页参照 LoveIwara 的结构重做：封面铺底加三层渐变遮罩
- 顶部 16:9 封面卡，右下角时长角标，中央播放按钮
- 标题、观看数、时长、点赞、日期、评分横排；作者行右侧显示清晰度摘要
- 三个 Tab：详情（可展开简介 + 上传信息卡）、标签、播放（清晰度列表与直链）
- 标签与作者可点击跳转搜索页

## v2.4.0 — 三栏筛选

- 搜索页改为三栏筛选面板：标签、分类、作者，每栏独立搜索
- 关键修正：原站筛选认的是 **ID** 而非 slug（`tag_ids=all,587` 有效，`tag_ids=all,vore` 被忽略）
- 接入原站三个接口：`tags_json.php`、`categories_json.php`、`models_json.php`
- 实测：Overwatch（1）19,164 条、vore（587）2,912 条、Jackerman（639）303 条，两者叠加 70 条

## v2.2.0 — 播放器与标签筛选

- 播放器：清晰度选择、0.5x–2x 倍速、横向拖拽跳转（拖动中显示目标时间浮层）
- 搜索：标签筛选，包含标签并入搜索词，排除标签逐条读取后剔除
- 提交 `pubspec.lock` 固定依赖版本
- 说明：站点不认 `-tag`、`tags_exclude`、逗号拼接等排除参数，排除在客户端完成

## v2.0.0 — 首个可用版本

- 首次导入完整项目并跑通 GitHub Actions
- 修复工作流：`secrets` 在 `if` 中不可用，改为 job 级 `env: HAS_KEYSTORE`
- 修复 lint：删除未使用的 riverpod import、去掉多余字符串插值
- 修复单测：fixture 的 JSON-LD `<script>` 缺闭合标签，导致解析回退为 `Untitled`
- 构建产出三个 ABI 的 release APK，并附加到同名 Release

---

## 构建与发布

工作流：`.github/workflows/build-android.yml`，触发方式为 `workflow_dispatch` 或推送 `v*` 标签。

```bash
git tag v4.2.0 && git push origin v4.2.0
```

流程：`flutter pub get` → `flutter analyze` → `flutter test` → `flutter build apk --release --split-per-abi` → 上传 Artifact → 打标签时创建 Release。

签名：配置 `KEYSTORE_BASE64`、`KEYSTORE_PASSWORD`、`KEY_ALIAS`、`KEY_PASSWORD` 后使用 release 签名；未配置则回退 debug 签名，可安装但不能跨签名升级。
