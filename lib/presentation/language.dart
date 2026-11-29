import 'package:flutter/material.dart';

class Language extends InheritedWidget {
  const Language({
    required this.english,
    required this.toggle,
    required super.child,
    super.key,
  });
  final bool english;
  final VoidCallback toggle;
  static Language of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Language>()!;
  @override
  bool updateShouldNotify(Language oldWidget) => english != oldWidget.english;
}

extension Translations on BuildContext {
  String tr(String ko, String en) => Language.of(this).english ? en : ko;
  String label(String value) => tr(
    const {'top': '탑', 'middle': '미들', 'base': '베이스'}[value] ?? value,
    const {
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
    onPressed: Language.of(context).toggle,
    child: Text(context.tr('English', '한국어')),
  );
}
