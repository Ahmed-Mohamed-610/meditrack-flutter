class DrugResult {
  const DrugResult({
    required this.brandName,
    required this.genericName,
    required this.manufacturer,
    required this.purpose,
    required this.warnings,
  });

  final String brandName;
  final String genericName;
  final String manufacturer;
  final String purpose;
  final String warnings;

  factory DrugResult.fromJson(Map<String, dynamic> json) {
    // OpenFDA places brand, generic, and manufacturer names inside `openfda`.
    // Some fixtures/older responses may expose the same fields at the root,
    // so keep a safe root-level fallback.
    final openFda = json['openfda'];
    final metadata = openFda is Map
        ? Map<String, dynamic>.from(openFda)
        : const <String, dynamic>{};

    // A label section can contain several paragraphs. Keep their source order
    // even when an earlier item in the response is blank or malformed.
    String text(Object? value, {String separator = ', '}) {
      final items = value is List ? value : [value];
      final joined = items
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .join(separator);
      return joined.isEmpty ? 'Not listed' : joined;
    }

    String field(String key) => text(metadata[key] ?? json[key]);

    return DrugResult(
      brandName: field('brand_name'),
      genericName: field('generic_name'),
      manufacturer: field('manufacturer_name'),
      purpose: text(json['indications_and_usage'], separator: '\n\n'),
      warnings: text(json['warnings'], separator: '\n\n'),
    );
  }
}
