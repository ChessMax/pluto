import 'dart:io';

import 'package:path/path.dart';
import 'package:pluto/data/step_files.dart';
import 'package:test/test.dart';

void main() {
  group('StepFiles.positionOf', () {
    test('reads the position from a step document name', () {
      expect(StepFiles.positionOf('a/b/step_04.md'), 4);
      expect(StepFiles.positionOf('step_12.md'), 12);
    });

    test('rejects non-document names', () {
      expect(StepFiles.positionOf('step_04.dart'), isNull);
      expect(StepFiles.positionOf('step_04_test.dart'), isNull);
      expect(StepFiles.positionOf('lesson_01.md'), isNull);
      expect(StepFiles.positionOf('stepX.md'), isNull);
    });
  });

  test('paths follow the step_NN convention, zero-padded', () {
    final files = StepFiles(unitDir: 'u', position: 7);
    expect(basename(files.doc), 'step_07.md');
    expect(basename(files.solution), 'step_07.dart');
    expect(basename(files.starter), 'step_07_starter.dart');
    expect(basename(files.test), 'step_07_test.dart');
    expect(files.all, [files.doc, files.solution, files.starter, files.test]);
  });

  test('fromDoc parses position and unit dir, throws on a non-step path', () {
    final files = StepFiles.fromDoc(join('s', 'u', 'step_03.md'));
    expect(files.position, 3);
    expect(files.unitDir, join('s', 'u'));
    expect(() => StepFiles.fromDoc('lesson_01.md'), throwsArgumentError);
  });

  group('renameTo', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('pluto_step_files'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('moves only the files that exist, keeping their contents', () async {
      final src = StepFiles(unitDir: dir.path, position: 2);
      // A code step: document plus all three .dart siblings.
      File(src.doc).writeAsStringSync('doc');
      File(src.solution).writeAsStringSync('solution');
      File(src.starter).writeAsStringSync('starter');
      File(src.test).writeAsStringSync('test');

      final moved = await src.renameTo(5);

      expect(moved.position, 5);
      expect(src.all.map((p) => File(p).existsSync()), everyElement(isFalse));
      expect(File(moved.doc).readAsStringSync(), 'doc');
      expect(File(moved.solution).readAsStringSync(), 'solution');
      expect(File(moved.starter).readAsStringSync(), 'starter');
      expect(File(moved.test).readAsStringSync(), 'test');
    });

    test('a text step moves its document alone', () async {
      final src = StepFiles(unitDir: dir.path, position: 1);
      File(src.doc).writeAsStringSync('text step');

      final moved = await src.renameTo(2);

      expect(File(moved.doc).readAsStringSync(), 'text step');
      expect(File(moved.solution).existsSync(), isFalse);
      expect(File(moved.starter).existsSync(), isFalse);
      expect(File(moved.test).existsSync(), isFalse);
    });
  });
}
