import 'package:pluto/extensions/string_extensions.dart';

class MdPair {
  final String first;
  final String second;

  const MdPair({required this.first, required this.second});
}

class MdPairs {
  final String content;
  final List<MdPair>? pairs;

  const MdPairs({required this.content, required this.pairs});
}

class PairsParser {
  static final _headerRegExp = RegExp(r'^##[ \t]+pairs[ \t]*$');
  static final _otherHeaderRegExp = RegExp(r'^##[^#]');
  // Splits on the first ` = `, a leading `= ` (blank first), or a trailing ` =`
  // (blank second). The escape `\=` is not a separator; it is unescaped after.
  static final _separatorRegExp =
      RegExp(r'(?<!\\)(?:^|[ \t]+)=([ \t]+|[ \t]*$)');
  static final _itemRegExp = RegExp(r'^-[ \t]+(.*)$');

  const PairsParser();

  MdPairs parse(String source) {
    final lines = source.splitByLines();

    final start = lines.indexWhere(_headerRegExp.hasMatch);
    if (start == -1) {
      return MdPairs(content: source, pairs: null);
    }

    var end = lines.length;
    for (var i = start + 1; i < lines.length; i++) {
      if (_otherHeaderRegExp.hasMatch(lines[i])) {
        end = i;
        break;
      }
    }

    final pairs = _parsePairs(lines, start + 1, end);

    final content = [
      ...lines.take(start),
      ...lines.skip(end),
    ].join('\n').trim();

    return MdPairs(content: content, pairs: pairs);
  }

  List<MdPair> _parsePairs(List<String> lines, int start, int end) {
    final pairs = <MdPair>[];

    for (var i = start; i < end; i++) {
      final line = lines[i];
      // Line numbers are 1-based and absolute, so parse errors can be reported
      // as a `path:line` an IDE console will linkify.
      final number = i + 1;

      if (line.trim().isEmpty) continue;

      final item = _itemRegExp.firstMatch(line);
      if (item == null) {
        throw 'Line $number in pairs section is not a pair: `$line`. '
            'Pairs start with `- ` and split on ` = `.';
      }

      final rest = item.group(1) ?? '';
      final separator = _separatorRegExp.firstMatch(rest);
      if (separator == null) {
        throw 'Pair on line $number has no ` = ` separator: `$line`. '
            'Write `- first = second`; leave the right side empty for a blank.';
      }

      final first = _unescape(rest.substring(0, separator.start).trim());
      final second = _unescape(rest.substring(separator.end).trim());

      if (first.isEmpty && second.isEmpty) {
        throw 'Pair on line $number is empty on both sides: `$line`. '
            'At least one side must have text.';
      }

      pairs.add(MdPair(first: first, second: second));
    }

    return pairs;
  }

  static String _unescape(String value) => value.replaceAll(r'\=', '=');
}
