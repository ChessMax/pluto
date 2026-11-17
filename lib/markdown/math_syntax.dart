import 'dart:convert';

import 'package:markdown/markdown.dart';

/// Stepik's native TeX markup; content is literal, never parsed as Markdown.
Element mathElement(String tex, {required bool display, required bool encode}) {
  final escaped = encode
      ? const HtmlEscape(HtmlEscapeMode.element).convert(tex)
      : tex;
  final delimiters = display ? (r'\[', r'\]') : (r'\(', r'\)');
  return Element.text('span', '${delimiters.$1}$escaped${delimiters.$2}')
    ..attributes['class'] = 'math-tex';
}

class MathInlineSyntax extends InlineSyntax {
  MathInlineSyntax()
    : super(
        r'\$\$((?:\\[\s\S]|[^$])+?)\$\$|\$((?:\\[^\n]|[^$\n\\])+)\$',
        startCharacter: 0x24,
      );

  @override
  bool onMatch(InlineParser parser, Match match) {
    parser.addNode(
      mathElement(
        match[1] ?? match[2]!,
        display: match[1] != null,
        encode: parser.encodeHtml,
      ),
    );
    return true;
  }
}

/// A display formula fenced by dollar pairs, including blank lines in TeX.
class MathBlockSyntax extends BlockSyntax {
  const MathBlockSyntax();

  @override
  RegExp get pattern => RegExp(r'^ {0,3}\$\$\s*$');

  @override
  bool canParse(BlockParser parser) {
    if (!pattern.hasMatch(parser.current.content)) return false;
    for (var i = 1; parser.peek(i) != null; i++) {
      if (pattern.hasMatch(parser.peek(i)!.content)) return true;
    }
    return false;
  }

  @override
  Node parse(BlockParser parser) {
    parser.advance();
    final lines = <String>[];
    while (!parser.isDone && !pattern.hasMatch(parser.current.content)) {
      lines.add(parser.current.content);
      parser.advance();
    }
    parser.advance();
    return Element('p', [
      mathElement(
        lines.join('\n'),
        display: true,
        encode: parser.document.encodeHtml,
      ),
    ]);
  }
}
