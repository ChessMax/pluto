import 'dart:convert';
import 'dart:io';

import 'package:html/parser.dart' as html;
import 'package:markdown/markdown.dart';
import 'package:path/path.dart' as p;

const _escape = HtmlEscape(HtmlEscapeMode.element);
final _severity = RegExp(r'^(?:\S.*: )?(Error|Warning|Info|Context): ');

/// Compiles the source exactly as it appears in the rendered code block.
Element renderDartCompilation(String escapedSource) {
  final source = html.parseFragment(escapedSource).text ?? '';
  final directory = Directory.systemTemp.createTempSync('pluto-snippet-');
  try {
    File(p.join(directory.path, 'snippet.dart')).writeAsStringSync(source);
    final executable = Platform.resolvedExecutable;
    final dart = switch (p.basename(executable)) {
      'dart' || 'dart.exe' => executable,
      _ => 'dart',
    };
    final result = Process.runSync(dart, [
      'compile',
      'kernel',
      'snippet.dart',
      '-o',
      'snippet.dill',
    ], workingDirectory: directory.path);
    final lines = const LineSplitter()
        .convert('${result.stdout}\n${result.stderr}'.trimRight())
        .where(
          (line) =>
              line != 'Compiling snippet.dart to kernel file snippet.dill.' &&
              line != 'Bad state: Generating kernel failed!',
        )
        .skipWhile((line) => line.isEmpty)
        .toList();
    while (lines.isNotEmpty && lines.last.isEmpty) {
      lines.removeLast();
    }

    if (result.exitCode != 0 &&
        !lines.any((line) => _severity.firstMatch(line)?[1] == 'Error')) {
      throw StateError(
        'Could not compile Dart snippet (exit ${result.exitCode}).\n'
        '${result.stdout}${result.stderr}',
      );
    }
    if (result.exitCode == 0) {
      lines.add('Compilation succeeded.');
    }

    return Element('details', [
      Element.text('summary', 'Результат компиляции'),
      Element('pre', [
        for (final (index, line) in lines.indexed) ...[
          if (index > 0) Text('\n'),
          _renderDiagnosticLine(line),
        ],
      ]),
    ]);
  } finally {
    directory.deleteSync(recursive: true);
  }
}

Node _renderDiagnosticLine(String line) {
  final color = switch (_severity.firstMatch(line)?[1]) {
    'Error' => '#a61b1b',
    'Warning' => '#805400',
    'Info' || 'Context' => '#245b8a',
    _ => null,
  };
  final text = _escape.convert(line);
  return color == null
      ? Text(text)
      : (Element.text('span', text)..attributes['style'] = 'color:$color;');
}
