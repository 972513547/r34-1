import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../models/video_detail.dart';
import '../models/video_model.dart';

const String defaultBaseUrl = 'https://rule34video.com';

/// Tag names from a detail or popup page, download links skipped.
List<String> parseTags(Document document) {
  final tags = <String>[];
  for (final node in document.querySelectorAll('a.tag_item')) {
    if (node.classes.contains('tag_item_download')) continue;
    final text = node.text.trim();
    if (text.isNotEmpty && !tags.contains(text)) tags.add(text);
  }
  return tags;
}

/// Category slugs (`/categories/<slug>/`) shown as pills on the video page.
Set<String> parseCategorySlugs(Document document) {
  final slugs = <String>{};
  for (final node in document.querySelectorAll('a[href*="/categories/"]')) {
    final href = node.attributes['href'] ?? '';
    final uri = Uri.tryParse(href);
    if (uri == null) continue;
    final segments = uri.pathSegments;
    final index = segments.indexOf('categories');
    if (index < 0 || index + 1 >= segments.length) continue;
    final slug = segments[index + 1].trim().toLowerCase();
    if (slug.isNotEmpty) slugs.add(slug);
  }
  return slugs;
}

/// Total videos the current filter matches, as the listing block reports it.
int parseTotalResults(String html) {
  final document = html_parser.parse(html);
  final block = document.querySelector('[data-total]');
  final total = parseCompactInt(block?.attributes['data-total'] ?? '');
  if (total > 0) return total;
  final text = document.querySelector('.total_results')?.text ?? '';
  return parseCompactInt(text);
}

/// Parses one listing page (`/latest-updates/`, `/search/<q>/`, `/tags/<tag>/`).
List<VideoModel> parseListing(String html, {String baseUrl = defaultBaseUrl}) {
  final document = html_parser.parse(html);
  final items = <VideoModel>[];
  final seen = <String>{};

  for (final node in document.querySelectorAll('div.item.thumb')) {
    final item = _parseCard(node, baseUrl);
    if (item == null) continue;
    if (!seen.add(item.id)) continue;
    items.add(item);
  }
  return items;
}

VideoModel? _parseCard(Element node, String baseUrl) {
  final link =
      node.querySelector('a.th') ?? node.querySelector('a[href*="/video/"]');
  final href = (link?.attributes['href'] ?? '').trim();
  if (href.isEmpty) return null;

  final id = (node.attributes['data-video-card-id'] ?? _videoIdFromUrl(href))
      .trim();
  if (id.isEmpty) return null;

  final img = node.querySelector('img');
  final thumbnail = _firstImageUrl([
    img?.attributes['src'] ?? '',
    img?.attributes['data-rd-src'] ?? '',
    img?.attributes['data-rd-jpg'] ?? '',
  ]);
  final title = _firstNonEmpty([
    node.querySelector('.thumb_title')?.text ?? '',
    link?.attributes['title'] ?? '',
    img?.attributes['alt'] ?? '',
  ]).trim();

  final ratingText = node.querySelector('.rating')?.text ?? '';
  final viewNode = node.querySelector('.video-views-count');

  return VideoModel(
    id: id,
    title: title.isEmpty ? 'Untitled' : title,
    detailUrl: _absoluteUrl(href, baseUrl),
    thumbnailUrl: _absoluteUrl(thumbnail, baseUrl),
    duration: (node.querySelector('.time')?.text ?? '').trim(),
    views: parseCompactInt(_firstNonEmpty([
      viewNode?.attributes['title'] ?? '',
      viewNode?.text ?? '',
    ])),
    ratingPercent: _firstNumber(ratingText),
    votes: _votesFromText(ratingText),
    comments: parseCompactInt(node.querySelector('.video-comments-count')?.text ?? ''),
    addedText: (node.querySelector('.added')?.text ?? '').trim(),
    badges: _badgesOf(node),
    isHd: node.querySelector('.quality') != null,
  );
}

List<String> _badgesOf(Element node) {
  final block = node.querySelector('.img');
  if (block == null) return const <String>[];
  final badges = <String>[];
  for (final child in block.children) {
    if (child.classes.contains('quality') ||
        child.classes.contains('time') ||
        child.classes.contains('sound')) {
      continue;
    }
    final text = child.text.trim();
    if (text.isNotEmpty) badges.add(text);
  }
  return badges;
}

