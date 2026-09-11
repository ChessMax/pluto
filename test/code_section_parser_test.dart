import 'package:pluto/md/code_section_parser.dart';
import 'package:test/test.dart';

void main() {
  MdCode parse(String source) => const CodeSectionParser().parse(source);

  test('Should report no section when there is none', () {
    final result = parse('Just a step body.');
    expect(result.code, isNull);
    expect(result.language, isNull);
    expect(result.content, 'Just a step body.');
  });

  test('Should read the fenced solution and its language', () {
    final result = parse(
      'Arrange the lines.\n\n'
      '## code\n\n'
      '```dart\n'
      'void main() {\n'
      "  print('hi');\n"
      '}\n'
      '```\n',
    );
    expect(result.language, 'dart');
    expect(result.code, "void main() {\n  print('hi');\n}");
    expect(result.content, 'Arrange the lines.');
  });

  test('Should keep the fence body verbatim, indentation included', () {
    final result = parse('## code\n\n```\n    deep\n  mid\ntop\n```\n');
    expect(result.code, '    deep\n  mid\ntop');
    expect(result.language, isNull);
  });

  test('Should throw when the section has no fence', () {
    expect(() => parse('## code\n\nnot fenced\n'), throwsA(isA<String>()));
  });

  test('Should throw when the fence is not closed', () {
    expect(() => parse('## code\n\n```dart\ncode\n'), throwsA(isA<String>()));
  });

  test('Should stop the section at the next header', () {
    final result = parse('## code\n\n```\nx\n```\n\n## notes\n\nkeep me\n');
    expect(result.code, 'x');
    expect(result.content, '## notes\n\nkeep me');
  });
}
