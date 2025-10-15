import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/youtube_item.dart';
import '../services/youtube_service.dart';
import 'components/status_badge.dart';
import 'components/youtube_thumb.dart';

enum Filter { all, live, newOnly, videos }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = YoutubeService();
  late Future<List<YoutubeItem>> _future;
  Filter _filter = Filter.all;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchLatest(max: 25);
  }

  Future<void> _reload() async {
    setState(() => _future = _service.fetchLatest(max: 25));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vídeos do Canal'),
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: FutureBuilder<List<YoutubeItem>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }

          final items = snapshot.data ?? <YoutubeItem>[];
          final liveCount  = items.where((e) => e.isLive).length;
          final newCount   = items.where((e) => !e.isLive && e.isNew).length;
          final videoCount = items.where((e) => !e.isLive).length;

          // aplica o filtro
          List<YoutubeItem> list;
          switch (_filter) {
            case Filter.live:
              list = items.where((e) => e.isLive).toList();
              break;
            case Filter.newOnly:
              list = items.where((e) => !e.isLive && e.isNew).toList();
              break;
            case Filter.videos:
              list = items.where((e) => !e.isLive).toList();
              break;
            case Filter.all:
            default:
              list = List.of(items);
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: _FilterBar(
                  filter: _filter,
                  liveCount: liveCount,
                  newCount: newCount,
                  videoCount: videoCount,
                  onChanged: (f) => setState(() => _filter = f),
                ),
              ),
              Expanded(
                child: _VideosList(
                  items: list,
                  onRefresh: _reload,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/* =====================  LISTA COM FEEDBACK DE SCROLL  ===================== */

class _VideosList extends StatefulWidget {
  final List<YoutubeItem> items;
  final Future<void> Function() onRefresh;
  const _VideosList({required this.items, required this.onRefresh});

  @override
  State<_VideosList> createState() => _VideosListState();
}

class _VideosListState extends State<_VideosList> {
  final _sc = ScrollController();
  bool _showTopFade = false;
  bool _showBottomFade = false;

  @override
  void initState() {
    super.initState();
    _sc.addListener(_onScroll);
    // calcula estado inicial após primeiro layout
    WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
  }

  @override
  void didUpdateWidget(covariant _VideosList oldWidget) {
    super.didUpdateWidget(oldWidget);
    // após mudar filtro/itens, recalcule os fades
    WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
  }

  void _onScroll() {
    if (!_sc.hasClients) return;
    final atTop = _sc.offset <= 0.5;
    final atBottom =
        _sc.position.pixels >= _sc.position.maxScrollExtent - 0.5;

    final showTop = !atTop;
    final showBottom = !atBottom;

    if (showTop != _showTopFade || showBottom != _showBottomFade) {
      setState(() {
        _showTopFade = showTop;
        _showBottomFade = showBottom;
      });
    }
  }

  @override
  void dispose() {
    _sc.removeListener(_onScroll);
    _sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (widget.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          controller: _sc,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 40, 12, 100),
          children: const [
            Center(child: Text('Nenhum vídeo encontrado')),
          ],
        ),
      );
    }

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: widget.onRefresh,
          child: ListView.separated(
            controller: _sc,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
            itemCount: widget.items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _VideoCard(item: widget.items[i]),
          ),
        ),

        // Fade superior (feedback de "tem coisa para cima")
        IgnorePointer(
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: _showTopFade ? 1 : 0,
            child: Container(
              height: 20,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    cs.surface,
                    cs.surface.withOpacity(0),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Fade inferior (feedback de "tem mais para baixo")
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: _showBottomFade ? 1 : 0,
              child: Container(
                height: 24,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      cs.surface,
                      cs.surface.withOpacity(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/* =====================  FILTER BAR (custom, sem scroll)  ===================== */

class _FilterBar extends StatelessWidget {
  final Filter filter;
  final int liveCount;
  final int newCount;
  final int videoCount;
  final ValueChanged<Filter> onChanged;

  const _FilterBar({
    required this.filter,
    required this.liveCount,
    required this.newCount,
    required this.videoCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Widget divider() => SizedBox(
      width: 1,
      height: 28,
      child: DecoratedBox(
        decoration: BoxDecoration(color: cs.outlineVariant),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF121316),
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _Segment(
            labelBuilder: (ctx) => _segLabel(
              ctx,
              icon: Icons.all_inclusive_rounded,
              text: 'Todos',
            ),
            selected: filter == Filter.all,
            onTap: () => onChanged(Filter.all),
            isFirst: true,
          ),
          divider(),
          _Segment(
            labelBuilder: (ctx) => _segLabel(
              ctx,
              icon: Icons.podcasts,
              text: 'Ao vivo',
              count: liveCount,
            ),
            selected: filter == Filter.live,
            onTap: () => onChanged(Filter.live),
          ),
          divider(),
          _Segment(
            labelBuilder: (ctx) => _segLabel(
              ctx,
              icon: Icons.fiber_new_rounded,
              text: 'Novos',
              count: newCount,
            ),
            selected: filter == Filter.newOnly,
            onTap: () => onChanged(Filter.newOnly),
          ),
          divider(),
          _Segment(
            labelBuilder: (ctx) => _segLabel(
              ctx,
              icon: Icons.smart_display_rounded,
              text: 'Vídeos',
              count: videoCount,
            ),
            selected: filter == Filter.videos,
            onTap: () => onChanged(Filter.videos),
            isLast: true,
          ),
        ],
      ),
    );
  }

  // label compacto com auto-fit
  Widget _segLabel(
      BuildContext context, {
        required IconData icon,
        required String text,
        int? count,
      }) {
    final cs = Theme.of(context).colorScheme;

    Widget badge(int n) => Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withOpacity(0.25),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        '$n',
        style: TextStyle(
          color: cs.onPrimaryContainer,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return FittedBox(
      fit: BoxFit.scaleDown, // garante que SEMPRE cabe
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Text(text),
          if (count != null) badge(count),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final WidgetBuilder labelBuilder;
  final bool selected;
  final VoidCallback onTap;
  final bool isFirst;
  final bool isLast;

  const _Segment({
    required this.labelBuilder,
    required this.selected,
    required this.onTap,
    this.isFirst = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final r = BorderRadius.only(
      topLeft: Radius.circular(isFirst ? 10 : 8),
      bottomLeft: Radius.circular(isFirst ? 10 : 8),
      topRight: Radius.circular(isLast ? 10 : 8),
      bottomRight: Radius.circular(isLast ? 10 : 8),
    );

    return Expanded(
      child: InkWell(
        borderRadius: r,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          constraints: const BoxConstraints(minHeight: 44),
          decoration: BoxDecoration(
            color: selected ? cs.primary.withOpacity(0.15) : Colors.transparent,
            borderRadius: r,
          ),
          alignment: Alignment.center,
          child: DefaultTextStyle(
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: selected ? cs.onPrimaryContainer : cs.onSurface,
            ),
            child: Builder(builder: labelBuilder),
          ),
        ),
      ),
    );
  }
}

/* =====================  VIDEO CARD  ===================== */

class _VideoCard extends StatelessWidget {
  final YoutubeItem item;
  const _VideoCard({required this.item});

  String _rel(DateTime dt) {
    final d = DateTime.now().difference(dt);
    if (d.inMinutes < 60) return 'há ${d.inMinutes} min';
    if (d.inHours < 24) return 'há ${d.inHours} h';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  Future<void> _open() async {
    final url = Uri.parse('https://www.youtube.com/watch?v=${item.id}');
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    // deixe true enquanto estiver ajustando o visual do chip "AO VIVO"
    const bool previewLive = false;

    final borderColor = item.isLive ? Colors.red : cs.outlineVariant;

    // ---- chips do topo (construídos dinamicamente) ----
    final chips = <Widget>[];

    if (item.isLive || previewLive) {
      chips.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.red.withOpacity(0.12),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.red.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withOpacity(0.18),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              _BlinkingDot(size: 10),
              SizedBox(width: 6),
              Text(
                'AO VIVO',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .3,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (item.isNew) {
      if (chips.isNotEmpty) chips.add(const SizedBox(width: 8));
      chips.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFF4B2B), Color(0xFFFF416C)],
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF4B2B).withOpacity(0.28),
                blurRadius: 12,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              _NewPulsingIcon(),
              SizedBox(width: 6),
              Text(
                'NOVO',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .4,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: _open,
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderColor, width: item.isLive ? 2 : 1),
        ),
        elevation: 1.5,
        child: Column(
          children: [
            if (chips.isNotEmpty)
              Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(children: [...chips, const Spacer()]),
              ),

            // ======= THUMB =======
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: YoutubeThumb(
                      videoId: item.id,
                      primaryUrl: item.thumbnailUrl,
                      isLive: item.isLive,
                    ),
                  ),
                  // gradiente só embaixo pra legibilidade
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 70,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withOpacity(0.55),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 10,
                    child: Text(
                      item.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // ======= RODAPÉ (data/ao vivo) =======
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Icon(
                    item.isLive ? Icons.podcasts : Icons.schedule,
                    size: 16,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    item.isLive ? 'Ao vivo agora' : _rel(item.publishedAt),
                    style: TextStyle(color: cs.onSurface),
                  ),
                  const Spacer(),
                  Icon(Icons.open_in_new, size: 18, color: cs.onSurfaceVariant),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlinkingDot extends StatefulWidget {
  final double size;
  const _BlinkingDot({super.key, this.size = 9});

  @override
  State<_BlinkingDot> createState() => _BlinkingDotState();
}

class _BlinkingDotState extends State<_BlinkingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
  AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeInOut);
    return FadeTransition(
      opacity: Tween(begin: .35, end: 1.0).animate(curve),
      child: ScaleTransition(
        scale: Tween(begin: .85, end: 1.15).animate(curve),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: const BoxDecoration(
            color: Colors.red,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
class _NewPulsingIcon extends StatelessWidget {
  const _NewPulsingIcon({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onPrimaryContainer;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .92, end: 1.08),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeInOut,
      builder: (_, value, child) => Transform.scale(scale: value, child: child),
      child: Icon(Icons.new_releases_rounded, size: 14, color: color),
    );
  }
}
class _LiveBadge extends StatelessWidget {
  const _LiveBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.red.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.18),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          _BlinkingDot(size: 10),
          SizedBox(width: 6),
          Text(
            'AO VIVO',
            style: TextStyle(
              color: Colors.red,
              fontWeight: FontWeight.w900,
              letterSpacing: .3,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
class _NewBadge extends StatefulWidget {
  const _NewBadge({super.key});

  @override
  State<_NewBadge> createState() => _NewBadgeState();
}

class _NewBadgeState extends State<_NewBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
  AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFF4B2B), Color(0xFFFF416C)], // laranja/rosa
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF4B2B).withOpacity(0.28),
                blurRadius: 12,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            alignment: Alignment.centerLeft,
            children: [
              // brilho (shimmer) deslizando
              Align(
                alignment: Alignment(-1 + 2 * _c.value, 0),
                child: Container(
                  width: 26,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withOpacity(0.0),
                        Colors.white.withOpacity(0.35),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.new_releases_rounded, color: Colors.white, size: 14),
                  SizedBox(width: 6),
                  Text(
                    'NOVO',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .4,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

