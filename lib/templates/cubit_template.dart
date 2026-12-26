import 'package:packed/utils/utils.dart';

/// A template class for Cubit files.
class CubitTemplate {
  /// Returns the template for a Cubit class with the given [name].
  static String cubitTemplate(String name) {
    final pascal = Utils.pascal(name);

    return '''
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecases/usecase.dart';
import '${name}_state.dart';
import '../../domain/usecases/get_${name}_usecase.dart';

class ${pascal}Cubit extends Cubit<${pascal}State> {
  final Get${pascal}UseCase get${pascal}UseCase;

  ${pascal}Cubit({required this.get${pascal}UseCase}) : super(const ${pascal}State());

  Future<void> load() async {
    emit(state.copyWith(status: ${pascal}Status.loading));
    final result = await get${pascal}UseCase(NoParams());
    // The page may have been closed while loading.
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: ${pascal}Status.failure,
          error: failure.message,
        ),
        (data) => state.copyWith(status: ${pascal}Status.success, data: data),
      ),
    );
  }
}
''';
  }
}
