import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;
import 'package:pluto/commands/add/add_command.dart';
import 'package:pluto/data/source_repository.dart';
import 'package:pluto/data/step_mapper.dart';
import 'package:pluto/domain/course.dart';
import 'package:pluto/domain/lesson.dart';
import 'package:pluto/domain/section.dart';
import 'package:pluto/domain/step.dart';
import 'package:pluto/domain/unit.dart';
import 'package:pluto/md/items_parser.dart';
import 'package:pluto/md/step_format.dart';
import 'package:pluto/preview/preview_index.dart';
import 'package:pluto/preview/preview_page.dart';
import 'package:test/test.dart';

void main() {
  const step = SortingStep(
    id: 42,
    position: 2,
    text: 'Order these.',
    label: 'order',
    items: ['1 < 2', 'a = b', 'Третий'],
  );

  test('sorting format preserves ordered items and metadata without drift', () {
    const format = StepFormat();
    final source = format.write(step);
    final read = format.read(source, position: 2) as SortingStep;
    expect(read.id, 42);
    expect(read.position, 2);
    expect(read.label, 'order');
    expect(read.text, step.text);
    expect(read.items, step.items);
    expect(format.write(read), source);
  });

  test(
    'items section stops at the next heading and keeps surrounding prose',
    () {
      final (text, items) = const ItemsParser().parse(
        'Before\n\n## items\n\n- two\n- one\n\n## After\nMore',
      );
      expect(items, ['two', 'one']);
      expect(text, 'Before\n\n## After\nMore');
      final (unchanged, absent) = const ItemsParser().parse('Question');
      expect(unchanged, 'Question');
      expect(absent, isEmpty);
    },
  );

  test('malformed items fail with a line number', () {
    for (final item in ['-', '-   ', '1. item', 'plain text']) {
      expect(
        () => const ItemsParser().parse('## items\n$item'),
        throwsA(contains('Line 2')),
      );
    }
  });

  test('sorting mapper sends ordered strings as source options', () {
    final rendered = step.copyWith(renderedText: '<p>Order these.</p>');
    final block = stepToDto(rendered, 7)['block'] as Map;
    expect(block['name'], 'sorting');
    expect(block['text'], '<p>Order these.</p>');
    expect(block['options'], isEmpty);
    expect(block['source'], {'options': step.items});
    expect(rendered.label, step.label);
    expect(rendered.items, step.items);
  });

  test('sorting rejects empty and ambiguous solutions before upload', () {
    for (final items in <List<String>>[
      [],
      ['a', 'a'],
      [''],
    ]) {
      final invalid = SortingStep(
        id: null,
        position: 1,
        text: '',
        renderedText: '',
        items: items,
      );
      expect(() => stepToDto(invalid, 1), throwsA(isA<String>()));
    }
  });

  test(
    'add sorting inserts a readable template and shifts existing steps',
    () async {
      final dir = Directory.systemTemp.createTempSync('pluto_sorting_');
      addTearDown(() => dir.deleteSync(recursive: true));
      const repository = SourceRepository();
      final course = Course(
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
                    const TextStep(id: 5, position: 1, text: 'Existing'),
                  ],
                ),
              ),
            ],
          ),
        ],
      );
      await repository.writeCourse(course, dir.path);
      final runner = CommandRunner<void>('pluto', 'Test')
        ..addCommand(AddCommand());
      await runner.run([
        'add',
        'sorting',
        '-p',
        dir.path,
        '-s',
        '1',
        '-u',
        '1',
        '--at',
        '1',
        '-t',
        'Sort ascending',
      ]);
      final read = await repository.readCourse(dir.path);
      final steps = read.sections.single.units.single.lesson.steps;
      expect(steps, hasLength(2));
      expect(steps.first, isA<SortingStep>());
      expect(steps.first.text, 'Sort ascending');
      expect((steps.first as SortingStep).items, [
        'First item',
        'Second item',
        'Third item',
      ]);
      expect(steps.last.id, 5);
      expect(steps.last.position, 2);
      final index = PreviewIndex.build(read);
      final page = const PreviewPage().stepPage(index, index.lessons.single, 1);
      expect(
        page,
        contains(
          '<ol><li>First item</li><li>Second item</li><li>Third item</li></ol>',
        ),
      );
      expect(
        File(
          p.join(dir.path, 'source', 'section_01', 'unit_01', 'step_01.md'),
        ).existsSync(),
        isTrue,
      );
    },
  );
}
