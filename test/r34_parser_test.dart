import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:r34_client/data/models/feed_query.dart';
import 'package:r34_client/data/sources/r34_parser.dart';

void main() {
  final listingHtml = File('test/fixtures/listing.html').readAsStringSync();
  final detailHtml = File('test/fixtures/detail.html').readAsStringSync();

  group('parseListing', () {
    final items = parseListing(listingHtml);

    test('reads both cards', () {
      expect(items, hasLength(2));
      expect(items.map((e) => e.id), ['4775885', '4775870']);
    });

    test('reads card fields', () {
      final first = items.first;
      expect(first.title, 'Roleplay with Futa Wife 2');
      expect(first.duration, '1:18');
      expect(first.views, 107);
      expect(first.isHd, isTrue);
      expect(first.badges, contains('Futa'));
      expect(
        first.detailUrl,
        'https://rule34video.com/video/4775885/roleplay-with-futa-wife-2/',
      );
      expect(
        first.thumbnailUrl,
        'https://rule34video.com/contents/videos_screenshots/4775000/4775885/336x189/7.jpg',
      );

      final second = items[1];
      expect(
        second.title,
        '(Quickie) Monster Fucked: Surprise! My friends roommate is an Oni!',
      );
      expect(second.duration, '1:14');
      expect(second.views, 999);
    });
  });

  group('parseDetail', () {
    final detail = parseDetail(
      detailHtml,
      pageUrl:
          'https://rule34video.com/video/4775885/roleplay-with-futa-wife-2/',
    );

    test('reads metadata', () {
      expect(detail.id, '4775885');
      expect(detail.title, 'Roleplay with Futa Wife 2');
      expect(detail.duration, '1:18');
      expect(detail.durationSeconds, 78);
      expect(detail.views, 1384);
      expect(detail.likes, 1);
      expect(detail.uploadDate, '2026-12-12');
      expect(detail.description, ':3');
    });

    test('reads tags, artist and uploader', () {
      expect(detail.tags, contains('feminization'));
      expect(detail.tags, contains('small penis humiliation'));
      expect(detail.models, contains('FutaGeneration'));
      expect(detail.uploader, 'futageneration');
    });

    test('builds quality list in ascending order', () {
      expect(
        detail.sources.map((s) => s.label).toList(),
        ['360p', '480p', '720p', '1080p'],
      );
      expect(detail.sources.first.url, contains('4775885_360.mp4'));
      expect(detail.sources.last.url, contains('4775885_1080p.mp4'));
      expect(detail.bestSource?.label, '1080p');
    });
  });

  group('helpers', () {
    test('parseCompactInt', () {
      expect(parseCompactInt('107'), 107);
      expect(parseCompactInt('1,384'), 1384);
      expect(parseCompactInt('1.4K'), 1400);
      expect(parseCompactInt('22K'), 22000);
      expect(parseCompactInt('Views: 16K'), 16000);
    });

    test('parseIsoDuration and parseClockSeconds', () {
      expect(parseIsoDuration('PT0H1M18S'), 78);
      expect(parseIsoDuration('PT1H2M3S'), 3723);
      expect(parseClockSeconds('1:18'), 78);
      expect(parseClockSeconds('1:02:03'), 3723);
      expect(formatClock(78), '1:18');
      expect(formatClock(3723), '1:02:03');
    });

    test('parseFlashvars tolerates single quotes', () {
      final values = parseFlashvars(
        "var flashvars = {video_id: '42', video_url_text: '360p'};",
      );
      expect(values['video_id'], '42');
      expect(values['video_url_text'], '360p');
    });
  });

  group('FeedQuery', () {
    test('builds listing paths', () {
      expect(const FeedQuery.latest().pathForPage(1), '/latest-updates/');
      expect(const FeedQuery.latest().pathForPage(3), '/latest-updates/3/');
      expect(const FeedQuery.mostPopular().pathForPage(2), '/most-popular/2/');
      expect(const FeedQuery.topRated().pathForPage(1), '/top-rated/');
    });

    test('encodes search terms in the path with an empty q', () {
      expect(
        const FeedQuery.search('big tits').pathForPage(1),
        '/search/big+tits/?q=',
      );
      expect(
        const FeedQuery.search('hypnosis').pathForPage(4),
        '/search/hypnosis/4/?q=',
      );
    });

    test('adds the sort parameter only when it is not the default', () {
      expect(
        const FeedQuery.search('hypnosis', sort: SearchSort.mostViewed)
            .pathForPage(2),
        '/search/hypnosis/2/?q=&sort_by=video_viewed',
      );
      expect(
        const FeedQuery.search('', tagIds: ['587'], sort: SearchSort.topRated)
            .pathForPage(1),
        '/search/?tag_ids=all,587&sort_by=rating',
      );
      expect(
        const FeedQuery.search('hypnosis').pathForPage(1),
        '/search/hypnosis/?q=',
      );
    });

    test('pages filters by offset because the path page is ignored', () {
      expect(
        const FeedQuery.search('', tagIds: ['587']).pathForPage(3),
        '/search/?tag_ids=all,587&from_videos=48',
      );
      expect(
        const FeedQuery.search('cat', tagIds: ['587']).pathForPage(2),
        '/search/cat/2/?tag_ids=all,587&q=',
      );
    });

    test('slugs tags', () {
      expect(
        const FeedQuery.tag('Small Penis Humiliation').pathForPage(1),
        '/tags/small-penis-humiliation/',
      );
    });

    test('has value equality for the provider family', () {
      expect(const FeedQuery.latest(), const FeedQuery.latest());
      expect(const FeedQuery.search('a'), isNot(const FeedQuery.search('b')));
    });

    test('keeps exclude tags in equality but out of the path', () {
      const withTag = FeedQuery.search('cat', excludeTags: ['vore']);
      const withOther = FeedQuery.search('cat', excludeTags: ['gore']);
      expect(withTag.pathForPage(1), '/search/cat/?q=');
      expect(withTag, isNot(withOther));
      expect(withTag.hasExcludes, isTrue);
      expect(const FeedQuery.search('cat').hasExcludes, isFalse);
    });

    test('filters by ids the way the site does', () {
      const query = FeedQuery.search(
        'cat',
        tagIds: ['587'],
        categoryIds: ['1'],
        modelIds: ['639'],
      );
      expect(
        query.pathForPage(1),
        '/search/cat/?tag_ids=all,587&category_ids=all,1&model_ids=639&q=',
      );
      expect(
        const FeedQuery.search('', tagIds: ['587']).pathForPage(1),
        '/search/?tag_ids=all,587',
      );
    });
  });

  group('parseTotalResults', () {
    test('reads the block total and the fallback label', () {
      expect(
        parseTotalResults('<div class="fs-ui fs-list" data-total="4973">'),
        4973,
      );
      expect(parseTotalResults('<span class="total_results">(1,384)'), 1384);
      expect(parseTotalResults('<div></div>'), 0);
    });
  });

  group('parsePopupTags', () {
    test('reads tag names and skips download links', () {
      final document = html_parser.parse(
        '<div><a class="tag_item" href="/tags/vore/">vore</a>'
        '<a class="tag_item tag_item_download" href="/tags/dl/">dl</a>'
        '<a class="tag_item" href="/tags/small-penis-humiliation/">'
        'small penis humiliation</a>'
        '<a class="item video_meta_pill" href="/categories/virt-a-mate/">'
        'Virt-A-Mate</a></div>',
      );
      final tags = parseTags(document);
      expect(tags, ['vore', 'small penis humiliation']);
      expect(tags.map(tagSlug).toSet(), {
        'vore',
        'small-penis-humiliation',
      });
      expect(parseCategorySlugs(document), {'virt-a-mate'});
    });
  });
}
