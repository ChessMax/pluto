import 'package:html2md/html2md.dart' as html2md;

/// Converts a Stepik step's HTML body back into Markdown.
///
/// Stepik stores every step body as HTML (`block.text`), rendered from the
/// author's Markdown on push. Export goes the other way, so this is the inverse
/// of `RenderRepository`. The style options pin the output to the same Markdown
/// dialect the source tree uses — `#` headings and ```` ``` ````-fenced code —
/// rather than html2md's setext/indented defaults.
const _styleOptions = <String, String>{
  'headingStyle': 'atx',
  'codeBlockStyle': 'fenced',
  'bulletListMarker': '-',
  'emDelimiter': '*',
};

String htmlToMarkdown(String html) {
  if (html.trim().isEmpty) return '';
  return html2md.convert(html, styleOptions: _styleOptions).trim();
}
