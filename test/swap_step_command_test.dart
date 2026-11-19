import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:pluto/commands/swap/swap_command.dart';
import 'package:pluto/data/source_repository.dart';
import 'package:pluto/domain/course.dart';
import 'package:pluto/domain/lesson.dart';
import 'package:pluto/domain/section.dart';
import 'package:pluto/domain/step.dart';
import 'package:pluto/domain/unit.dart';
import 'package:test/test.dart';

void main() {
  const repository = SourceRepository();
  late Directory dir;
  late CommandRunner<void> runner;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('pluto_swap_');
    runner = CommandRunner<void>('pluto', 'Test')..addCommand(SwapCommand());
    await repository.writeCourse(
      Course(
        id: null,
        title: 'Test',
        sections: [
          Section(
            id: null,
            position: 1,
            title: 'Section',
            description: '',
            units: [
              Unit(
                id: null,
                position: 1,
                lesson: Lesson(
                  id: null,
                  title: 'Lesson',
                  steps: [
                    const TextStep(id: 5, position: 1, text: 'First'),
                    const TextStep(id: 6, position: 2, text: 'Second'),
                    const TextStep(id: 7, position: 3, text: 'Third'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      dir.path,
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> swap(List<String> positions) => runner.run([
    'swap',
    'step',
    '-p',
    dir.path,
    '-s',
    '1',
    '-u',
    '1',
    ...positions,
  ]);

  test('exchanges nonadjacent steps and their companion files', () async {
    final unit = '${dir.path}/source/section_01/unit_01';
    for (final suffix in ['.dart', '_starter.dart', '_test.dart']) {
      File('$unit/step_01$suffix').writeAsStringSync('first$suffix');
    }
    File('$unit/step_03.dart').writeAsStringSync('third solution');
    await swap(['1', '3']);
    final steps = (await repository.readCourse(
      dir.path,
    )).sections.single.units.single.lesson.steps;
    expect(steps.map((s) => s.id), [7, 6, 5]);
    expect(steps.map((s) => s.text), ['Third', 'Second', 'First']);
    expect(steps.map((s) => s.position), [1, 2, 3]);
    expect(File('$unit/step_01.dart').readAsStringSync(), 'third solution');
    for (final suffix in ['.dart', '_starter.dart', '_test.dart']) {
      expect(File('$unit/step_03$suffix').readAsStringSync(), 'first$suffix');
    }
    expect(File('$unit/step_01_starter.dart').existsSync(), isFalse);
    expect(File('$unit/step_01_test.dart').existsSync(), isFalse);
    expect(
      Directory(unit).listSync().any((f) => f.path.endsWith('.moving')),
      isFalse,
    );
  });

  for (final positions in [
    ['1', '3'],
    ['3', '1'],
  ]) {
    test(
      'swaps code and multiple choice with files intact: $positions',
      () async {
        final unit = '${dir.path}/source/section_01/unit_01';
        File('$unit/step_01.md').writeAsStringSync(
          '---\nid: 5\ntype: code\n---\nProgram\n',
        );
        File('$unit/step_03.md').writeAsStringSync(
          '---\nid: 7\ntype: multiple_choice\n---\nPick\n\n## options\n\n'
          '- [x] A\n- [x] B\n- [ ] C\n',
        );
        final contents = {
          '.dart': 'void main() => print(42);\n',
          '_starter.dart': 'void main() {}\n',
          '_test.dart':
              'import "dart:io";\n'
              'void main() => File(Platform.environment["PLUTO_COLLECT"]!)'
              ".writeAsStringSync('{\"samples\":[],\"tests\":[]}');\n",
        };
        for (final entry in contents.entries) {
          File('$unit/step_01${entry.key}').writeAsStringSync(entry.value);
        }
        final before = {
          for (final f in Directory(unit).listSync().whereType<File>())
            f.path: f.readAsStringSync(),
        };
        await swap(positions);
        final steps = (await repository.readCourse(
          dir.path,
        )).sections.single.units.single.lesson.steps;
        expect(steps.first, isA<ChoiceStep>());
        expect(steps.last, isA<CodeStep>());
        expect(
          (steps.last as CodeStep).solution,
          contents['.dart']!.trimRight(),
        );
        expect(
          (steps.last as CodeStep).code,
          contents['_starter.dart']!.trimRight(),
        );
        for (final entry in contents.entries) {
          expect(
            File('$unit/step_03${entry.key}').readAsStringSync(),
            entry.value,
          );
          expect(File('$unit/step_01${entry.key}').existsSync(), isFalse);
        }
        await swap(positions);
        expect({
          for (final f in Directory(unit).listSync().whereType<File>())
            f.path: f.readAsStringSync(),
        }, before);
      },
    );
  }

  test('exchanges adjacent steps using default section and unit', () async {
    await runner.run(['swap', 'step', '-p', dir.path, '2', '1']);
    final steps = (await repository.readCourse(
      dir.path,
    )).sections.single.units.single.lesson.steps;
    expect(steps.map((s) => s.id), [6, 5, 7]);
  });

  for (final positions in [
    ['2', '2'],
    ['0', '2'],
    ['1', '4'],
    ['abc', '2'],
    ['1'],
    ['1', '2', '3'],
  ]) {
    test('handles $positions without modifying files', () async {
      Map<String, String> snapshot() => {
        for (final f in dir.listSync(recursive: true).whereType<File>())
          f.path: f.readAsStringSync(),
      };
      final before = snapshot();
      if (positions.join(',') == '2,2') {
        await swap(positions);
      } else {
        await expectLater(swap(positions), throwsA(isA<UsageException>()));
      }
      expect(snapshot(), before);
    });
  }
}
