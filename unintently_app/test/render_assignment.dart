import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:unintently/models/assignment_doc.dart';
import 'package:unintently/services/pdf_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Render assignment PDF from ASSIGNMENT_JSON', () async {
    final jsonPath = Platform.environment['ASSIGNMENT_JSON'];
    final outPath = Platform.environment['ASSIGNMENT_OUT'];

    if (jsonPath == null || jsonPath.isEmpty || outPath == null || outPath.isEmpty) {
      fail('ASSIGNMENT_JSON and ASSIGNMENT_OUT environment variables are required.');
    }

    final file = File(jsonPath);
    if (!file.existsSync()) {
      fail('Input JSON not found: $jsonPath');
    }

    final raw = json.decode(await file.readAsString()) as Map<String, dynamic>;
    final doc = AssignmentDoc.fromMap(raw);
    final bytes = await PdfExportService.generatePdf(doc);

    final outFile = File(outPath);
    await outFile.parent.create(recursive: true);
    await outFile.writeAsBytes(bytes);
    print('RENDERED_PDF=$outPath (${bytes.length} bytes)');
  });
}
