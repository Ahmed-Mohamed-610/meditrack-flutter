import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/drug_result.dart';

abstract interface class DrugSearchService {
  Future<List<DrugResult>> search(String query);
  void dispose();
}

/// Public US FDA labeling lookup, not a lookup of the user's saved medicines.
/// Each field is queried separately with the documented field:"term" syntax.
/// This avoids parser-dependent boolean syntax and balances brand/generic hits.
class MedicineApiService implements DrugSearchService {
  MedicineApiService({http.Client? client})
      : _client = client ?? http.Client(),
        _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;

  @override
  Future<List<DrugResult>> search(String query) async {
    if (query.trim().isEmpty) return [];
    // OpenFDA labels primarily use English terms. Keep only literal word
    // tokens; never let quotes, operators, or wildcards alter query structure.
    final normalized = RegExp(r'[a-zA-Z0-9]+')
        .allMatches(query)
        .map((match) => match.group(0)!)
        .join(' ');
    if (normalized.isEmpty || normalized.length > 80) {
      throw const MedicineApiException(
        'Enter an English brand or generic name, up to 80 characters.',
      );
    }
    final results = await Future.wait([
      _searchField('openfda.brand_name', normalized),
      _searchField('openfda.generic_name', normalized),
    ]);

    // Eliminate duplicate label records without suppressing distinct warnings.
    final seen = <String>{};
    return [
      for (final pair in results)
        for (final item in pair)
          if (seen.add(item.key)) item.value,
    ].take(20).toList(growable: false);
  }

  Future<List<MapEntry<String, DrugResult>>> _searchField(
    String field,
    String term,
  ) async {
    final uri = Uri.https('api.fda.gov', '/drug/label.json', {
      'search': '$field:"$term"',
      'limit': '10',
    });
    final response =
        await _client.get(uri).timeout(const Duration(seconds: 15));
    switch (response.statusCode) {
      case 200:
        break;
      case 404:
        return [];
      case 400:
        throw const MedicineApiException(
          'The FDA service rejected this search. Try a shorter brand or generic name.',
        );
      case 429:
        throw const MedicineApiException(
          'The FDA service is receiving too many requests. Try again later.',
        );
      default:
        throw MedicineApiException(
          'The FDA service is unavailable (HTTP ${response.statusCode}). Please retry later.',
        );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['results'] is! List) {
      throw const FormatException('Unexpected FDA response format.');
    }
    return (decoded['results'] as List)
        .whereType<Map<String, dynamic>>()
        .map(
          (item) => MapEntry(
            (item['id'] ?? jsonEncode(item)).toString(),
            DrugResult.fromJson(item),
          ),
        )
        .toList(growable: false);
  }

  @override
  void dispose() {
    if (_ownsClient) _client.close();
  }
}

/// Offline fixture for the explicit portfolio demonstration mode only.
/// These are fictional examples, not real drug labels or medical guidance.
class DemoMedicineApiService implements DrugSearchService {
  const DemoMedicineApiService();

  @override
  Future<List<DrugResult>> search(String query) async {
    if (!const ['demo', 'sample', 'example']
        .contains(query.trim().toLowerCase())) {
      return [];
    }
    return const [
      DrugResult(
        brandName: 'Demo label A',
        genericName: 'Fictional ingredient',
        manufacturer: 'Sample company',
        purpose: 'Demonstration data only.',
        warnings: 'Not a medicine recommendation. No live data used.',
      ),
    ];
  }

  @override
  void dispose() {}
}

class MedicineApiException implements Exception {
  const MedicineApiException(this.message);
  final String message;

  @override
  String toString() => message;
}
