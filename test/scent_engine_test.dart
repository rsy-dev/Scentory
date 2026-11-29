import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/domain/scent_engine.dart';

// All numerical properties below are invented test fixtures, not scent data.
Catalog fixture({bool missing = false, double? intensity = 2}) {
  final json = jsonDecode(
    File('assets/data/catalog.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final rows = json['ingredients'] as List;
  rows[0]['familyWeights'] = {'fictional-a': 8, 'fictional-b': 2};
  rows[0]['relativeIntensity'] = intensity;
  rows[1]['familyWeights'] = missing ? <String, double>{} : {'fictional-b': 1};
  rows[1]['relativeIntensity'] = 1;
  return Catalog.parse(jsonEncode(json));
}

void main() {
  test('normalization handles empty, zero, single and relative parts', () {
    expect(normalizeBlend({}), isEmpty);
    expect(normalizeBlend({'a': 0}), isEmpty);
    expect(normalizeBlend({'a': 4}), {'a': 1});
    expect(normalizeBlend({'b': 3, 'a': 1}), {'a': .25, 'b': .75});
    expect(normalizeBlend({'a': 1e308, 'b': 1e308}), {'a': .5, 'b': .5});
    expect(normalizeBlend({'a': 1e-300, 'b': 3e-300}), {'a': .25, 'b': .75});
  });
  test('invalid numerical inputs and blank IDs are rejected', () {
    for (final value in [-1.0, double.nan, double.infinity]) {
      expect(() => normalizeBlend({'a': value}), throwsArgumentError);
      expect(
        () => accordSimilarity({'a': 1}, {'a': value}),
        throwsArgumentError,
      );
    }
    expect(() => normalizeBlend({'': 1}), throwsArgumentError);
    expect(
      () => estimateProfile(fixture(intensity: -1), {'demo-sun': 1}),
      throwsArgumentError,
    );
    expect(
      () => estimateProfile(fixture(), {'unknown': 0}),
      throwsArgumentError,
    );
  });
  test('profile uses normalized families and relative intensity', () {
    final result = estimateProfile(fixture(), {'demo-sun': 1, 'demo-petal': 2});
    expect(result.families!['fictional-a'], closeTo(.4, 1e-12));
    expect(result.families!['fictional-b'], closeTo(.6, 1e-12));
    expect(estimateProfile(fixture(), {'demo-sun': 1}).families, {
      'fictional-a': .8,
      'fictional-b': .2,
    });
    expect(result.containsFictionalData, isTrue);
    expect(result.catalogVersion, fixture().dataVersion);
    expect(result.sourceRefs, fixture().ingredients.first.sourceRefs);
    expect(() => result.families!['new'] = 1, throwsUnsupportedError);
    expect(() => result.blend['new'] = 1, throwsUnsupportedError);
  });
  test('scale and insertion order do not change results', () {
    final catalog = fixture();
    final a = estimateProfile(catalog, {'demo-sun': 1, 'demo-petal': 2});
    final b = estimateProfile(catalog, {'demo-petal': 20, 'demo-sun': 10});
    expect(a.families, b.families);
    expect(a.blend, b.blend);
    expect(a.sourceRefs, b.sourceRefs);
    expect(
      estimateProfile(catalog, {
        'demo-sun': 1e308,
        'demo-petal': 1e308,
      }).families!.values.every((v) => v.isFinite),
      isTrue,
    );
  });
  test(
    'missing values remain explicit with no partial or invented profile',
    () {
      final result = estimateProfile(fixture(intensity: null, missing: true), {
        'demo-sun': 1,
        'demo-petal': 1,
      });
      expect(result.families, isNull);
      expect(result.missingProperties, {
        'demo-petal': ['familyWeights'],
        'demo-sun': ['relativeIntensity'],
      });
      expect(
        estimateProfile(fixture(), {
          'demo-sun': 1,
          'demo-wood': 0,
        }).missingProperties,
        isEmpty,
      );
      expect(estimateProfile(fixture(), {}).families, isNull);
      expect(
        estimateProfile(fixture(intensity: 0), {'demo-sun': 1}).families,
        isNull,
      );
      final bundled = Catalog.parse(
        File('assets/data/catalog.json').readAsStringSync(),
      );
      expect(estimateProfile(bundled, {'demo-wood': 1}).families, isNull);
    },
  );
  test(
    'cosine handles identical, orthogonal, partial and absent directions',
    () {
      expect(accordSimilarity({'a': 2}, {'a': 9}), closeTo(1, 1e-12));
      expect(accordSimilarity({'a': 1}, {'b': 1}), 0);
      expect(
        accordSimilarity({'a': 1, 'b': 1}, {'a': 1}),
        closeTo(.70710678118, 1e-10),
      );
      expect(accordSimilarity({}, {'a': 1}), isNull);
      expect(accordSimilarity({'a': 1}, {'a': 0}), isNull);
      expect(
        accordSimilarity({'a': 1e308, 'b': 1e308}, {'b': 2, 'a': 2}),
        closeTo(1, 1e-12),
      );
    },
  );
}
