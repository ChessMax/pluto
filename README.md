<div align="center">

# 🪐 Pluto

**A static course generator for [Stepik](https://stepik.org).**

Author your course as plain Markdown files, keep it in Git, and push it to Stepik with a single command.

[![Dart](https://img.shields.io/badge/Dart-3.10+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Version](https://img.shields.io/badge/version-1.0.0-blue.svg)](CHANGELOG.md)

</div>

---

## ✨ What is Pluto?

Pluto treats an online course the way a static site generator treats a website. Instead of clicking through Stepik's web editor, you write your course as a **directory of Markdown files and other files**, version it with Git, and let Pluto **render** and **sync** it to Stepik through the official API.

```
Source files (md, dart, etc...)  →  Domain model  →  Render (Markdown → HTML)  →  Stepik API
                                  ↘  Diff against remote  ↗  →  Upload to Stepik
```

- 📝 **Author in Markdown** — front matter for metadata, fenced blocks for content.
- 🗂 **Structured on disk** — sections, units, lessons, and steps map to folders and files.
- 🔍 **Diff before you push** — see exactly what changed between your files and the live course.
- 🚀 **One-command sync** — create and update courses without leaving the terminal.

## 📦 Requirements

- [Dart SDK](https://dart.dev/get-dart) **3.10 or newer**
- A [Stepik](https://stepik.org) account with API credentials:
  - [Stepik Applications](https://stepik.org/oauth2/applications/) to obtain CLIENT_ID & STEPIK_CLIENT_SECRET key 

## 🚀 Getting started

```bash
git clone <this-repo> pluto && cd pluto
dart pub get

export STEPIK_CLIENT_ID=your_client_id
export STEPIK_CLIENT_SECRET=your_client_secret

dart run bin/pluto.dart --help
```

> 💡 Create API credentials at **stepik.org → Settings → OAuth apps**.

## 🛠 Usage

Pluto is organized as a set of subcommands. Most operate on a **course directory** (defaulting to the current directory).

| Command | Description |
| --- | --- |
| `init course <name>` | Scaffold a new course directory. |
| `add section` | Add a new section to an existing course. |
| `add unit` | Add a new unit (with an empty lesson) to a section. |
| `add step` / `add text` | Add a text step to a lesson; `--at` / `-a` sets the insertion position. |
| `add free-answer` | Add a free-answer (survey) step to a lesson. |
| `add single-choice` | Add a single-choice quiz step to a lesson. |
| `add sorting` | Add a sorting quiz step to a lesson. |
| `add multiple-choice` | Add a multiple-choice quiz step to a lesson. |
| `copy` | Copy a course from one directory to another. |
| `preview` | Serve the course locally and reload it as the source changes. |
| `status` | Show the diff between your local course and the remote one. |
| `push course <dir>` | Push (create/update) the course to Stepik. |
| `stepik list` | List your courses on Stepik. |

### Examples

```bash
# Scaffold a new course
dart run bin/pluto.dart init course my_course

# Add a section (options: -p path, -t title, -d description)
dart run bin/pluto.dart add section -p my_course -t "Getting Started"

# Add a unit (with an empty lesson) to section 1; defaults to the last section
dart run bin/pluto.dart add unit -p my_course -s 1 -t "Variables"

# Add a text step to section 1, unit 1; both default to the last one
dart run bin/pluto.dart add step -p my_course -s 1 -u 1 -t "Some step text"

# Insert a text step at position 2, shifting subsequent steps forward (1-based)
# Without --at, the step is appended to the lesson
dart run bin/pluto.dart add text -p my_course -s 1 -u 1 --at 2 -t "Inserted text"

# Add a free-answer (survey) step to section 1, unit 1
# (-p path, -s section, -u unit, -t question text)
dart run bin/pluto.dart add free-answer -p my_course -s 1 -u 1 -t "What did you learn?"

# Add a single-choice quiz step (scaffolds template answer options to edit)
dart run bin/pluto.dart add single-choice -p my_course -s 1 -u 1 -t "What is 2 + 2?"

# Add a multiple-choice quiz step; --is-always-correct accepts any answer
dart run bin/pluto.dart add multiple-choice -p my_course -s 1 -u 1 -t "Pick the primes" --is-always-correct

# Preview the course in a browser, live-reloading on edits
# (--port/-p sets the port, --no-open skips launching the browser)
dart run bin/pluto.dart preview my_course

# See what would change before pushing
dart run bin/pluto.dart status my_course

# Push the course to Stepik
dart run bin/pluto.dart push course my_course

# List your Stepik courses
dart run bin/pluto.dart stepik list
```

## 📂 Course layout

A course is a tree of files (md, dart, and other formats) under `source/`. Ordering comes from the zero-padded numeric suffix in each name:

```
my_course/
└── source/
    ├── course.md                      # course-level metadata & description
    ├── section_01/
    │   ├── section_01.md              # section metadata
    │   └── unit_01/
    │       ├── unit_01.md
    │       ├── lesson_01.md
    │       ├── step_01.md             # individual steps (text, quiz, …)
    │       └── step_02.md
    └── section_02/
        └── section_02.md
```

Each file uses **YAML front matter** for scalar fields and **fenced code blocks named after a field** for multi-line content. For example, in `course.md`:

````markdown
---
id: null
title: My Practical Course       # max 64 chars
title_en: My Practical Course
---

```summary
This is the *summary* of the course (100–512 characters).
```

```description
A longer description of what this course covers.
```
````

The block's language tag (` ```summary `, ` ```description `) is the field name. See [`my_second_course/`](my_second_course) for a complete worked example.

## 🧑‍💻 Development

```bash
dart test                          # run all tests
dart test test/lexer_test.dart     # run a single test file
dart analyze                       # static analysis (strict lints)
dart format .                      # format code
./build_runner.sh                  # regenerate *.g.dart (JSON serialization)
```

Run `./build_runner.sh` after editing any `@JsonSerializable` DTO in `lib/data/`.

### Project structure

| Path | Responsibility |
| --- | --- |
| `bin/pluto.dart` | CLI entry point (`CommandRunner`). |
| `lib/commands/` | Subcommand implementations. |
| `lib/domain/` | Pure model (`Course → Section → Unit → Lesson → StepSource`) and repositories. |
| `lib/data/` | JSON DTOs, Dio HTTP client, serialization. |
| `lib/stepik_api/` | Typed and raw wrappers over the Stepik REST API. |
| `lib/template/` | Custom templating engine used to scaffold course files. |
| `lib/md/` | Markdown parsing (front matter + fenced blocks). |
| `lib/preview/` | Local preview server with source watching. |
| `test/` | Unit tests for the lexer, parser, and template engine. |

## 📄 License

Released under the [MIT License](LICENSE).

## Mathematical formulas

Write inline LaTeX between dollar signs: `$a = b \cdot q + r$`.
For a display formula, use `$$x^2$$` or a multiline block:

```latex
$$
x = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}
$$
```

Pluto preserves TeX without Markdown or automatic text styling and emits
Stepik's native `<span class="math-tex">` markup, with `\(...\)` for inline
math and `\[...\]` for display math. Formulas inside code remain literal.
Use `\$` for a literal dollar sign in Markdown.

The local preview loads MathJax 4.0.0 from jsDelivr, so formula rendering
requires internet access. No MathJax scripts are uploaded to Stepik.
