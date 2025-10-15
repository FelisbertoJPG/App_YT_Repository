import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/youtube_item.dart';

class YoutubeService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://www.googleapis.com/youtube/v3/',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  String get _apiKey => dotenv.env['YT_API_KEY'] ?? '';
  String get _channelIdEnv => dotenv.env['CHANNEL_ID'] ?? '';
  String get _handleEnv => dotenv.env['CHANNEL_HANDLE'] ?? '';

  String? _resolvedChannelId; // cache simples

  /// Resolve o channelId:
  /// 1) CHANNEL_ID direto; 2) channels.list(forHandle); 3) fallback search.list(type=channel).
  Future<String> _ensureChannelId() async {
    if (_resolvedChannelId != null) return _resolvedChannelId!;
    if (_apiKey.isEmpty) throw Exception('Defina YT_API_KEY no .env');

    if (_channelIdEnv.isNotEmpty) {
      _resolvedChannelId = _channelIdEnv;
      return _resolvedChannelId!;
    }

    if (_handleEnv.isNotEmpty) {
      final handle = _handleEnv.trim().startsWith('@')
          ? _handleEnv.trim()
          : '@${_handleEnv.trim()}';

      // Tenta API moderna
      try {
        final resp = await _dio.get('channels', queryParameters: {
          'part': 'id',
          'forHandle': handle,
          'key': _apiKey,
        });
        final items = (resp.data['items'] as List?) ?? const [];
        if (items.isNotEmpty) {
          _resolvedChannelId = items.first['id'] as String;
          return _resolvedChannelId!;
        }
      } catch (_) {/* fallback abaixo */ }

      // Fallback universal
      final searchResp = await _dio.get('search', queryParameters: {
        'part': 'snippet',
        'q': handle,
        'type': 'channel',
        'maxResults': 5,
        'key': _apiKey,
      });
      final sitems =
          (searchResp.data['items'] as List?)?.cast<Map<String, dynamic>>() ??
              const [];
      if (sitems.isEmpty) throw Exception('Canal não encontrado para $handle');

      final id =
      (sitems.first['id'] as Map<String, dynamic>)['channelId'] as String;
      _resolvedChannelId = id;
      return id;
    }

    throw Exception('Defina CHANNEL_ID ou CHANNEL_HANDLE no .env');
  }

  /// Lista vídeos/lives recentes (ordem decrescente por data).
  Future<List<YoutubeItem>> fetchLatest({int max = 20}) async {
    final channelId = await _ensureChannelId();

    // 1) Buscar IDs recentes + flag live/upcoming no snippet
    final searchResp = await _dio.get('search', queryParameters: {
      'part': 'snippet',
      'channelId': channelId,
      'maxResults': max,
      'order': 'date',
      'type': 'video',
      'key': _apiKey,
    });

    final items =
        (searchResp.data['items'] as List?)?.cast<Map<String, dynamic>>() ??
            const [];
    if (items.isEmpty) return <YoutubeItem>[];

    final ids = <String>[];
    final liveFlags = <String, String>{}; // videoId -> none|live|upcoming
    for (final e in items) {
      final id = (e['id'] as Map<String, dynamic>)['videoId'] as String?;
      if (id == null) continue;
      ids.add(id);
      final lbc = (e['snippet'] as Map<String, dynamic>)['liveBroadcastContent']
      as String? ??
          'none';
      liveFlags[id] = lbc;
    }

    // 2) Detalhes dos vídeos (publicação, thumbs e liveStreamingDetails)
    final videosResp = await _dio.get('videos', queryParameters: {
      'part': 'snippet,liveStreamingDetails',
      'id': ids.join(','),
      'key': _apiKey,
    });

    final vitems =
        (videosResp.data['items'] as List?)?.cast<Map<String, dynamic>>() ??
            const [];

    final result = <YoutubeItem>[];
    for (final v in vitems) {
      final id = v['id'] as String;
      final sn = v['snippet'] as Map<String, dynamic>;
      final thumbs = sn['thumbnails'] as Map<String, dynamic>;
      final thumb =
      (thumbs['high'] ?? thumbs['medium'] ?? thumbs['default'])
      as Map<String, dynamic>;
      final publishedAt =
      DateTime.parse(sn['publishedAt'] as String).toLocal();

      final lbc = liveFlags[id] ?? 'none'; // none|live|upcoming
      final lsd = v['liveStreamingDetails'] as Map<String, dynamic>?;

      // Corrigido: "ao vivo agora" somente se não houver actualEndTime
      final isLiveNow = (lbc == 'live') ||
          (lsd != null &&
              lsd['actualStartTime'] != null &&
              lsd['actualEndTime'] == null);

      result.add(YoutubeItem(
        id: id,
        title: sn['title'] as String,
        thumbnailUrl: thumb['url'] as String,
        publishedAt: publishedAt,
        isLive: isLiveNow,
      ));
    }

    result.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return result;
  }
}
