---
id:
type: code
---

A `code` step asks for a program. It is authored as sibling `.dart` files next
to this one, so each can be run and checked on its own:

- `step_04.dart` — the reference solution: runnable (`dart run step_04.dart`)
  and submittable to Stepik as-is.
- `step_04_starter.dart` — the template the student sees in the editor.
- `step_04_test.dart` — the cases. Run `dart run step_04_test.dart` to check the
  solution against them locally; pluto reads the same file on push to build the
  `samples` (shown examples) and `test_cases` (grading) Stepik needs.

Read two numbers and print their sum.
