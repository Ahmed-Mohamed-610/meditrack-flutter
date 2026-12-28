// Optional live test with a public, fixed catalog term only. Do not add user data.
import 'dart:io';
import 'package:meditrack/services/medicine_api_service.dart';

Future<void> main() async {
  final service = MedicineApiService();
  try {
    final results = await service.search('acetaminophen');
    stdout.writeln(
        'OpenFDA fixed example: received ${results.length} label records.');
    if (results.isEmpty) exitCode = 1;
  } catch (error) {
    stderr.writeln('OpenFDA live example unavailable: $error');
    exitCode = 1;
  } finally {
    service.dispose();
  }
}
