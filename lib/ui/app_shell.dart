import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'home_screen.dart';
import 'links_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final PageController _pc = PageController(initialPage: 0);
  int _index = 0; // 0 = YouTube, 1 = Links

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _openDiscord() async {
    final uri = Uri.parse('https://discord.gg/22FXJcrCUj');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Abrindo Discord…')),
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o Discord')),
      );
    }
  }

  void _goTo(int page) {
    if (page == _index) return;
    setState(() => _index = page);
    _pc.animateToPage(page,
        duration: const Duration(milliseconds: 220), curve: Curves.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bottomPad = MediaQuery.of(context).padding.bottom; // adapta a devices

    Widget navIcon(IconData icon, {required bool selected, required VoidCallback onTap}) {
      final bg = selected ? cs.primary.withOpacity(0.18) : Colors.transparent;
      final fg = selected ? cs.primary : cs.onSurfaceVariant;
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
          child: Icon(icon, color: fg, size: 22),
        ),
      );
    }

    return Scaffold(
      body: PageView(
        controller: _pc,
        onPageChanged: (i) => setState(() => _index = i),
        children: const [HomeScreen(), LinksScreen()],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 48 + bottomPad, // slim
          padding: EdgeInsets.fromLTRB(16, 6, 16, 6 + bottomPad),
          decoration: const BoxDecoration(
            color: Color(0xFF0D0F13),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Discord (sempre ação externa)
              InkWell(
                onTap: _openDiscord,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: cs.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const FaIcon(FontAwesomeIcons.discord, size: 22),
                ),
              ),
              navIcon(Icons.ondemand_video_rounded,
                  selected: _index == 0, onTap: () => _goTo(0)),
              navIcon(FontAwesomeIcons.link,
                  selected: _index == 1, onTap: () => _goTo(1)),
            ],
          ),
        ),
      ),
    );
  }
}
