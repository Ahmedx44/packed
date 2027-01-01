/// Helpers for naming and for editing Dart source.
class Utils {
  /// Converts a string to PascalCase.
  ///
  /// Always derived from [snake], so class names and file names agree.
  static String pascal(String text) => snake(text)
      .split('_')
      .where((word) => word.isNotEmpty)
      .map((word) => word[0].toUpperCase() + word.substring(1))
      .join();

  /// Converts a string to snake_case.
  static String snake(String text) => text
      .trim()
      .replaceAllMapped(RegExp('([a-z0-9])([A-Z])'), (m) => '${m[1]}_${m[2]}')
      .toLowerCase()
      .replaceAll(RegExp(r'[-\s]+'), '_');

  /// Whether [name] is a snake_case name usable for packages and features.
  static bool isValidName(String name) =>
      RegExp(r'^[a-z][a-z0-9]*(_[a-z0-9]+)*$').hasMatch(name) &&
      !_reservedWords.contains(name);

  /// Adds [importLine] after the last import of [source], unless present.
  static String addImport(String source, String importLine) {
    if (source.contains(importLine)) return source;
    final imports = RegExp(
      r'^import\s[^;]*;[^\n]*\n?',
      multiLine: true,
    ).allMatches(source);
    if (imports.isEmpty) return '$importLine\n\n$source';
    final end = imports.last.end;
    final before = source.substring(0, end);
    final startsRelativeGroup =
        imports.last[0]!.contains("'package:") &&
        !importLine.contains("'package:");
    final separator =
        (before.endsWith('\n') ? '' : '\n') +
        // The formatter separates package imports from relative ones.
        (startsRelativeGroup ? '\n' : '');
    return '$before$separator$importLine\n${source.substring(end)}';
  }

  /// Inserts [line] below the first line containing [marker].
  ///
  /// Returns null when [marker] is missing, and [source] unchanged when [line]
  /// is already there.
  static String? insertAfterMarker(String source, String marker, String line) {
    if (source.contains(line.trim())) return source;
    final markerIndex = source.indexOf(marker);
    if (markerIndex == -1) return null;
    final lineEnd = source.indexOf('\n', markerIndex);
    if (lineEnd == -1) return '$source\n$line\n';
    return '${source.substring(0, lineEnd + 1)}$line\n'
        '${source.substring(lineEnd + 1)}';
  }

  /// Inserts [line] before the last closing brace of [source].
  static String insertBeforeLastBrace(String source, String line) {
    if (source.contains(line.trim())) return source;
    final brace = source.lastIndexOf('}');
    if (brace == -1) return '$source\n$line\n';
    return '${source.substring(0, brace)}$line\n${source.substring(brace)}';
  }

  static const _reservedWords = {
    'assert', 'await', 'break', 'case', 'catch', 'class', 'const', //
    'continue', 'default', 'do', 'else', 'enum', 'extends', 'false', 'final',
    'finally', 'for', 'if', 'in', 'is', 'new', 'null', 'rethrow', 'return',
    'super', 'switch', 'this', 'throw', 'true', 'try', 'var', 'void', 'while',
    'with', 'yield',
  };
}
