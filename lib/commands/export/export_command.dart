import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart';
import 'package:pluto/commands/export/markdown_export_renderer.dart';
import 'package:pluto/data/initialize_stepik_client.dart';
import 'package:pluto/domain/remote_course.dart';
import 'package:pluto/domain/stepik_repository.dart';

class ExportCommand extends Command<void> {
  static final _jsonEncoder = JsonEncoder.withIndent('  ');

  @override
  String get name => 'export';

  @override
  String get description => 'Exports a Stepik course to disk (markdown or json).';

  ExportCommand() {
    argParser.addOption(
      'format',
      abbr: 'f',
      allowed: ['md', 'json'],
      defaultsTo: 'md',
      help: 'Output format.',
    );
  }

  @override
  Future<void> run() async {
    final results = argResults!;

    final courseIdArg = results.rest.isNotEmpty ? results.rest[0] : null;
    final courseId = int.tryParse(courseIdArg ?? '');
    if (courseId == null) {
      throw UsageException('Expected a numeric course id.', usage);
    }

    final format = results.option('format');

    final rawApi = (await initializeStepikClient()).rawApi;
    final entity = await StepikRepository(rawApi).readCourse(courseId);

    final exportRoot = join(
      'export',
      '${courseId}_${DateFormat('yyyyMMddHHmm').format(DateTime.now())}',
    );

    final files = switch (format) {
      'json' => _jsonFiles(entity),
      _ => const MarkdownExportRenderer().render(entity),
    };

    for (final file in files) {
      _write(join(exportRoot, joinAll(file.segments)), file.content);
    }

    print('Exported course $courseId ($format) to `$exportRoot`.');
  }

  List<ExportedFile> _jsonFiles(CourseEntity entity) {
    final files = <ExportedFile>[
      ExportedFile(
        segments: const ['course.json'],
        content: _jsonEncoder.convert(entity.course),
      ),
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
              segments: [sectionDir, unitDir, 'step_${_pad(step.position)}.json'],
              content: _jsonEncoder.convert(step),
            ),
          );
        }
      }
    }

    return files;
  }

  void _write(String path, String content) {
    Directory(dirname(path)).createSync(recursive: true);
    File(path).writeAsStringSync(content);
  }

  String _pad(int position) => position.toString().padLeft(2, '0');
}
