import 'package:pluto/extensions/string_extensions.dart';

/// Extracts a sorting solution: one nonempty item per `- ` line.
class ItemsParser {
  const ItemsParser();

  (String, List<String>) parse(String source) {
    final lines = source.splitByLines();
    final start = lines.indexWhere(RegExp(r'^##[ \t]+items[ \t]*$').hasMatch);
    if (start == -1) return (source, const []);
    var end = start + 1;
    while (end < lines.length &&
        !RegExp(r'^##(?:[ \t]|$)').hasMatch(lines[end])) {
      end++;
    }
    final items = <String>[];
    for (var i = start + 1; i < end; i++) {
      if (lines[i].trim().isEmpty) continue;
      final match = RegExp(r'^-[ \t]+(\S.*)$').firstMatch(lines[i]);
      if (match == null) {
        throw 'Line ${i + 1} in items section is not an item: `${lines[i]}`. '
            'Write one nonempty item per `- ` line.';
      }
      items.add(match.group(1)!.trim());
    }
    return (
      [...lines.take(start), ...lines.skip(end)].join('\n').trim(),
      items,
    );
  }
}
