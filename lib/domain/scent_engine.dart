import 'dart:math' as math;

import 'catalog.dart';

/// Relative parts only: these are not concentrations or manufacturing amounts.
/// Empty/all-zero inputs have no normalized blend. Keys are sorted so caller
/// insertion order cannot change floating-point accumulation order.
Map<String, double> normalizeBlend(Map<String, double> parts) =>
    _normalize(parts);

Map<String, double> _normalize(Map<String, double> values) {
  final keys = values.keys.toList()..sort();
  var maximum = 0.0;
  for (final key in keys) {
    final value = values[key]!;
    if (key.isEmpty || !value.isFinite || value < 0) {
      throw ArgumentError(
        'Expected nonempty IDs and finite nonnegative values',
      );
    }
    maximum = math.max(maximum, value);
  }
  if (maximum == 0) return const {};
  // Scaling before summation avoids overflow for large finite inputs.
  final scaled = {for (final key in keys) key: values[key]! / maximum};
  final total = scaled.values.fold(0.0, (sum, value) => sum + value);
  return Map.unmodifiable({for (final key in keys) key: scaled[key]! / total});
}

class ScentProfile {
  ScentProfile._({
    required this.catalogVersion,
    required this.blend,
    required this.families,
    required this.missingProperties,
    required this.sourceRefs,
    required this.containsFictionalData,
  });

  static const engineVersion = 'heuristic-v1';
  static const limitations =
      'Heuristic family weights only; not a validated scent prediction, '
      'safety assessment, manufacturing formula or longevity estimate. '
      'Masking, synergy, concentration, solvent, skin and personal perception '
      'are not modeled.';

  final String catalogVersion;
  final Map<String, double> blend;

  /// Null when empty, incomplete, or all contributions have zero intensity.
  /// No partial profile or invented intensity fallback is returned.
  final Map<String, double>? families;

  /// Ingredient ID -> missing fields, for a future UI to display explicitly.
  final Map<String, List<String>> missingProperties;

  /// Resolve these against the catalog's unchanged provenance/license records.
  final List<String> sourceRefs;
  final bool containsFictionalData;
}

ScentProfile estimateProfile(Catalog catalog, Map<String, double> parts) {
  final blend = normalizeBlend(parts);
  final ingredients = {for (final i in catalog.ingredients) i.id: i};
  final missing = <String, List<String>>{};
  final sources = <String>{};
  final vectors = <String, Map<String, double>>{};
  var fictional = false;
  var maxIntensity = 0.0;
  for (final id in parts.keys) {
    if (!ingredients.containsKey(id)) {
      throw ArgumentError('Unknown ingredient: $id');
    }
  }
  for (final entry in blend.entries) {
    if (entry.value == 0) continue;
    final ingredient = ingredients[entry.key]!;
    sources.addAll(ingredient.sourceRefs);
    fictional |= ingredient.isFictional;
    final vector = _normalize(ingredient.familyWeights);
    vectors[entry.key] = vector;
    final intensity = ingredient.relativeIntensity;
    if (intensity != null && (!intensity.isFinite || intensity < 0)) {
      throw ArgumentError('Invalid relative intensity: ${entry.key}');
    }
    final fields = [
      if (vector.isEmpty) 'familyWeights',
      if (intensity == null) 'relativeIntensity',
    ];
    if (fields.isNotEmpty) missing[entry.key] = List.unmodifiable(fields);
    maxIntensity = math.max(maxIntensity, intensity ?? 0);
  }
  Map<String, double>? families;
  if (blend.isNotEmpty && missing.isEmpty && maxIntensity > 0) {
    final contributions = <String, double>{};
    for (final entry in blend.entries) {
      if (entry.value == 0) continue;
      final weight =
          entry.value *
          (ingredients[entry.key]!.relativeIntensity! / maxIntensity);
      for (final family in vectors[entry.key]!.entries) {
        contributions.update(
          family.key,
          (value) => value + weight * family.value,
          ifAbsent: () => weight * family.value,
        );
      }
    }
    final normalized = _normalize(contributions);
    if (normalized.isNotEmpty) families = normalized;
  }
  return ScentProfile._(
    catalogVersion: catalog.dataVersion,
    blend: blend,
    families: families,
    missingProperties: Map.unmodifiable(missing),
    sourceRefs: List.unmodifiable(sources.toList()..sort()),
    containsFictionalData: fictional,
  );
}

/// Cosine similarity of nonnegative family vectors, not a probability of scent
/// identity. Null means either vector has no direction. This function supplies
/// no accord dataset; callers must retain provenance for any reference vector.
double? accordSimilarity(
  Map<String, double> profile,
  Map<String, double> accord,
) {
  final a = _normalize(profile);
  final b = _normalize(accord);
  if (a.isEmpty || b.isEmpty) return null;
  var dot = 0.0;
  var normA = 0.0;
  var normB = 0.0;
  for (final entry in a.entries) {
    dot += entry.value * (b[entry.key] ?? 0);
    normA += entry.value * entry.value;
  }
  for (final value in b.values) {
    normB += value * value;
  }
  return (dot / math.sqrt(normA * normB)).clamp(0.0, 1.0);
}
