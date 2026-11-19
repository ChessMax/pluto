import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:pluto/commands/add/add_command.dart';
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
    dir = Directory.systemTemp.createTempSync('pluto_add_text_');
    runner = CommandRunner<void>('pluto', 'Test')..addCommand(AddCommand());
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

  Future<List<Step>> readSteps() async => (await repository.readCourse(
    dir.path,
  )).sections.single.units.single.lesson.steps;

  for (final command in ['text', 'step']) {
    for (final flag in ['--at', '-a']) {
      test('add $command $flag inserts and preserves existing steps', () async {
        await runner.run([
          'add',
          command,
          '-p',
          dir.path,
          flag,
          '2',
          '-t',
          'Inserted',
        ]);
        final steps = await readSteps();
        expect(steps.every((step) => step is TextStep), isTrue);
        expect(steps.map((step) => step.text), ['First', 'Inserted', 'Second']);
        expect(steps.map((step) => step.position), [1, 2, 3]);
        expect(steps.map((step) => step.id), [5, null, 6]);
      });
    }
  }

  test('add text appends by default', () async {
    await runner.run(['add', 'text', '-p', dir.path, '-t', 'Last']);
    expect((await readSteps()).map((step) => step.text), [
      'First',
      'Second',
      'Last',
    ]);
  });

  for (final at in ['0', '-1', 'abc', '4']) {
    test('add text rejects --at $at without changing the lesson', () async {
      await expectLater(
        runner.run(['add', 'text', '-p', dir.path, '--at', at]),
        throwsA(isA<UsageException>()),
      );
      expect((await readSteps()).map((step) => step.text), ['First', 'Second']);
    });
  }
}
