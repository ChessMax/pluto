import 'package:pluto/data/step_mapper.dart';
import 'package:pluto/domain/step.dart';
import 'package:test/test.dart';

void main() {
  Map<String, Object?> sourceOf(ParsonsStep step) {
    final dto = stepToDto(step.copyWith(renderedText: '<p>q</p>'), 1);
    final block = dto['block'] as Map<String, Object?>;
    return block['source'] as Map<String, Object?>;
  }

  List<Map<String, Object?>> linesOf(ParsonsStep step) =>
      (sourceOf(step)['lines'] as List).cast<Map<String, Object?>>();

  ParsonsStep parsons(String code) => ParsonsStep(
    id: null,
    position: 1,
    text: 'q',
    language: 'dart',
    code: code,
  );

  test('Should turn 2-space Dart indentation into integer levels', () {
    final lines = linesOf(
      parsons("void main() {\n  print('hi');\n}"),
    );
    expect(lines.map((l) => l['text']), [
      'void main() {',
      "print('hi');",
      '}',
    ]);
    expect(lines.map((l) => l['level']), [0, 1, 0]);
  });

  test('Should derive the unit from the smallest positive indent', () {
    final lines = linesOf(parsons('a\n    b\n        c'));
    expect(lines.map((l) => l['level']), [0, 1, 2]);
  });

  test('Should send Stepik display indent and language', () {
    final source = sourceOf(parsons('a'));
    expect(source['indent'], 4);
    expect(source['language'], 'dart');
  });

  test('Should reject an indent that is not a multiple of the unit', () {
    expect(() => linesOf(parsons('a\n  b\n   c')), throwsA(isA<String>()));
  });

  test('Should reject tab indentation', () {
    expect(() => linesOf(parsons('a\n\tb')), throwsA(isA<String>()));
  });
}
