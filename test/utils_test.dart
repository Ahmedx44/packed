import 'package:packed/utils/utils.dart';
import 'package:test/test.dart';

void main() {
  test('names agree between snake_case and PascalCase', () {
    for (final input in [
      'user_profile',
      'UserProfile',
      'userProfile',
      'user-profile',
      'user profile',
    ]) {
      expect(Utils.snake(input), 'user_profile');
      expect(Utils.pascal(input), 'UserProfile');
    }
  });

  test('isValidName rejects unusable names', () {
    expect(Utils.isValidName('my_app2'), isTrue);
    for (final name in ['', '2fa', 'My', 'a__b', '../x', 'class', 'a.b']) {
      expect(Utils.isValidName(name), isFalse, reason: name);
    }
  });

  group('addImport', () {
    test('goes after a multi-line import and ignores comments', () {
      const source =
          "import 'a.dart'\n    show A;\n\n// how to import things\nvoid x() {}\n";
      expect(
        Utils.addImport(source, "import 'b.dart';"),
        "import 'a.dart'\n    show A;\nimport 'b.dart';\n\n"
        '// how to import things\nvoid x() {}\n',
      );
    });

    test('separates relative imports from package imports', () {
      expect(
        Utils.addImport("import 'package:a/a.dart';\n", "import 'b.dart';"),
        "import 'package:a/a.dart';\n\nimport 'b.dart';\n",
      );
    });

    test('is idempotent', () {
      const source = "import 'a.dart';\n";
      expect(Utils.addImport(source, "import 'a.dart';"), source);
    });
  });

  test('insertAfterMarker inserts once, or returns null', () {
    const source = 'f() {\n  // here\n}\n';
    final edited = Utils.insertAfterMarker(source, '// here', '  x();');
    expect(edited, 'f() {\n  // here\n  x();\n}\n');
    expect(Utils.insertAfterMarker(edited!, '// here', '  x();'), edited);
    expect(Utils.insertAfterMarker(source, '// gone', '  x();'), isNull);
  });
}
