import 'package:pluto/domain/remote_course.dart';
import 'package:pluto/markdown/html_to_markdown.dart';
import 'package:pluto/stepik_api/raw_stepik_api.dart';

class ExportedFile {
  final List<String> segments;
  final String content;

  const ExportedFile({required this.segments, required this.content});
}

class MarkdownExportRenderer {
  const MarkdownExportRenderer();

  List<ExportedFile> render(CourseEntity entity) {
    final files = <ExportedFile>[
      ExportedFile(segments: const ['course.md'], content: _courseMd(entity)),
    ];

    for (final sectionId in entity.course.sections) {
      final section = entity.getSectionById(sectionId);
      if (section == null) continue;
      final sectionDir = 'section_${_pad(section.position)}';

      for (final unitId in section.units) {
        final unit = entity.getUnitById(unitId);
        if (unit == null) continue;
        final unitDir = 'unit_${_pad(unit.position)}';

        final lesson = entity.getLessonById(unit.lesson);
        if (lesson == null) continue;

        for (final stepId in lesson.steps) {
          final step = entity.getStepById(stepId);
          if (step == null) continue;

          files.add(
            ExportedFile(
              segments: [
                sectionDir,
                unitDir,
                'step_${_pad(step.position)}.md',
              ],
              content: _stepMd(step),
            ),
          );
        }
      }
    }

    return files;
  }

  String _courseMd(CourseEntity entity) {
    final course = entity.course;
    final sb = StringBuffer()
      ..writeln('# ${course.title}')
      ..writeln();

    final summary = htmlToMarkdown(course.summary);
    if (summary.isNotEmpty) {
      sb
        ..writeln(summary)
        ..writeln();
    }

    sb
      ..writeln('## Содержание')
      ..writeln();

    for (final sectionId in course.sections) {
      final section = entity.getSectionById(sectionId);
      if (section == null) continue;
      final sectionDir = 'section_${_pad(section.position)}';

      sb
        ..writeln('### ${section.position}. ${section.title}')
        ..writeln();

      for (final unitId in section.units) {
        final unit = entity.getUnitById(unitId);
        if (unit == null) continue;
        final unitDir = 'unit_${_pad(unit.position)}';

        final lesson = entity.getLessonById(unit.lesson);
        if (lesson == null) continue;

        sb.writeln('- ${lesson.title}');

        for (final stepId in lesson.steps) {
          final step = entity.getStepById(stepId);
          if (step == null) continue;
          final path = '$sectionDir/$unitDir/step_${_pad(step.position)}.md';
          sb.writeln('  - [Шаг ${step.position}]($path)');
        }
      }

      sb.writeln();
    }

    return sb.toString();
  }

  /// A step file: its HTML body as Markdown, then whatever its type appends.
  String _stepMd(RawStepSourceDto step) {
    final block = step.block;
    final sb = StringBuffer();

    final text = htmlToMarkdown(block.text);
    if (text.isNotEmpty) sb.writeln(text);

    switch (block.name) {
      case 'choice':
        _writeOptions(sb, block);
      case 'code':
        _writeCode(sb, block);
    }

    return sb.toString();
  }

  void _writeOptions(StringBuffer sb, RawStepSourceBlockDto block) {
    final source = block['source'];
    if (source is! Map) return;
    final options = source['options'];
    if (options is! List) return;

    sb
      ..writeln()
      ..writeln('## options')
      ..writeln();

    for (final option in options.whereType<Map<dynamic, dynamic>>()) {
      final isCorrect = option['is_correct'] == true;
      final optionText = (option['text'] as String? ?? '').trim();
      final feedback = (option['feedback'] as String? ?? '').trim();

      sb.writeln('- [${isCorrect ? 'x' : ' '}] $optionText');
      if (feedback.isNotEmpty) {
        for (final line in feedback.split('\n')) {
          sb.writeln('  > $line');
        }
      }
    }
  }

  void _writeCode(StringBuffer sb, RawStepSourceBlockDto block) {
    final options = block['options'];
    final source = block['source'];

    final samples = options is Map ? options['samples'] : null;
    final tests = source is Map ? source['test_cases'] : null;

    _writeFence(sb, 'samples', _flattenCases(samples));
    _writeFence(sb, 'tests', _flattenCases(tests));
    // The starter code Stepik returns is a generic per-language placeholder,
    // never the author's, so the `dart` fence is left empty deliberately.
    _writeFence(sb, 'dart', '');
  }

  String _flattenCases(Object? cases) {
    if (cases is! List) return '';
    return [
      for (final pair in cases.whereType<List<dynamic>>())
        for (final value in pair) '$value'.trimRight(),
    ].join('\n');
  }

  void _writeFence(StringBuffer sb, String lang, String content) {
    sb
      ..writeln()
      ..writeln('```$lang');
    if (content.trimRight().isNotEmpty) sb.writeln(content.trimRight());
    sb.writeln('```');
  }

  String _pad(int position) => position.toString().padLeft(2, '0');
}
