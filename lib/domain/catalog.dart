import 'dart:convert';

/// Provenance describes evidence, not scientific or safety validation.
class SourceRecord {
  SourceRecord.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      title = json['title'] as String,
      locator = json['locator'] as String,
      license = json['license'] as String,
      rightsStatus = json['rightsStatus'] as String,
      verificationStatus = json['verificationStatus'] as String,
      reviewedAt = json['reviewedAt'] as String?,
      notes = json['notes'] as String;

  final String id,
      title,
      locator,
      license,
      rightsStatus,
      verificationStatus,
      notes;
  final String? reviewedAt;
}

class Ingredient {
  Ingredient.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      nameKo = json['nameKo'] as String,
      nameEn = json['nameEn'] as String,
      type = json['type'] as String,
      note = json['note'] as String,
      description = json['description'] as String,
      descriptionEn = json['descriptionEn'] as String? ??
          'A fictional UI fixture with arbitrary properties, unrelated to real materials.',
      moodTag = json['moodTag'] as String?,
      isFictional = json['isFictional'] as bool,
      sourceRefs = List<String>.unmodifiable(json['sourceRefs'] as List),
      familyWeights = Map<String, double>.unmodifiable(
        (json['familyWeights'] as Map<String, dynamic>).map(
          (key, value) => MapEntry(key, (value as num).toDouble()),
        ),
      ),
      cas = json['cas'] as String?,
      relativeIntensity = (json['relativeIntensity'] as num?)?.toDouble(),
      volatilityClass = json['volatilityClass'] as String?;

  final String id, nameKo, nameEn, type, note, description, descriptionEn;
  final String? moodTag;
  final bool isFictional;
  final List<String> sourceRefs;
  final Map<String, double> familyWeights;
  final String? cas, volatilityClass;
  final double? relativeIntensity;
}

class Catalog {
  Catalog._(this.dataVersion, this.sources, this.ingredients);

  factory Catalog.parse(String contents) {
    final json = jsonDecode(contents) as Map<String, dynamic>;
    final version = json['dataVersion'] as String;
    final sources = (json['sources'] as List)
        .map((row) => SourceRecord.fromJson(row as Map<String, dynamic>))
        .toList();
    final ingredients = (json['ingredients'] as List)
        .map((row) => Ingredient.fromJson(row as Map<String, dynamic>))
        .toList();
    if (version.isEmpty ||
        sources.map((s) => s.id).toSet().length != sources.length ||
        ingredients.map((i) => i.id).toSet().length != ingredients.length) {
      throw const FormatException('Missing version or duplicate identifiers');
    }
    for (final source in sources) {
      if (source.id.isEmpty ||
          source.locator.isEmpty ||
          source.license.isEmpty ||
          !{
            'unreviewed',
            'verified',
            'fictional',
          }.contains(source.verificationStatus) ||
          !{
            'unverified',
            'permitted',
            'restricted',
          }.contains(source.rightsStatus) ||
          (source.verificationStatus == 'verified' &&
              (source.reviewedAt == null ||
                  DateTime.tryParse(source.reviewedAt!) == null))) {
        throw const FormatException('Incomplete provenance');
      }
    }
    for (final ingredient in ingredients) {
      if (ingredient.id.isEmpty ||
          ingredient.sourceRefs.isEmpty ||
          ingredient.sourceRefs.any((id) => !sources.any((s) => s.id == id)) ||
          ingredient.familyWeights.values.any((v) => !v.isFinite || v < 0)) {
        throw const FormatException('Invalid ingredient or source reference');
      }
      // Unreviewed real data must never silently enter the shipped catalog.
      if (!ingredient.isFictional &&
          ingredient.sourceRefs.any((id) {
            final source = sources.singleWhere((s) => s.id == id);
            return source.verificationStatus != 'verified' ||
                source.rightsStatus != 'permitted';
          })) {
        throw const FormatException(
          'Real data requires reviewed reuse evidence',
        );
      }
    }
    return Catalog._(
      version,
      List.unmodifiable(sources),
      List.unmodifiable(ingredients),
    );
  }

  final String dataVersion;
  final List<SourceRecord> sources;
  final List<Ingredient> ingredients;

  List<Ingredient> search(String query, {String? family, String? note}) {
    final normalized = query.trim().toLowerCase();
    return ingredients
        .where(
          (i) =>
              '${i.nameKo} ${i.nameEn}'.toLowerCase().contains(normalized) &&
              (family == null || i.familyWeights.containsKey(family)) &&
              (note == null || i.note == note),
        )
        .toList();
  }
}
