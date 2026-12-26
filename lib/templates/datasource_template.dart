import 'package:packed/utils/utils.dart';

/// A template class for Data Source files.
class DatasourceTemplate {
  /// Returns the template for a Remote Data Source class with the given [name].
  static String datasourceTemplate(String name) {
    final pascal = Utils.pascal(name);

    return '''
import '../models/${name}_model.dart';

abstract class ${pascal}RemoteDataSource {
  Future<${pascal}Model> get$pascal();
}

class ${pascal}RemoteDataSourceImpl implements ${pascal}RemoteDataSource {
  @override
  Future<${pascal}Model> get$pascal() async {
    // TODO: Replace this sample with a real request.
    return const ${pascal}Model(id: '1');
  }
}
''';
  }
}
