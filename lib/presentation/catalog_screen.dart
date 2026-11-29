import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../domain/catalog.dart';

const limitation = '향 프로필은 추정 탐색용입니다. 안전성 예측이나 실제 제조 처방이 아닙니다.';
const demoNotice = '가상 테스트 데이터 · 실제 향료 아님';

class Notice extends StatelessWidget {
  const Notice({super.key});
  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(demoNotice, style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text(limitation),
        ],
      ),
    ),
  );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scentory')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          '향을 탐색하는 작은 실험실',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        const Text('나만의 향을 상상해 보세요. 먼저 도감에서 향 계열과 기록의 출처를 살펴봅니다.'),
        const SizedBox(height: 24),
        const Notice(),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () => context.go('/catalog'),
          icon: const Icon(Icons.local_florist_outlined),
          label: const Text('도감 둘러보기'),
        ),
        const SizedBox(height: 16),
        const Text(
          '현재는 가상 샘플 3종만 제공합니다. 실제 향료는 출처와 사용권 검토 후 추가됩니다. 배합·저장 기능은 준비 중입니다.',
        ),
      ],
    ),
  );
}

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});
  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  String query = '';
  String? family;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('향료 도감'),
      leading: BackButton(onPressed: () => context.go('/')),
    ),
    body: ref
        .watch(catalogProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              CatalogError(onRetry: () => ref.invalidate(catalogProvider)),
          data: (catalog) {
            final results = catalog.search(query, family: family);
            final families =
                catalog.ingredients
                    .expand((i) => i.familyWeights.keys)
                    .toSet()
                    .toList()
                  ..sort();
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Notice(),
                const SizedBox(height: 16),
                TextField(
                  decoration: const InputDecoration(
                    labelText: '이름 검색 (한국어 / English)',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) => setState(() => query = value),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('전체'),
                      selected: family == null,
                      onSelected: (_) => setState(() => family = null),
                    ),
                    for (final name in families)
                      ChoiceChip(
                        label: Text(name),
                        selected: family == name,
                        onSelected: (selected) =>
                            setState(() => family = selected ? name : null),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('${results.length}개 항목'),
                if (results.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('일치하는 항목이 없습니다. 검색어나 계열을 바꿔 보세요.'),
                  ),
                for (final ingredient in results)
                  Card(
                    child: ListTile(
                      title: Text(ingredient.nameKo),
                      subtitle: Text(
                        '${ingredient.nameEn}\n${ingredient.familyWeights.keys.join(' · ')} · ${ingredient.note} · 가상',
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go('/catalog/${ingredient.id}'),
                    ),
                  ),
              ],
            );
          },
        ),
  );
}

class CatalogError extends StatelessWidget {
  const CatalogError({required this.onRetry, super.key});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('도감을 불러오지 못했습니다.'),
        TextButton(onPressed: onRetry, child: const Text('다시 시도')),
      ],
    ),
  );
}

class IngredientScreen extends ConsumerWidget {
  const IngredientScreen({required this.id, super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: const Text('향료 기록'),
      leading: BackButton(onPressed: () => context.go('/catalog')),
    ),
    body: ref
        .watch(catalogProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              CatalogError(onRetry: () => ref.invalidate(catalogProvider)),
          data: (catalog) {
            final matches = catalog.ingredients.where((i) => i.id == id);
            if (matches.isEmpty) {
              return const Center(child: Text('항목을 찾을 수 없습니다.'));
            }
            final Ingredient ingredient = matches.single;
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  ingredient.nameKo,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Text(ingredient.nameEn),
                const SizedBox(height: 16),
                const Notice(),
                const SizedBox(height: 16),
                Text(ingredient.description),
                const SizedBox(height: 16),
                Text(
                  '계열: ${ingredient.familyWeights.keys.join(', ')}\n노트: ${ingredient.note} (가상 분류)\nCAS: ${ingredient.cas ?? '미확인'}\n강도·휘발성: 미확인',
                ),
                const SizedBox(height: 24),
                Text('출처와 사용권', style: Theme.of(context).textTheme.titleLarge),
                Text('데이터 버전: ${catalog.dataVersion}'),
                for (final source in catalog.sources.where(
                  (s) => ingredient.sourceRefs.contains(s.id),
                ))
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: SelectableText(
                      '${source.title}\n위치: ${source.locator}\n라이선스: ${source.license}\n검증 상태: ${source.verificationStatus}\n사용권: ${source.rightsStatus}\n검토일: ${source.reviewedAt ?? '미검토'}\n${source.notes}',
                    ),
                  ),
              ],
            );
          },
        ),
  );
}
