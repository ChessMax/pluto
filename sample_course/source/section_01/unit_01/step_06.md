---
id:
type: matching
preserve_firsts_order: false
---

A `matching` step asks the student to pair each item on the left with its
match on the right. Stepik shuffles the right column, so the order you write
the pairs in *is* the correct answer.

The pairs live in a `## pairs` section, one `- first = second` per line, split
on the first ` = `. Leave the right side empty for a blank position, and set
`preserve_firsts_order: true` to keep the left column in the order below.

Match each course file to what it holds.

## pairs

- `course.md` = course front matter
- `section_01/section_01.md` = a section's title
- `unit_01/lesson_01.md` = a lesson's steps
- `abbreviations.md` = acronym definitions
