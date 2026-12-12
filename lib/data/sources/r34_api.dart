import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:html/parser.dart' as html_parser;

import '../models/feed_query.dart';
import '../models/video_detail.dart';
import '../models/video_model.dart';
import 'r34_parser.dart';

class R34ApiException implements Exception {
  R34ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class FeedPage {
  const FeedPage({
    required this.items,
    required this.hasMore,
    this.total = 0,
  });

  final List<VideoModel> items;
  final bool hasMore;

  /// Everything the filter matches, so the UI can show a page count.
  final int total;
}

/// What a single video carries: used by the client-side exclude filters.
class VideoFacets {
  const VideoFacets({required this.tags, required this.categories});

  final Set<String> tags;
  final Set<String> categories;
}

/// Talks to the public HTML pages of the site and hands them to the parser.
class R34Api {
  R34Api({Dio? dio, this.baseUrl = defaultBaseUrl})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 20),
                responseType: ResponseType.plain,
                headers: requestHeaders,
              ),
            );

  static const String mobileUserAgent =
      'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

  static const Map<String, String> requestHeaders = {
    'User-Agent': mobileUserAgent,
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.9',
  };

  static const Map<String, String> mediaHeaders = {
    'User-Agent': mobileUserAgent,
    'Referer': '$defaultBaseUrl/',
  };

  static const int pageSize = 24;

  final String baseUrl;
  final Dio _dio;

  Future<FeedPage> fetchFeed(FeedQuery query, int page) async {
    final html = await _getHtml(query.pathForPage(page));
    final items = parseListing(html, baseUrl: baseUrl);
    return FeedPage(
      items: items,
      hasMore: items.length >= pageSize,
      total: parseTotalResults(html),
    );
  }

  /// Looks up tags / categories / artists by name, the same endpoints the
  /// site's own filter panel searches.
  Future<List<FilterTerm>> searchFilterTerms(
    FilterTermKind kind,
    String query,
  ) async {
    final path = switch (kind) {
      FilterTermKind.tag => '/tags_json.php',
      FilterTermKind.category => '/categories_json.php',
      FilterTermKind.model => '/models_json.php',
    };
    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters: {
        'advanced_search': 'true',
        if (kind == FilterTermKind.tag) 'id': 'true',
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    final body = await _getHtml(uri.toString());
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) return const <FilterTerm>[];
    final items = decoded['items'];
    if (items is! List) return const <FilterTerm>[];
    final terms = <FilterTerm>[];
    for (final item in items) {
      if (item is! Map) continue;
      final id = '${item['id'] ?? ''}'.trim();
      final title = '${item['title'] ?? ''}'.trim();
      if (id.isEmpty || title.isEmpty) continue;
      terms.add(
        FilterTerm(
          id: id,
          title: title,
          total: parseCompactInt('${item['total'] ?? ''}'),
        ),
      );
    }
    return terms;
  }

  Future<VideoDetail> fetchDetail(String pageUrl) async {
    final uri = Uri.tryParse(pageUrl.trim());
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw R34ApiException('详情地址无效：$pageUrl');
    }
    final html = await _getHtml(uri.toString());
    final detail =
        parseDetail(html, pageUrl: uri.toString(), baseUrl: baseUrl);
    if (detail.sources.isEmpty) {
      throw R34ApiException('已打开详情页，但没有解析到视频地址（可能需要登录或页面结构变了）');
    }
    return detail;
  }

  /// Tag and category slugs of one video, read from the light popup fragment.
  ///
  /// The site ignores every exclude-style query parameter, so this is the only
  /// reliable way to know what a card carries before hiding it. One request
  /// feeds both filters.
  Future<VideoFacets> fetchVideoFacets(String pageUrl) async {
    final id = _videoIdOf(pageUrl);
    if (id.isEmpty) {
      throw R34ApiException('无法从地址解析视频 ID：$pageUrl');
    }
    final html = await _getHtml('/popup-video/$id/?popup_id=1');
    final document = html_parser.parse(html);
    return VideoFacets(
      tags: parseTags(document).map(tagSlug).toSet(),
      categories: parseCategorySlugs(document),
    );
  }

  static String _videoIdOf(String pageUrl) {
    final byPath = RegExp(r'/video/(\d+)').firstMatch(pageUrl);
    if (byPath != null) return byPath.group(1)!;
    final byPopup = RegExp(r'popup-video/(\d+)').firstMatch(pageUrl);
    if (byPopup != null) return byPopup.group(1)!;
    return '';
  }

  Future<String> _getHtml(String pathOrUrl) async {
    try {
      final response = await _dio.get<String>(pathOrUrl);
      final html = response.data ?? '';
      if (response.statusCode != 200 || html.trim().isEmpty) {
        throw R34ApiException('站点返回空页面（HTTP ${response.statusCode}）');
      }
      if (_looksLikeChallenge(html)) {
        throw R34ApiException('站点返回了反爬验证页，稍后重试');
      }
      return html;
    } on DioException catch (error) {
      throw R34ApiException(_describe(error));
    }
  }

  bool _looksLikeChallenge(String html) {
    final lower = html.toLowerCase();
    return lower.contains('ddos-guard') && lower.contains('checking your browser');
  }

  String _describe(DioException error) {
    final status = error.response?.statusCode;
    if (status == 403) return '站点返回 403：这次请求被拦截（反爬或地区限制）';
    if (status == 404) return '页面不存在（404）';
    if (status != null && status >= 500) return '站点服务异常（HTTP $status）';
    if (status != null) return '请求失败（HTTP $status）';

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return '请求超时，检查网络后重试';
      case DioExceptionType.connectionError:
        return '无法连接站点，检查网络或代理';
      default:
        return '网络请求失败：${error.message ?? error.type.name}';
    }
  }
}
