import 'dart:convert';
import 'dart:io';

import '../../data/models/service_models.dart';
import '../../data/repositories/sqlite_services_repository.dart';

class YoutubeSearchResult {
  const YoutubeSearchResult({
    required this.success,
    required this.videos,
    this.requiresApiKey = false,
    this.fromCache = false,
    this.isCatalogueSearch = true,
    this.fallbackSearchUrl,
    this.message,
  });

  final bool success;
  final List<YoutubeVideoItem> videos;
  final bool requiresApiKey;
  final bool fromCache;
  final bool isCatalogueSearch;
  final String? fallbackSearchUrl;
  final String? message;
}

/// Agricultural YouTube video metadata service.
///
/// Uses the authenticated FastAPI backend (`/integrations/youtube/search`),
/// which automatically switches between YouTube Data API v3 (when
/// `YOUTUBE_API_KEY` is configured) and verified official agricultural channel
/// RSS feeds (ICAR, DD Kisan, FAO, MPKV Rahuri, Agrowon) when keyless.
/// Also supports direct YouTube RSS fallback, SQLite offline caching,
/// YouTube oEmbed metadata lookup, and direct YouTube search link fallback.
class YoutubeVideoService {
  YoutubeVideoService({
    String? backendUrl,
    String? backendToken,
    this.servicesRepository,
    this.timeout = const Duration(seconds: 15),
  })  : backendUrl = (backendUrl ??
                const String.fromEnvironment(
                  'AI_BACKEND_URL',
                  defaultValue: 'http://127.0.0.1:8000',
                ))
            .replaceAll(RegExp(r'/$'), ''),
        backendToken = backendToken ??
            const String.fromEnvironment(
              'AI_BACKEND_TOKEN',
              defaultValue: 'krishiveda-local-dev-token',
            );

  static const List<({String channelId, String name, String lang})>
      officialChannels = <({String channelId, String name, String lang})>[
    (channelId: 'UCaF5Hzu9VNGEym3Nz00LU1Q', name: 'ICAR India', lang: 'en'),
    (channelId: 'UCtu8MkufmVgxS8_Ocl7mMig', name: 'FAO (United Nations)', lang: 'en'),
    (channelId: 'UCnDfmcUyhgJp6xC1LmBLfUg', name: 'DD Kisan', lang: 'hi'),
    (channelId: 'UCvQZJjW9d5BqLUWhvpSbmjQ', name: 'MPKV Rahuri', lang: 'mr'),
    (channelId: 'UC-sr8hmR882HCdFxRLAy12g', name: 'Agrowon Digital', lang: 'mr'),
  ];

  final String backendUrl;
  final String backendToken;
  final SqliteServicesRepository? servicesRepository;
  final Duration timeout;

  static String buildYoutubeSearchUrl(String query) {
    return Uri.https(
      'www.youtube.com',
      '/results',
      <String, String>{'search_query': '${query.trim()} agriculture farming'},
    ).toString();
  }

  Future<YoutubeSearchResult> searchVideos({
    required String query,
    String languageCode = 'en',
    int maxResults = 6,
  }) async {
    final String cleanQuery = query.trim();
    if (cleanQuery.isEmpty) {
      return const YoutubeSearchResult(
        success: false,
        videos: <YoutubeVideoItem>[],
        message: 'Enter a crop, disease, irrigation, or farming topic.',
      );
    }

    final String fallbackUrl = buildYoutubeSearchUrl(cleanQuery);

    if (backendUrl.isNotEmpty && backendToken.isNotEmpty) {
      final HttpClient client = HttpClient()..connectionTimeout = timeout;
      try {
        final Uri uri = Uri.parse('$backendUrl/integrations/youtube/search').replace(
          queryParameters: <String, String>{
            'q': cleanQuery,
            'language': _normalizeLang(languageCode),
            'max_results': '$maxResults',
          },
        );
        final HttpClientRequest req = await client.getUrl(uri).timeout(timeout);
        req.headers.set('Authorization', 'Bearer $backendToken');
        final HttpClientResponse resp = await req.close().timeout(timeout);
        final String body = await resp.transform(utf8.decoder).join().timeout(timeout);

        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          final Map<String, dynamic> data =
              jsonDecode(body) as Map<String, dynamic>;
          final DateTime now = DateTime.now().toUtc();
          final DateTime expires = now.add(const Duration(hours: 24));
          final List<dynamic> raw =
              (data['videos'] as List<dynamic>?) ?? const <dynamic>[];
          final List<YoutubeVideoItem> items = raw
              .whereType<Map<String, dynamic>>()
              .map((Map<String, dynamic> v) {
            return YoutubeVideoItem(
              videoId: (v['video_id'] as String?) ?? '',
              title: (v['title'] as String?) ?? '',
              description: (v['description'] as String?) ?? '',
              thumbnailUrl: (v['thumbnail_url'] as String?) ?? '',
              channelName: (v['channel_name'] as String?) ?? '',
              publishedAt: (v['published_at'] as String?) ?? '',
              videoUrl: (v['video_url'] as String?) ?? '',
              duration: v['duration'] as String?,
              languageCode: (v['language_code'] as String?) ?? _normalizeLang(languageCode),
              queryTag: cleanQuery,
              isCredibleInstitution: v['is_credible_institution'] == true,
              fetchedAt: now,
              expiresAt: expires,
            );
          }).where((YoutubeVideoItem v) => v.videoId.isNotEmpty).toList();

          if (servicesRepository != null && items.isNotEmpty) {
            await servicesRepository!.upsertYoutubeVideos(items);
          }

          if (items.isNotEmpty) {
            return YoutubeSearchResult(
              success: true,
              videos: items,
              isCatalogueSearch: data['is_catalogue_search'] == true,
              fallbackSearchUrl: (data['fallback_search_url'] as String?) ?? fallbackUrl,
              message: data['metadata_only_notice'] as String?,
            );
          }
        }
      } catch (_) {
        // Fall through to direct RSS / local SQLite cache.
      } finally {
        client.close(force: true);
      }
    }