/// Parses the detail page: JSON-LD metadata, flashvars quality list, tags.
VideoDetail parseDetail(  String html, {
  required String pageUrl,
  String baseUrl = defaultBaseUrl,
}) {
  final document = html_parser.parse(html);
  final jsonLd = _findVideoObject(document);
  final flashvars = parseFlashvars(html);

  final title = _firstNonEmpty([
    '${jsonLd['name'] ?? ''}',
    document.querySelector('h1.title_video')?.text ?? '',
    document.querySelector('meta[property="og:title"]')?.attributes['content'] ?? '',
  ]).trim();

  final metaItems = document
      .querySelectorAll('.vp-meta .item_info')
      .map((e) => e.text.trim())
      .where((t) => t.isNotEmpty)
      .toList();

  var durationSeconds = parseIsoDuration('${jsonLd['duration'] ?? ''}');
  if (durationSeconds == 0) {
    for (final item in metaItems) {
      final seconds = parseClockSeconds(item);
      if (seconds > 0) {
        durationSeconds = seconds;
        break;
      }
    }
  }

  var views = _interactionCount(jsonLd, 'WatchAction');
  if (views == 0) {
    for (final item in metaItems) {
      final count = _parenInt(item);
      if (count > 0) {
        views = count;
        break;
      }
    }
  }

  final ratingText = document.querySelector('.voters')?.text ?? '';

  final description = _cleanText(
    _firstNonEmpty([
      document.querySelector('.vp-desc')?.text ?? '',
      '${jsonLd['description'] ?? ''}',
    ]),
  );

  final thumbnail = _firstNonEmpty([
    '${jsonLd['thumbnailUrl'] ?? ''}',
    document.querySelector('meta[property="og:image"]')?.attributes['content'] ?? '',
    flashvars['preview_url'] ?? '',
  ]);

  final tags = parseTags(document);

  final models = <String>[];
  for (final node
      in document.querySelectorAll('#tab_video_info a[href*="/models/"]')) {
    final text = node.text.trim();
    if (text.isNotEmpty && !models.contains(text)) models.add(text);
  }

  final uploader = _firstNonEmpty([
    document.querySelector('.vp-credits a[href*="/members/"]')?.text ?? '',
    flashvars['video_models'] ?? '',
  ]).trim();

  return VideoDetail(
    id: _videoIdFromUrl(pageUrl),
    pageUrl: pageUrl,
    title: title.isEmpty ? 'Untitled' : title,
    description: description,
    thumbnailUrl: _absoluteUrl(thumbnail, baseUrl),
    duration: durationSeconds > 0 ? formatClock(durationSeconds) : '',
    durationSeconds: durationSeconds,
    uploadDate: '${jsonLd['uploadDate'] ?? ''}'.trim(),
    views: views,
    likes: _interactionCount(jsonLd, 'LikeAction'),
    ratingPercent: _firstNumber(ratingText),
    votes: _votesFromText(ratingText),
    tags: tags,
    models: models,
    uploader: uploader,
    sources: sourcesFromFlashvars(flashvars),
  );
}

/// The player config is an inline `var flashvars = { ... };` object with
/// single-quoted values, so it is scanned rather than executed.
Map<String, String> parseFlashvars(String html) {
  final block =
      RegExp(r'var\s+flashvars\s*=\s*\{(.*?)\};', dotAll: true).firstMatch(html);
  if (block == null) return const <String, String>{};

  final body = block.group(1) ?? '';
  final values = <String, String>{};
  for (final match
      in RegExp(r"(\w+)\s*:\s*'((?:\\.|[^'])*)'").allMatches(body)) {
    final key = match.group(1);
    final value = match.group(2);
    if (key == null || value == null) continue;
    values[key] = value.replaceAll(r"\'", "'");
  }
  return values;
}

List<VideoSource> sourcesFromFlashvars(Map<String, String> flashvars) {
  final sources = <VideoSource>[];

  void add(String urlKey, String labelKey, String fallbackLabel) {
    final url = (flashvars[urlKey] ?? '').trim();
    if (!url.startsWith('http')) return;
    final label = (flashvars[labelKey] ?? '').trim();
    sources.add(VideoSource(label: label.isEmpty ? fallbackLabel : label, url: url));
  }

  add('video_url', 'video_url_text', '默认');
  add('video_alt_url', 'video_alt_url_text', '480p');
  add('video_alt_url2', 'video_alt_url2_text', '720p');
  add('video_alt_url3', 'video_alt_url3_text', '1080p');

  sources.sort((a, b) => _qualityRank(a.label).compareTo(_qualityRank(b.label)));
  return sources;
}

int _qualityRank(String label) {
  final match = RegExp(r'(\d+)').firstMatch(label);
  return match == null ? 0 : int.tryParse(match.group(1)!) ?? 0;
}

Map<String, dynamic> _findVideoObject(Document document) {
  for (final script
      in document.querySelectorAll('script[type="application/ld+json"]')) {
    final raw = script.text.trim();
    if (raw.isEmpty) continue;
    try {
      final decoded = jsonDecode(raw);
      final found = _findVideoObjectIn(decoded);
      if (found != null) return found;
    } catch (_) {
      continue;
    }
  }
  return const <String, dynamic>{};
}

