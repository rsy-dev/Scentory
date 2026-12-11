import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../data/ads.dart';
import 'blend_screen.dart' show blendProvider;
import 'catalog_screen.dart' show Notice;
import 'language.dart';
import 'scentory_theme.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _requestBannerWhenEligible();
  }

  void _requestBannerWhenEligible() {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _requestBannerIfEligible(),
    );
  }

  void _requestBannerIfEligible() {
    if (!mounted) return;
    final controller = ref.read(adsControllerProvider);
    if (!controller.adultSelected ||
        !controller.adsEnabled ||
        controller.banner != null ||
        controller.readiness != AdReadiness.loading) {
      return;
    }
    final media = MediaQuery.of(context);
    controller.loadBanner(
      width: media.size.width.truncate(),
      orientation: media.orientation,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ads = ref.watch(adsControllerProvider);
    if (ads.readiness == AdReadiness.loading && ads.adultSelected) {
      _requestBannerWhenEligible();
    }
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
          if (MediaQuery.textScalerOf(context).scale(14) <= 28)
            const LanguageButton(),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  const SizedBox(height: 16),
                  Semantics(
                    header: true,
                    child: Text(
                      context.tr(
                        '잠깐, 향을\n섞어볼까요?',
                        'A quiet moment\nto blend a scent.',
                      ),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(height: 1.12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('천천히 골라도 괜찮아요.', 'Take your time exploring.'),
                  ),
                  const SizedBox(height: 12),
                  const _QuietBloom(),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      ref.read(blendProvider.notifier).clear();
                      context.go('/blend');
                    },
                    key: const ValueKey('home-blending-lab'),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(context.tr('새 배합', 'New blend')),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      backgroundColor: const Color(0xFFC7D3B0),
                      foregroundColor: const Color(0xFF27302B),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      textStyle: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (context) {
                      final actions = [
                        _HomeAction(
                          icon: Icons.search_rounded,
                          label: context.tr('도감 둘러보기', 'Browse catalog'),
                          onPressed: () => context.go('/catalog'),
                        ),
                        _HomeAction(
                          icon: Icons.bookmark_border_rounded,
                          label: context.tr('내 레시피', 'My recipes'),
                          onPressed: () => context.go('/recipes'),
                        ),
                      ];
                      if (MediaQuery.textScalerOf(context).scale(14) > 18) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            actions[0],
                            const SizedBox(height: 8),
                            actions[1],
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: actions[0]),
                          const SizedBox(width: 8),
                          Expanded(child: actions[1]),
                        ],
                      );
                    },
                  ),
                  if (MediaQuery.textScalerOf(context).scale(14) > 28)
                    const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: LanguageButton(),
                    ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => context.go('/settings'),
                      icon: const Icon(Icons.settings_outlined, size: 18),
                      label: Text(
                        context.tr('설정 및 개인정보', 'Settings and privacy'),
                      ),
                    ),
                  ),
                  const Notice(),
                ],
              ),
            ),
            _HomeAdSlot(controller: ads),
          ],
        ),
      ),
    );
  }
}

class _HomeAdSlot extends StatelessWidget {
  const _HomeAdSlot({required this.controller});

  final AdsController controller;

  @override
  Widget build(BuildContext context) {
    final size = controller.bannerSize;
    final banner = controller.banner;
    // The fixed slot reserves space before/while loading and collapses cleanly
    // on no-fill, error, ineligible, and consent-off states.
    if (banner == null || size == null || !controller.adsEnabled) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: context.tr('광고', 'Advertisement'),
            child: Text(
              context.tr('광고', 'Advertisement'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(
            width: size.width.toDouble(),
            height: size.height.toDouble(),
            child: AdWidget(
              key: const ValueKey('home-adaptive-banner'),
              ad: banner,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeAction extends StatelessWidget {
  const _HomeAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(64),
      padding: const EdgeInsets.all(12),
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    child: Row(
      children: [
        Icon(icon, size: 22),
        const SizedBox(width: 8),
        Expanded(child: Text(label)),
      ],
    ),
  );
}

class _QuietBloom extends StatelessWidget {
  const _QuietBloom();

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: context.tr(
      '향 탐색을 나타내는 장식 그래픽',
      'Decorative illustration for scent exploration',
    ),
    child: ExcludeSemantics(
      child: SizedBox(
        height: 190,
        child: Center(
          child: CustomPaint(
            key: const ValueKey('home-bloom'),
            size: const Size(170, 170),
            painter: _BloomPainter(),
          ),
        ),
      ),
    ),
  );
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
