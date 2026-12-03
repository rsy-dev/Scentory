import 'package:flutter/material.dart';

import 'language.dart';

String bottleColorName(BuildContext context, String? token) => switch (token) {
  null => context.tr('없음', 'None'),
  'rose' => context.tr('분홍', 'Rose'),
  'amber' => context.tr('호박색', 'Amber'),
  'leaf' => context.tr('초록', 'Green'),
  'blue' => context.tr('파랑', 'Blue'),
  'violet' => context.tr('보라', 'Violet'),
  _ => context.tr('알 수 없는 색상 · 보존됨', 'Unknown color · Preserved'),
};

class BottleColorSwatch extends StatelessWidget {
  const BottleColorSwatch({required this.token, super.key});
  final String? token;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Icon(
      Icons.circle,
      size: 18,
      color: switch (token) {
        'rose' => const Color(0xffc26080),
        'amber' => const Color(0xffad7218),
        'leaf' => const Color(0xff41825c),
        'blue' => const Color(0xff467db6),
        'violet' => const Color(0xff9065b4),
        _ => Theme.of(context).colorScheme.outline,
      },
    ),
  );
}

class BottleColorLabel extends StatelessWidget {
  const BottleColorLabel({required this.token, super.key});
  final String? token;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      BottleColorSwatch(token: token),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          '${context.tr('장식용 병 색상', 'Decorative bottle color')}: ${bottleColorName(context, token)}',
        ),
      ),
    ],
  );
}
