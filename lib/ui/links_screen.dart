import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class LinksScreen extends StatelessWidget {
  const LinksScreen({super.key});

  // Troque as URLs abaixo pelos seus links reais
  static final _links = <_LinkItem>[
    _LinkItem(
      title: '5k/mês com shorts - Master of Shorts',
      url: Uri.parse('https://linktr.ee/you'),
      icon: FontAwesomeIcons.medal,
    ),
    _LinkItem(
      title: 'Instagram',
      url: Uri.parse('https://instagram.com/xuio'),
      icon: FontAwesomeIcons.instagram,
    ),
    _LinkItem(
      title: 'TikTok',
      url: Uri.parse('https://tiktok.com/@xuio'),
      icon: FontAwesomeIcons.tiktok,
    ),
    _LinkItem(
      title: 'Contato',
      url: Uri.parse('mailto:contato@exemplo.com'),
      icon: FontAwesomeIcons.envelope,
    ),
  ];

  Future<void> _launch(BuildContext context, Uri url) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Abrindo ${url.host}…')),
    );
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o link')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('xuio'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),
          // Cabeçalho
          Column(
            children: [
              // aro + avatar com o ícone do app
              Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                ),
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: const Color(0xFF1C1C1E),
                  foregroundImage: const AssetImage('assets/icons/app_icon_1024.png'),
                  // fallback caso o asset não carregue
                  child: Text(
                    'X',
                    style: TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w800,
                      color: cs.primary.withOpacity(.4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text('xuio', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('bom dia.', style: TextStyle(color: cs.onSurfaceVariant)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  FaIcon(FontAwesomeIcons.instagram, size: 18),
                  SizedBox(width: 18),
                  FaIcon(FontAwesomeIcons.tiktok, size: 18),
                  SizedBox(width: 18),
                  FaIcon(FontAwesomeIcons.youtube, size: 18),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Botões de link (sem YouTube/Discord)
          ..._links.map((e) => _LinkButton(item: e, onOpen: (url) => _launch(context, url))).toList(),
          const SizedBox(height: 24),

          // (removido rodapé "linktr.ee/you")
        ],
      ),
    );
  }
}

class _LinkItem {
  final String title;
  final Uri url;
  final IconData icon;
  const _LinkItem({required this.title, required this.url, required this.icon});
}

class _LinkButton extends StatelessWidget {
  final _LinkItem item;
  final void Function(Uri url) onOpen;
  const _LinkButton({required this.item, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => onOpen(item.url),
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF171A21),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Row(
            children: [
              FaIcon(item.icon, size: 18, color: cs.onSurface),
              const SizedBox(width: 12),
              Expanded(
                child: Text(item.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
