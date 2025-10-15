class YoutubeItem {
  final String id;
  final String title;
  final String thumbnailUrl;
  final DateTime publishedAt;
  final bool isLive;

  const YoutubeItem({
    required this.id,
    required this.title,
    required this.thumbnailUrl,
    required this.publishedAt,
    required this.isLive,
  });

  bool get isNew => DateTime.now().difference(publishedAt).inHours <= 24;
}
