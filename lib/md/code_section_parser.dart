import 'package:pluto/extensions/string_extensions.dart';

/// A step's markdown body with its `## code` section lifted out.
class MdCode {
  /// [source] with the code section removed, so it renders as the step's text
  /// without the solution showing up in it.
  final String content;

  /// The fenced block's body, verbatim. Null when the source had no code
  /// section at all.
  final String? code;

  /// The fence's language (info string), e.g. `dart`; null when absent.
  final String? language;

  const MdCode({
    required this.content,
    required this.code,
    required this.language,
  });
}

/// Parses the `## code` section that carries a Parsons problem's solution:
///
/// ```md
/// ## code
///
/// ```dart
/// void main() {
///   print('Hello, World!');
/// }
/// ```
/// ```
///
/// The section holds exactly one fenced block. Its lines are the ordered
/// solution and their indentation is the answer; the mapper turns that into
/// Stepik's integer levels. The code is kept verbatim so the file round-trips.
class CodeSectionParser {
  static final _headerRegExp = RegExp(r'^##[ \t]+code[ \t]*$');
  static final _otherHeaderRegExp = RegExp(r'^##[^#]');
  static final _openFenceRegExp = RegExp(r'^```([A-Za-z0-9_+-]*)[ \t]*$');
  static final _closeFenceRegExp = RegExp(r'^```[ \t]*$');

  const CodeSectionParser();

  MdCode parse(String source) {
    final lines = source.splitByLines();

    final start = lines.indexWhere(_headerRegExp.hasMatch);
    if (start == -1) {
      return MdCode(content: source, code: null, language: null);
    }

    var end = lines.length;
    for (var i = start + 1; i < lines.length; i++) {
      if (_otherHeaderRegExp.hasMatch(lines[i])) {
        end = i;
        break;
      }
    }

    final (code, language) = _parseFence(lines, start + 1, end);

    final content = [
      ...lines.take(start),
      ...lines.skip(end),
    ].join('\n').trim();

    return MdCode(content: content, code: code, language: language);
  }

  (String, String?) _parseFence(List<String> lines, int start, int end) {
    int? open;
    String? language;
    for (var i = start; i < end; i++) {
      final match = _openFenceRegExp.firstMatch(lines[i]);
      if (match != null) {
        open = i;
        final lang = match.group(1);
        language = lang == null || lang.isEmpty ? null : lang;
        break;
      }
      // Line numbers are 1-based and absolute, so parse errors can be reported
      // as a `path:line` an IDE console will linkify.
      if (lines[i].trim().isNotEmpty) {
        throw 'Line ${i + 1} in code section is outside the fenced block: '
            '`${lines[i]}`. Put the solution in a single ``` fenced block.';
      }
    }

    if (open == null) {
      throw 'Code section has no ``` fenced block; '
          'put the Parsons solution in one fenced block.';
    }

    var close = -1;
    for (var i = open + 1; i < end; i++) {
      if (_closeFenceRegExp.hasMatch(lines[i])) {
        close = i;
        break;
      }
    }
    if (close == -1) {
      throw 'Code fence opened on line ${open + 1} is not closed.';
    }

    final code = lines.getRange(open + 1, close).join('\n');
    return (code, language);
  }
}
