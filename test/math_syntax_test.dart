import 'package:pluto/domain/validation_repository.dart';
import 'package:pluto/markdown/stepik_markdown_renderer.dart';
import 'package:pluto/preview/preview_page.dart';
import 'package:test/test.dart';

void main() {
  const renderer = StepikMarkdownRenderer();

  test('inline TeX survives Markdown and automatic styling', () {
    const tex = r'x_i * y_j = \frac{a}{b} + \sqrt{x}';
    final html = renderer.render('\$$tex\$');
    expect(html, '<p><span class="math-tex">\\($tex\\)</span></p>\n');
    expect(
      const ValidationRepository().validateHtml(html, location: 'test'),
      isEmpty,
    );
  });

  test('display TeX supports a single line and fenced multiline blocks', () {
    expect(
      renderer.render(r'$$x^2$$'),
      '<p><span class="math-tex">\\[x^2\\]</span></p>\n',
    );
    expect(
      renderer.render('\$\$\nx_i\n\ny_j\n\$\$'),
      '<p><span class="math-tex">\\[x_i\n\ny_j\\]</span></p>\n',
    );
  });

  test('TeX is escaped as HTML without losing mathematical characters', () {
    expect(renderer.render(r'$a < b & c$'), contains(r'\(a &lt; b &amp; c\)'));
  });

  test('code and escaped dollar signs do not become math', () {
    for (final source in [r'`$x$`', '```tex\n\$x\$\n```', r'\$x\$']) {
      expect(renderer.render(source), isNot(contains('math-tex')));
    }
  });

  test('unclosed formula remains text', () {
    expect(renderer.render(r'$x + y'), isNot(contains('math-tex')));
    expect(renderer.render('\$\$\nx'), isNot(contains('math-tex')));
  });

  test('validator only permits the specific math class on spans', () {
    expect(
      const ValidationRepository().validateHtml(
        '<span class="other">x</span>',
        location: 'test',
      ),
      isNotEmpty,
    );
  });

  test('preview loads MathJax', () {
    expect(
      const PreviewPage().emptyPage(),
      contains('mathjax@4.0.0/tex-chtml.js'),
    );
  });
}
