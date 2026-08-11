import 'package:pluto/markdown/html_to_markdown.dart';
import 'package:test/test.dart';

void main() {
  group('htmlToMarkdown', () {
    test('empty input yields empty output', () {
      expect(htmlToMarkdown(''), '');
      expect(htmlToMarkdown('   \n  '), '');
    });

    test('headings use atx style', () {
      expect(htmlToMarkdown('<h1>Title</h1>'), '# Title');
      expect(htmlToMarkdown('<h2>Sub</h2>'), '## Sub');
    });

    test('inline emphasis, strong and code', () {
      expect(
        htmlToMarkdown('<p>A <strong>bold</strong> and <code>code</code>.</p>'),
        'A **bold** and `code`.',
      );
      expect(htmlToMarkdown('<p><em>italic</em></p>'), '*italic*');
    });

    test('unordered list uses dash marker', () {
      expect(
        htmlToMarkdown('<ul><li>one</li><li>two</li></ul>'),
        '-   one\n-   two',
      );
    });

    test('links are inlined', () {
      expect(
        htmlToMarkdown('<p><a href="https://stepik.org">Stepik</a></p>'),
        '[Stepik](https://stepik.org)',
      );
    });

    test('code block is fenced', () {
      final md = htmlToMarkdown('<pre><code>void main() {}</code></pre>');
      expect(md, contains('```'));
      expect(md, contains('void main() {}'));
    });
  });
}
