import 'package:packed/utils/utils.dart';

/// A template class for Entity files.
class EntityTemplate {
  /// Returns the template for an Entity class with the given [name].
  static String entityTemplate(String name) {
    final pascal = Utils.pascal(name);

    return '''
import 'package:equatable/equatable.dart';

class ${pascal}Entity extends Equatable {
  final String id;

  const ${pascal}Entity({required this.id});

  @override
  List<Object?> get props => [id];
}
''';
  }
}
