import 'package:pluto/commands/export/markdown_export_renderer.dart';
import 'package:pluto/domain/remote_course.dart';
import 'package:pluto/stepik_api/raw_stepik_api.dart';
import 'package:test/test.dart';

void main() {
  CourseEntity buildEntity() {
    final course = RawCourseDto(<String, dynamic>{
      'id': 1,
      'title': 'Пробный курс',
      'summary': '<p>Короткое <strong>описание</strong>.</p>',
      'sections': [10],
    });

    final section = RawSectionDto(<String, dynamic>{
      'id': 10,
      'title': 'Основы',
      'units': [20],
      'position': 1,
      'course': 1,
    });

    final unit = RawUnitDto(<String, dynamic>{
      'id': 20,
      'lesson': 30,
      'position': 1,
      'section': 10,
    });

    final lesson = RawLessonDto.fromJson(<String, dynamic>{
      'id': 30,
      'title': 'Первый урок',
      'is_public': true,
      'language': 'ru',
      'steps': [40, 41, 42],
    });

    final textStep = RawStepSourceDto(<String, dynamic>{
      'id': 40,
      'lesson': 30,
      'position': 1,
      'block': <String, dynamic>{
        'name': 'text',
        'text': '<h2>Привет</h2>',
      },
    });

    final choiceStep = RawStepSourceDto(<String, dynamic>{
      'id': 41,
      'lesson': 30,
      'position': 2,
      'block': <String, dynamic>{
        'name': 'choice',
        'text': '<p>Верно ли это?</p>',
        'source': <String, dynamic>{
          'is_multiple_choice': false,
          'options': [
            <String, dynamic>{
              'is_correct': true,
              'text': 'да',
              'feedback': 'верно',
            },
            <String, dynamic>{
              'is_correct': false,
              'text': 'нет',
              'feedback': '',
            },
          ],
        },
      },
    });

    final codeStep = RawStepSourceDto(<String, dynamic>{
      'id': 42,
      'lesson': 30,
      'position': 3,
      'block': <String, dynamic>{
        'name': 'code',
        'text': '<p>Сложите два числа.</p>',
        'options': <String, dynamic>{
          'samples': [
            ['8 11\n', '19\n'],
          ],
        },
        'source': <String, dynamic>{
          'test_cases': [
            ['8 11\n', '19\n'],
            ['6 7\n', '13\n'],
          ],
        },
      },
    });

    return CourseEntity(
      course: course,
      sections: [section],
      units: [unit],
      lessons: [lesson],
      steps: [textStep, choiceStep, codeStep],
    );
  }

  final files = const MarkdownExportRenderer().render(buildEntity());
  ExportedFile fileAt(String path) =>
      files.firstWhere((f) => f.segments.join('/') == path);

  group('MarkdownExportRenderer', () {
    test('produces course.md and one file per step', () {
      final paths = files.map((f) => f.segments.join('/')).toList();
      expect(paths, [
        'course.md',
        'section_01/unit_01/step_01.md',
        'section_01/unit_01/step_02.md',
        'section_01/unit_01/step_03.md',
      ]);
    });

    test('course.md has title, converted summary and linked TOC', () {
      final md = fileAt('course.md').content;
      expect(md, contains('# Пробный курс'));
      expect(md, contains('Короткое **описание**.'));
      expect(md, contains('## Содержание'));
      expect(md, contains('### 1. Основы'));
      expect(md, contains('- Первый урок'));
      expect(
        md,
        contains('  - [Шаг 1](section_01/unit_01/step_01.md)'),
      );
      expect(
        md,
        contains('  - [Шаг 3](section_01/unit_01/step_03.md)'),
      );
    });

    test('text step body is converted HTML', () {
      expect(fileAt('section_01/unit_01/step_01.md').content.trim(), '## Привет');
    });

    test('choice step renders ## options with checkboxes and feedback', () {
      final md = fileAt('section_01/unit_01/step_02.md').content;
      expect(md, contains('Верно ли это?'));
      expect(md, contains('## options'));
      expect(md, contains('- [x] да'));
      expect(md, contains('  > верно'));
      expect(md, contains('- [ ] нет'));
    });

    test('code step renders samples/tests fences and an empty dart fence', () {
      final md = fileAt('section_01/unit_01/step_03.md').content;
      expect(md, contains('```samples\n8 11\n19\n```'));
      expect(md, contains('```tests\n8 11\n19\n6 7\n13\n```'));
      expect(md, contains('```dart\n```'));
    });
  });
}
