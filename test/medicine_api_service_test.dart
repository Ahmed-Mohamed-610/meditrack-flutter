import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meditrack/services/medicine_api_service.dart';

Map<String, dynamic> label(String id) => {
      'id': id,
      'openfda': {
        'brand_name': ['Example'],
        'generic_name': ['example ingredient'],
        'manufacturer_name': ['Example Labs'],
      },
      'indications_and_usage': ['For demonstration'],
      'warnings': ['Read the label'],
    };

void main() {
  test(
    'literal field queries encode input and deduplicate exact label IDs',
    () async {
      final uris = <Uri>[];
      final service = MedicineApiService(
        client: MockClient((request) async {
          uris.add(request.url);
          return http.Response(
            jsonEncode({
              'results': [label('same-label')],
            }),
            200,
          );
        }),
      );
      final results = await service.search('brand "with" spaces & symbols');
      expect(uris, hasLength(2));
      expect(
        uris.every(
          (uri) => uri.host == 'api.fda.gov' && uri.path == '/drug/label.json',
        ),
        isTrue,
      );
      expect(
        uris.map((uri) => uri.queryParameters['search']),
        unorderedEquals([
          'openfda.brand_name:"brand with spaces symbols"',
          'openfda.generic_name:"brand with spaces symbols"',
        ]),
      );
      expect(results.single.brandName, 'Example');
      expect(results.single.genericName, 'example ingredient');
    },
  );

  test('404 from one field does not hide a match from the other', () async {
    final service = MedicineApiService(
      client: MockClient(
        (request) async => request.url.queryParameters['search']!.startsWith(
          'openfda.brand_name',
        )
            ? http.Response('{}', 404)
            : http.Response(
                jsonEncode({
                  'results': [label('generic')],
                }),
                200,
              ),
      ),
    );
    expect(await service.search('generic'), hasLength(1));
  });

  test('no results from either search returns empty', () async {
    final service = MedicineApiService(
      client: MockClient((_) async => http.Response('{}', 404)),
    );
    expect(await service.search('missing medicine'), isEmpty);
  });

  test(
    'blank input makes no network request; punctuation-only input rejected',
    () async {
      final service = MedicineApiService(
        client: MockClient((_) async => throw StateError('Not expected')),
      );
      expect(await service.search('   '), isEmpty);
      await expectLater(
        service.search('?!'),
        throwsA(isA<MedicineApiException>()),
      );
    },
  );

  for (final status in [400, 429, 503]) {
    test('HTTP $status yields an actionable error', () async {
      final service = MedicineApiService(
        client: MockClient((_) async => http.Response('{}', status)),
      );
      await expectLater(
        service.search('medicine'),
        throwsA(isA<MedicineApiException>()),
      );
    });
  }

  test('malformed successful response is not treated as no match', () async {
    final service = MedicineApiService(
      client: MockClient((_) async => http.Response('{}', 200)),
    );
    await expectLater(service.search('medicine'), throwsFormatException);
  });

  test('explicit demo fixture is local and visibly fictional', () async {
    final service = const DemoMedicineApiService();
    expect((await service.search('demo')).single.brandName, 'Demo label A');
    expect(await service.search('unrelated term'), isEmpty);
  });
}
