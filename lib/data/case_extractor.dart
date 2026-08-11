import 'dart:convert';
import 'dart:io';

import 'package:pluto/domain/step.dart';

/// The `samples`/`tests` a code step's `step_NN_test.dart` declares.
class ExtractedCases {
  /// Cases shown to the student (Stepik `samples`).
  final List<TestCase> samples;

  /// Cases the submission is graded against (Stepik `test_cases`).
  final List<TestCase> tests;

  const ExtractedCases({required this.samples, required this.tests});

  static const empty = ExtractedCases(samples: [], tests: []);
}

/// Runs a code step's `step_NN_test.dart` in collect mode and reads back the
/// cases it declares.
///
/// The test file (via the generated `_kit.dart`) writes its cases as JSON to
/// the path named in `PLUTO_COLLECT` instead of grading them, so the one file
/// is both a local test (`dart run step_NN_test.dart`) and the wire source.
class CaseExtractor {
  const CaseExtractor();

  Future<ExtractedCases> extract(String testFilePath) async {
    final tempDir = Directory.systemTemp.createTempSync('pluto_cases');
    final out = File('${tempDir.path}${Platform.pathSeparator}cases.json');
    try {
      final result = await Process.run(
        'dart',
        [
          'run',
          testFilePath,
        ],
        environment: {'PLUTO_COLLECT': out.path},
      );

      if (result.exitCode != 0) {
        throw 'Failed to extract cases from `$testFilePath`:\n'
            '${result.stdout}${result.stderr}';
      }

      final json = jsonDecode(out.readAsStringSync()) as Map<String, dynamic>;
      return ExtractedCases(
        samples: _cases(json['samples']),
        tests: _cases(json['tests']),
      );
    } finally {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    }
  }

  static List<TestCase> _cases(Object? raw) => [
    for (final pair in raw as List)
      TestCase(input: (pair as List)[0] as String, output: pair[1] as String),
  ];
}