    // Direct keyless RSS fallback when backend is unreachable
    final List<YoutubeVideoItem> directRss = await _fetchDirectOfficialRss(
      query: cleanQuery,
      languageCode: languageCode,
      maxResults: maxResults,
    );
    if (directRss.isNotEmpty) {
      if (servicesRepository != null) {
        await servicesRepository!.upsertYoutubeVideos(directRss);
      }
      return YoutubeSearchResult(
        success: true,
        videos: directRss,
        isCatalogueSearch: true,
        fallbackSearchUrl: fallbackUrl,
        message:
            'Retrieved metadata from official agricultural YouTube RSS feeds. Video contents were not watched or analyzed.',
      );
    }

    return _fallbackCache(
      query: cleanQuery,
      languageCode: languageCode,
      fallbackSearchUrl: fallbackUrl,
      message:
          'Offline or YouTube feeds unavailable. Showing cached agricultural video metadata or direct search link.',
    );
  }

  /// Retrieves official YouTube oEmbed metadata for a known YouTube watch URL.
  Future<Map<String, String>?> fetchOembedMetadata(String videoUrl) async {
    final HttpClient client = HttpClient()..connectionTimeout = timeout;
    try {
      final Uri uri = Uri.https(
        'www.youtube.com',
        '/oembed',
        <String, String>{'url': videoUrl.trim(), 'format': 'json'},
      );
      final HttpClientRequest req = await client.getUrl(uri).timeout(timeout);
      final HttpClientResponse resp = await req.close().timeout(timeout);
      if (resp.statusCode != 200) return null;
      final String body = await resp.transform(utf8.decoder).join().timeout(timeout);
      final Map<String, dynamic> data = jsonDecode(body) as Map<String, dynamic>;
      return <String, String>{
        'title': (data['title'] ?? '').toString(),
        'channel_name': (data['author_name'] ?? '').toString(),
        'thumbnail_url': (data['thumbnail_url'] ?? '').toString(),
        'video_url': videoUrl.trim(),
      };
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<List<YoutubeVideoItem>> _fetchDirectOfficialRss({
    required String query,
    required String languageCode,
    required int maxResults,
  }) async {
    final String normLang = _normalizeLang(languageCode);
    final List<({String channelId, String name, String lang})> ordered =
        List<({String channelId, String name, String lang})>.from(officialChannels)
          ..sort((a, b) => (a.lang == normLang ? 0 : 1).compareTo(b.lang == normLang ? 0 : 1));

    final List<YoutubeVideoItem> all = <YoutubeVideoItem>[];
    final Set<String> seen = <String>{};
    final DateTime now = DateTime.now().toUtc();
    final DateTime expires = now.add(const Duration(hours: 24));
    final RegExp entryRe = RegExp(r'<entry>([\s\S]*?)</entry>');
    final RegExp vidRe = RegExp(r'<yt:videoId>([^<]+)</yt:videoId>');
    final RegExp titleRe = RegExp(r'<title>([^<]+)</title>');
    final RegExp pubRe = RegExp(r'<published>([^<]+)</published>');
    final RegExp descRe = RegExp(r'<media:description>([\s\S]*?)</media:description>');

    for (final ({String channelId, String name, String lang}) ch in ordered.take(3)) {
      final HttpClient client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      try {
        final Uri uri = Uri.https(
          'www.youtube.com',
          '/feeds/videos.xml',
          <String, String>{'channel_id': ch.channelId},
        );
        final HttpClientRequest req = await client.getUrl(uri).timeout(const Duration(seconds: 8));
        final HttpClientResponse resp = await req.close().timeout(const Duration(seconds: 8));
        if (resp.statusCode != 200) continue;
        final String xml = await resp.transform(utf8.decoder).join().timeout(const Duration(seconds: 8));
        for (final RegExpMatch m in entryRe.allMatches(xml)) {
          final String block = m.group(1) ?? '';
          final String? vid = vidRe.firstMatch(block)?.group(1)?.trim();
          if (vid == null || vid.isEmpty || !seen.add(vid)) continue;
          final String title = _unescapeXml(titleRe.firstMatch(block)?.group(1) ?? '');
          final String pub = pubRe.firstMatch(block)?.group(1)?.trim() ?? '';
          final String desc = _unescapeXml(descRe.firstMatch(block)?.group(1) ?? '');
          all.add(
            YoutubeVideoItem(
              videoId: vid,
              title: title,
              description: desc.length > 400 ? desc.substring(0, 400) : desc,
              thumbnailUrl: 'https://i.ytimg.com/vi/$vid/hqdefault.jpg',
              channelName: ch.name,
              publishedAt: pub,
              videoUrl: 'https://www.youtube.com/watch?v=$vid',
              languageCode: ch.lang,
              queryTag: query,
              isCredibleInstitution: true,
              fetchedAt: now,
              expiresAt: expires,
            ),
          );
        }
      } catch (_) {
        // Skip failing feed without failing others.
      } finally {
        client.close(force: true);
      }
    }

    if (all.isEmpty) return const <YoutubeVideoItem>[];
    final List<String> tokens =
        query.toLowerCase().split(RegExp(r'\s+')).where((t) => t.length >= 2).toList();
    all.sort((YoutubeVideoItem a, YoutubeVideoItem b) {
      int score(YoutubeVideoItem v) {
        final String hay = '${v.title} ${v.description} ${v.channelName}'.toLowerCase();
        final int hits = tokens.where((t) => hay.contains(t)).length;
        return hits * 10 + (v.languageCode == normLang ? 2 : 0);
      }
      return score(b).compareTo(score(a));
    });
    return all.take(maxResults).toList();
  }

  Future<YoutubeSearchResult> recommendForFarmer({
    List<String> activeCrops = const <String>[],
    List<String> activeTasks = const <String>[],
    String? diseaseHint,
    String languageCode = 'en',
  }) {
    final String topic;
    if (diseaseHint != null && diseaseHint.trim().isNotEmpty) {
      topic = '$diseaseHint organic treatment';
    } else if (activeCrops.isNotEmpty) {
      topic = '${activeCrops.first} farming irrigation soil management';
    } else if (activeTasks.isNotEmpty) {
      topic = activeTasks.first;
    } else {
      topic = 'sustainable organic farming soil health';
    }
    return searchVideos(query: topic, languageCode: languageCode);
  }

  Future<YoutubeSearchResult> _fallbackCache({
    required String query,
    required String languageCode,
    required String fallbackSearchUrl,
    String? message,
  }) async {
    if (servicesRepository == null) {
      return YoutubeSearchResult(
        success: false,
        videos: const <YoutubeVideoItem>[],
        isCatalogueSearch: true,
        fallbackSearchUrl: fallbackSearchUrl,
        message: message,
      );
    }
    final List<YoutubeVideoItem> cached =
        await servicesRepository!.listCachedYoutubeVideos(
      queryTag: query,
      languageCode: _normalizeLang(languageCode),
    );
    return YoutubeSearchResult(
      success: cached.isNotEmpty,
      videos: cached,
      fromCache: true,
      isCatalogueSearch: true,
      fallbackSearchUrl: fallbackSearchUrl,
      message: message ?? 'Showing cached agricultural video metadata.',
    );
  }

  String _normalizeLang(String code) {
    final String c = code.trim().toLowerCase();
    if (c == 'hi' || c == 'mr') return c;
    return 'en';
  }

  String _unescapeXml(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .trim();
}
