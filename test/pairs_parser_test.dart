import 'package:pluto/md/pairs_parser.dart';
import 'package:test/test.dart';

void main() {
  MdPairs parse(String source) => const PairsParser().parse(source);

  test('Should report no section when there is none', () {
    final result = parse('Just a step body.');
    expect(result.pairs, isNull);
    expect(result.content, 'Just a step body.');
  });

  test('Should distinguish an empty section from a missing one', () {
    final result = parse('Body.\n\n## pairs\n');
    expect(result.pairs, isEmpty);
  });

  test('Should split each item on the first ` = `', () {
    final result = parse('## pairs\n\n- Dog = Woof\n- Cat = Meow\n');
    expect(result.pairs?.map((p) => p.first), ['Dog', 'Cat']);
    expect(result.pairs?.map((p) => p.second), ['Woof', 'Meow']);
  });

  test('Should read an empty second as a blank position', () {
    final result = parse('## pairs\n\n- Dog = Woof\n- Fish =\n');
    expect(result.pairs?[1].first, 'Fish');
    expect(result.pairs?[1].second, '');
  });

  test('Should keep an escaped equals in the text', () {
    final result = parse(
      r'## pairs'
      '\n\n- 2 + 2 \\= = four\n',
    );
    expect(result.pairs?.first.first, '2 + 2 =');
    expect(result.pairs?.first.second, 'four');
  });

  test('Should keep markdown in pair text', () {
    final result = parse('## pairs\n\n- The **dog** = says *woof*\n');
    expect(result.pairs?.first.first, 'The **dog**');
    expect(result.pairs?.first.second, 'says *woof*');
  });

  test('Should lift the section out of the body', () {
    final result = parse('Question?\n\n## pairs\n\n- Dog = Woof\n');
    expect(result.content, 'Question?');
  });

  test('Should reject a pair with no separator', () {
    expect(() => parse('## pairs\n\n- Dog Woof\n'), throwsA(isA<String>()));
  });

  test('Should read an empty first as a blank position', () {
    final result = parse('## pairs\n\n- = Woof\n- Cat = Meow\n');
    expect(result.pairs?[0].first, '');
    expect(result.pairs?[0].second, 'Woof');
  });

  test('Should reject a pair empty on both sides', () {
    expect(() => parse('## pairs\n\n- =\n'), throwsA(isA<String>()));
  });
}
