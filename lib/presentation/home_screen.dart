import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'catalog_screen.dart' show Notice;
import 'language.dart';
import 'scentory_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ScreenBar(
        scaler: MediaQuery.textScalerOf(context),
        title: 'scentory.',
        titleStyle: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
        actions: [
          IconButton(
            tooltip: context.tr('설정', 'Settings'),
            onPressed: () => context.go('/settings'),
            icon: const Icon(Icons.tune_rounded),
          ),
          const LanguageButton(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Semantics(
            header: true,
            child: Text(
              context.tr('잠깐, 향을\n섞어볼까요?', 'A quiet moment\nto blend a scent.'),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                height: 1.12,
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('천천히 골라도 괜찮아요.', 'Take your time exploring.'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          const _QuietBloom(),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => context.go('/blend'),
            key: const ValueKey('home-blending-lab'),
            icon: const Icon(Icons.science_outlined),
            label: Text(context.tr('조향 실험실', 'Blending lab')),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(context.tr('도감 둘러보기', 'Browse catalog')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/catalog'),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.bookmarks_outlined),
                  title: Text(context.tr('내 레시피', 'My recipes')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/recipes'),
                ),
              ],
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => context.go('/settings'),
              icon: const Icon(Icons.settings_outlined, size: 18),
              label: Text(context.tr('설정 및 개인정보', 'Settings and privacy')),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.spa_outlined,
                  title: context.tr('향료 둘러보기', 'Explore ingredients'),
                  subtitle: context.tr('계열별로 찾기', 'Browse by family'),
                  color: const Color(0xFFE4EAD9),
                  onTap: () => context.go('/catalog'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickAction(
                  icon: Icons.bookmark_border_rounded,
                  title: context.tr('내 배합', 'My blends'),
                  subtitle: context.tr('저장한 조합', 'Saved recipes'),
                  color: const Color(0xFFE8DFE9),
                  onTap: () => context.go('/recipes'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Notice(),
          Guidance(
            context.tr(
              '가상 샘플 3종. 레시피와 컬렉션을 기기에 저장할 수 있습니다. 저장하지 않은 배합은 앱 종료 시 사라집니다.',
              'Three fictional samples. Save recipes and collections on this device. Unsaved blends are lost when the app closes.',
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              child: Icon(icon, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _QuietBloom extends StatelessWidget {
  const _QuietBloom();
  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final art = SizedBox(
      height: 190,
      child: Center(
        child: ExcludeSemantics(
          child: CustomPaint(
            size: const Size(170, 170),
            painter: _BloomPainter(),
          ),
        ),
      ),
    );
    return Semantics(
      image: true,
      label: context.tr(
        '향 탐색을 나타내는 장식 그래픽',
        'Decorative illustration for scent exploration',
      ),
      child: reduceMotion
          ? art
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: .99, end: 1.01),
              duration: const Duration(seconds: 7),
              curve: Curves.easeInOut,
              onEnd: () {},
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: art,
            ),
    );
  }
}

class _BloomPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      c,
      82,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: .9),
    );
    canvas.drawCircle(
      c,
      64,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: .7),
    );
    for (var i = 0; i < 8; i++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(i * 3.14159265 / 4);
      canvas.drawOval(
        const Rect.fromLTRB(-15, -70, 15, 18),
        Paint()
          ..color = i.isEven
              ? const Color(0xFFBECCA8)
              : const Color(0xFFDDB39C),
      );
      canvas.restore();
    }
    canvas.drawCircle(c, 23, Paint()..color = const Color(0xFFF7F2E8));
    canvas.drawCircle(
      c,
      23,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF77816D),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
