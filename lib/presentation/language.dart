import 'package:flutter/material.dart';

class Language extends InheritedWidget {
  const Language({
    required this.english,
    required this.toggle,
    required super.child,
    super.key,
  });
  final bool english;
  final Future<void> Function() toggle;
  static Language of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Language>()!;
  @override
  bool updateShouldNotify(Language oldWidget) => english != oldWidget.english;
}

extension Translations on BuildContext {
  String tr(String ko, String en) => Language.of(this).english ? en : ko;
  String label(String value) => tr(
    const {
          'top': '탑',
          'middle': '미들',
          'base': '베이스',
          'fictional': '가상 데이터',
          'unverified': '미확인',
        }[value] ??
        value,
    const {
          'fictional': 'Fictional',
          '아로마틱': 'Aromatic',
          '스파이시': 'Spicy',
          '레진': 'Resin',
          '구르망': 'Gourmand',
          '프루티': 'Fruity',
          '그린': 'Green',
          'unverified': 'Unverified',
          '시트러스': 'Citrus',
          '플로럴': 'Floral',
          '우디': 'Woody',
          'top': 'Top',
          'middle': 'Middle',
          'base': 'Base',
        }[value] ??
        value,
  );
}

class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});
  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.primary,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 8),
    ),
    onPressed: () async {
      try {
        await Language.of(context).toggle();
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.tr(
                  '언어 설정을 저장하지 못했습니다. 다시 시도해 주세요.',
                  'Could not save language. Please try again.',
                ),
              ),
            ),
          );
        }
      }
    },
    child: Text(context.tr('English', '한국어')),
  );
}
