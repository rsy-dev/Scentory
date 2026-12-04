import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/domain/catalog.dart';

void main() {
  final fixture = File('assets/data/catalog.json').readAsStringSync();
  test(
    'fictional bundle retains provenance and marks synthetic intensities',
    () {
      final catalog = Catalog.parse(fixture);
      expect(catalog.ingredients, hasLength(3));
      for (final ingredient in catalog.ingredients) {
        expect(ingredient.isFictional, isTrue);
        expect(ingredient.cas, isNull);

        expect(ingredient.volatilityClass, isNull);
      }
      expect(catalog.ingredients.map((i) => i.relativeIntensity), [
        1.0,
        2.0,
        null,
      ]);
      expect(
        catalog.sources.single.notes,
        contains('arbitrary UI test values'),
      );
      expect(catalog.sources.single.rightsStatus, 'unverified');
    },
  );
  test('search combines Korean/English query with family filter', () {
    final catalog = Catalog.parse(fixture);
    expect(catalog.search('  SUN ').single.id, 'demo-sun');
    expect(catalog.search('꽃잎').single.id, 'demo-petal');
    expect(catalog.search('', family: '우디').single.id, 'demo-wood');
    expect(catalog.search('sun', family: '우디'), isEmpty);
  });
  test(
    'note filtering intersects names and family without changing records',
    () {
      final catalog = Catalog.parse(fixture);
      expect(catalog.search(''), orderedEquals(catalog.ingredients));
      for (final note in ['top', 'middle', 'base']) {
        expect(
          catalog.search('', note: note).single,
          same(catalog.ingredients.singleWhere((i) => i.note == note)),
        );
      }
      expect(
        catalog.search('  SUN ', family: '시트러스', note: 'top').single.id,
        'demo-sun',
      );
      expect(
        catalog.search('꽃잎', family: '플로럴', note: 'middle').single.id,
        'demo-petal',
      );
      expect(catalog.search('sun', note: 'base'), isEmpty);
      expect(catalog.search('', family: '우디', note: 'top'), isEmpty);
      expect(catalog.search('', note: 'unknown'), isEmpty);
      expect(catalog.search(''), orderedEquals(catalog.ingredients));
    },
  );
  for (final mutation in [
    'reference',
    'duplicate',
    'real',
    'negative',
    'version',
  ]) {
    test('rejects invalid catalog: $mutation', () {
      final json = jsonDecode(fixture) as Map<String, dynamic>;
      final rows = json['ingredients'] as List;
      switch (mutation) {
        case 'reference':
          rows[0]['sourceRefs'] = ['missing'];
        case 'duplicate':
          rows.add(rows[0]);
        case 'real':
          rows[0]['isFictional'] = false;
        case 'negative':
          rows[0]['familyWeights'] = {'bad': -1};
        case 'version':
          json['dataVersion'] = '';
      }
      expect(() => Catalog.parse(jsonEncode(json)), throwsFormatException);
    });
  }
}
