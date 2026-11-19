---
id:
type: text
---

## Dart compilation output

The comment after `main()` hides the opening brace from the compiler. Expand
**Compilation result** below the code and look for the first reported error.

```dart compile
void main() // {
  print('Hello, World!');
}
```

Restore the opening brace to make the program compile.

```dart compile
void main() {
  print('Hello, World!');
}
```
