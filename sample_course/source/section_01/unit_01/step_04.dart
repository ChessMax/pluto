// Reference solution: read two numbers, print their sum. Runnable on its own
// (`dart run step_04.dart`) and submittable to Stepik as-is.
import 'dart:io';

void main() {
  final parts = stdin.readLineSync()!.split(RegExp(r'\s+'));
  final a = int.parse(parts[0]);
  final b = int.parse(parts[1]);
  print(a + b);
}
