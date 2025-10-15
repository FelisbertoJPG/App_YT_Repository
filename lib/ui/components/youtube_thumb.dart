import 'package:flutter/material.dart';

/// Thumbnail com fallback robusto (WEBP/JPG) para lives e VODs,
/// sem setState durante o build.
class YoutubeThumb extends StatefulWidget {
  final String videoId;
  final String primaryUrl;
  final bool isLive;

  const YoutubeThumb({
    super.key,
    required this.videoId,
    required this.primaryUrl,
    required this.isLive,
  });

  @override
  State<YoutubeThumb> createState() => _YoutubeThumbState();
}

class _YoutubeThumbState extends State<YoutubeThumb> {
  late final List<String> _candidates;
  int _i = 0;

  @override
  void initState() {
    super.initState();
    final id = widget.videoId;

    // Preferir WEBP (mais nítido em Web), depois JPG.
    final liveWebp = [
      'https://i.ytimg.com/vi_webp/$id/maxresdefault_live.webp',
      'https://i.ytimg.com/vi_webp/$id/sddefault_live.webp',
      'https://i.ytimg.com/vi_webp/$id/hqdefault_live.webp',
      'https://i.ytimg.com/vi_webp/$id/mqdefault_live.webp',
    ];
    final liveJpg = [
      'https://i.ytimg.com/vi/$id/maxresdefault_live.jpg',
      'https://i.ytimg.com/vi/$id/sddefault_live.jpg',
      'https://i.ytimg.com/vi/$id/hqdefault_live.jpg',
      'https://i.ytimg.com/vi/$id/mqdefault_live.jpg',
    ];
    final vodWebp = [
      'https://i.ytimg.com/vi_webp/$id/maxresdefault.webp',
      'https://i.ytimg.com/vi_webp/$id/sddefault.webp',
      'https://i.ytimg.com/vi_webp/$id/hqdefault.webp',
      'https://i.ytimg.com/vi_webp/$id/mqdefault.webp',
    ];
    final vodJpg = [
      'https://i.ytimg.com/vi/$id/maxresdefault.jpg',
      'https://i.ytimg.com/vi/$id/sddefault.jpg',
      'https://i.ytimg.com/vi/$id/hqdefault.jpg',
      'https://i.ytimg.com/vi/$id/mqdefault.jpg',
      'https://i.ytimg.com/vi/$id/default.jpg',
    ];

    _candidates = [
      widget.primaryUrl,
      if (widget.isLive) ...liveWebp, if (widget.isLive) ...liveJpg,
      ...vodWebp, ...vodJpg,
    ];
  }

  void _advance() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_i < _candidates.length - 1) {
        setState(() => _i++);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final url = _candidates[_i];
    return Image.network(
      url,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(child: CircularProgressIndicator(strokeWidth: 2));
      },
      errorBuilder: (_, __, ___) {
        _advance();
        return const SizedBox.shrink();
      },
    );
  }
}