Map<String, dynamic>? _findVideoObjectIn(Object? node) {
  if (node is Map<String, dynamic>) {
    final type = node['@type'];
    if (type == 'VideoObject' ||
        (type is List && type.contains('VideoObject'))) {
      return node;
    }
    for (final value in node.values) {
      final found = _findVideoObjectIn(value);
      if (found != null) return found;
    }
  } else if (node is List) {
    for (final value in node) {
      final found = _findVideoObjectIn(value);
      if (found != null) return found;
    }
  }
  return null;
}

int _interactionCount(Map<String, dynamic> jsonLd, String action) {
  final stats = jsonLd['interactionStatistic'];
  if (stats is! List) return 0;
  for (final entry in stats) {
    if (entry is! Map<String, dynamic>) continue;
    final type = '${entry['interactionType'] ?? ''}';
    if (type.endsWith(action)) {
      return parseCompactInt('${entry['userInteractionCount'] ?? ''}');
    }
  }
  return 0;
}

/// Parses `107`, `1,384`, `1.4K`, `22M` into an integer.
int parseCompactInt(String raw) {
  final match = RegExp(r'([\d][\d,.]*)\s*([KkMmBb]?)').firstMatch(raw);
  if (match == null) return 0;
  var digits = match.group(1)!.replaceAll(',', '');
  if (digits.endsWith('.')) digits = digits.substring(0, digits.length - 1);
  final value = double.tryParse(digits) ?? 0;
  final suffix = (match.group(2) ?? '').toLowerCase();
  switch (suffix) {
    case 'k':
      return (value * 1000).round();
    case 'm':
      return (value * 1000000).round();
    case 'b':
      return (value * 1000000000).round();
    default:
      return value.round();
  }
}

int parseIsoDuration(String raw) {
  final match =
      RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?').firstMatch(raw.trim());
  if (match == null) return 0;
  final hours = int.tryParse(match.group(1) ?? '') ?? 0;
  final minutes = int.tryParse(match.group(2) ?? '') ?? 0;
  final seconds = int.tryParse(match.group(3) ?? '') ?? 0;
  return hours * 3600 + minutes * 60 + seconds;
}

int parseClockSeconds(String raw) {
  final match = RegExp(r'^(\d+):(\d{1,2})(?::(\d{1,2}))?$').firstMatch(raw.trim());
  if (match == null) return 0;
  final first = int.tryParse(match.group(1)!) ?? 0;
  final second = int.tryParse(match.group(2)!) ?? 0;
  final third = int.tryParse(match.group(3) ?? '') ?? 0;
  if (match.group(3) == null) return first * 60 + second;
  return first * 3600 + second * 60 + third;
}

String formatClock(int totalSeconds) {
  final seconds = totalSeconds % 60;
  final minutes = (totalSeconds ~/ 60) % 60;
  final hours = totalSeconds ~/ 3600;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$mm:$ss' : '$minutes:$ss';
}

String _videoIdFromUrl(String url) {
  final segments = Uri.tryParse(url)?.pathSegments ?? const <String>[];
  for (var i = 0; i < segments.length - 1; i++) {
    if (segments[i] == 'video') return segments[i + 1];
  }
  return '';
}

String _absoluteUrl(String raw, String baseUrl) {
  final value = raw.trim();
  if (value.isEmpty) return '';
  if (value.startsWith('http://') || value.startsWith('https://')) return value;
  if (value.startsWith('//')) return 'https:$value';
  if (value.startsWith('/')) return '$baseUrl$value';
  return '$baseUrl/$value';
}

String _firstNonEmpty(List<String> candidates) {
  for (final candidate in candidates) {
    if (candidate.trim().isNotEmpty) return candidate;
  }
  return '';
}

/// Lazy cards keep a `data:` placeholder in `src`, so only real paths count.
String _firstImageUrl(List<String> candidates) {
  for (final candidate in candidates) {
    final value = candidate.trim();
    if (value.startsWith('http://') ||
        value.startsWith('https://') ||
        value.startsWith('//') ||
        value.startsWith('/')) {
      return value;
    }
  }
  return '';
}

double _firstNumber(String raw) {
  final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(raw);
  return match == null ? 0 : double.tryParse(match.group(1)!) ?? 0;
}

int _votesFromText(String raw) => _parenInt(raw);

/// Exact integer inside parentheses, e.g. `0% (1)` or `1.4K (1,384)`.
int _parenInt(String raw) {
  final match = RegExp(r'\(([\d.,]+)\)').firstMatch(raw);
  if (match == null) return 0;
  final digits = match.group(1)!.replaceAll(RegExp(r'[^\d]'), '');
  if (digits.isEmpty) return 0;
  return int.tryParse(digits) ?? 0;
}

String _cleanText(String raw) => raw.replaceAll(RegExp(r'\s+'), ' ').trim();
