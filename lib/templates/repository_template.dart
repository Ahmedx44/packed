import 'package:packed/utils/utils.dart';

/// A template class for Repository files.
class RepositoryTemplate {
  /// Returns the template for the feature with the given [name].
  static String repositoryTemplate(String name) {
    final pascal = Utils.pascal(name);

    return '''
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/${name}_entity.dart';

abstract class ${pascal}Repository {
  Future<Either<Failure, ${pascal}Entity>> get$pascal();
}
''';
  }
}
