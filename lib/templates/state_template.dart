import 'package:packed/utils/utils.dart';

/// A template class for State files.
class StateTemplate {
  /// Returns the template for a State class with the given [name].
  static String stateTemplate(String name) {
    final pascal = Utils.pascal(name);

    return '''
import 'package:equatable/equatable.dart';
import '../../domain/entities/${name}_entity.dart';

enum ${pascal}Status { initial, loading, success, failure }

class ${pascal}State extends Equatable {
  final ${pascal}Status status;
  final ${pascal}Entity? data;
  final String? error;

  const ${pascal}State({
    this.status = ${pascal}Status.initial,
    this.data,
    this.error,
  });

  /// Copies the state. [error] is cleared unless it is passed again.
  ${pascal}State copyWith({
    ${pascal}Status? status,
    ${pascal}Entity? data,
    String? error,
  }) {
    return ${pascal}State(
      status: status ?? this.status,
      data: data ?? this.data,
      error: error,
    );
  }

  @override
  List<Object?> get props => [status, data, error];
}
''';
  }
}
