import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'catalog_screen.dart';
import 'language.dart';
import 'scentory_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: ScreenBar(
        scaler: MediaQuery.textScalerOf(context),
        title: 'Scentory',
        titleStyle: const TextStyle(
          fontFamily: 'Georgia',
          fontSize: 25,
          fontWeight: FontWeight.w600,
        ),
        actions: const [LanguageButton()],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: screenPadding,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF38271E),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ExcludeSemantics(
                      child: CustomPaint(
                        size: Size.fromHeight(120),
                        painter: _BottleIllustration(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      header: true,
                      child: Text(
                        context.tr(
                          '향을 탐색하는 작은 실험실',
                          'A little laboratory for scent exploration',
                        ),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: const Color(0xFFFFF0DC),
                          height: 1.16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFEBC295),
                        foregroundColor: const Color(0xFF302018),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      onPressed: () => context.go('/blend'),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(context.tr('조향 실험실', 'Blending lab')),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward, size: 20),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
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
            const Notice(),
            const SizedBox(height: 8),
            Guidance(
              context.tr(
                '가상 샘플 3종. 레시피와 컬렉션을 기기에 저장할 수 있습니다. 저장하지 않은 배합은 앱 종료 시 사라집니다.',
                'Three fictional samples. Save recipes and collections on this device. Unsaved blends are lost when the app closes.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottleIllustration extends CustomPainter {
  const _BottleIllustration();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 214, size.height / 120);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF976E51);

    for (final angle in [-0.28, 0.28]) {
      canvas.save();
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 210, height: 65),
        line,
      );
      canvas.restore();
    }
    final bottle = RRect.fromRectAndRadius(
      const Rect.fromLTRB(-34, -25, 34, 53),
      const Radius.circular(13),
    );
    canvas.drawRRect(bottle, Paint()..color = const Color(0xFF38271E));
    line.color = const Color(0xFFEBC295);
    canvas.drawRRect(bottle, line);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-17, -49, 17, -25),
        const Radius.circular(4),
      ),
      line,
    );
    canvas.drawLine(const Offset(-12, -42), const Offset(12, -42), line);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-22, -6, 22, 33),
        const Radius.circular(3),
      ),
      line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 3)
        ..quadraticBezierTo(16, 21, 0, 24)
        ..quadraticBezierTo(-16, 21, 0, 3)
        ..close(),
      line,
    );
    line.style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(-79, 30), 2.5, line);
    canvas.drawCircle(const Offset(79, -30), 2.5, line);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BottleIllustration oldDelegate) => false;
}
