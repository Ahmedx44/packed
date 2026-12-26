import 'package:packed/utils/utils.dart';

/// A template class for Model files.
class ModelTemplate {
  /// Returns the template for a Model class with the given [name].
  static String modelTemplate(String name) {
    final pascal = Utils.pascal(name);

    return '''
import '../../domain/entities/${name}_entity.dart';

class ${pascal}Model extends ${pascal}Entity {
  const ${pascal}Model({required super.id});

  factory ${pascal}Model.fromJson(Map<String, dynamic> json) {
    return ${pascal}Model(id: json['id'] as String);
  }

  Map<String, dynamic> toJson() {
    return {'id': id};
  }
}
''';
  }
}
