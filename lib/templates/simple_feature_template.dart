import 'package:packed/utils/utils.dart';

/// Templates for features of the simple architecture.
///
/// The state and event files are shared with the clean architecture.
class SimpleFeatureTemplate {
  /// Returns the model for feature [name].
  static String model(String name) {
    final pascal = Utils.pascal(name);

    return '''
import 'package:equatable/equatable.dart';

class ${pascal}Model extends Equatable {
  final String id;

  const ${pascal}Model({required this.id});

  factory ${pascal}Model.fromJson(Map<String, dynamic> json) {
    return ${pascal}Model(id: json['id'] as String);
  }

  Map<String, dynamic> toJson() {
    return {'id': id};
  }

  @override
  List<Object?> get props => [id];
}
''';
  }

  /// Returns the repository for feature [name].
  static String repository(String name) {
    final pascal = Utils.pascal(name);

    return '''
import '${name}_model.dart';

class ${pascal}Repository {
  Future<${pascal}Model> get$pascal() async {
    // TODO: Replace this sample with a real request.
    return const ${pascal}Model(id: '1');
  }
}
''';
  }

  /// Returns the Cubit for feature [name].
  static String cubit(String name) {
    final pascal = Utils.pascal(name);

    return '''
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/${name}_repository.dart';
import '${name}_state.dart';

class ${pascal}Cubit extends Cubit<${pascal}State> {
  final ${pascal}Repository repository;

  ${pascal}Cubit({required this.repository}) : super(const ${pascal}State());

  Future<void> load() async {
    emit(state.copyWith(status: ${pascal}Status.loading));
    try {
      final data = await repository.get$pascal();
      // The page may have been closed while loading.
      if (isClosed) return;
      emit(state.copyWith(status: ${pascal}Status.success, data: data));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(status: ${pascal}Status.failure, error: e.toString()));
    }
  }
}
''';
  }

  /// Returns the Bloc for feature [name].
  static String bloc(String name) {
    final pascal = Utils.pascal(name);

    return '''
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/${name}_repository.dart';
import '${name}_event.dart';
import '${name}_state.dart';

class ${pascal}Bloc extends Bloc<${pascal}Event, ${pascal}State> {
  final ${pascal}Repository repository;

  ${pascal}Bloc({required this.repository}) : super(const ${pascal}State()) {
    on<Get${pascal}Event>(_onGet${pascal}Event);
  }

  Future<void> _onGet${pascal}Event(
    Get${pascal}Event event,
    Emitter<${pascal}State> emit,
  ) async {
    emit(state.copyWith(status: ${pascal}Status.loading));
    try {
      final data = await repository.get$pascal();
      emit(state.copyWith(status: ${pascal}Status.success, data: data));
    } catch (e) {
      emit(state.copyWith(status: ${pascal}Status.failure, error: e.toString()));
    }
  }
}
''';
  }

  /// Returns the page for feature [name].
  static String page(
    String name, {
    required bool isBloc,
    required String materialImport,
  }) {
    final pascal = Utils.pascal(name);
    final type = isBloc ? 'Bloc' : 'Cubit';
    final folder = isBloc ? 'bloc' : 'cubit';
    final load = isBloc ? '..add(const Get${pascal}Event())' : '..load()';
    final eventImport = isBloc ? "import 'bloc/${name}_event.dart';\n" : '';

    return '''
import '$materialImport';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '$folder/${name}_$folder.dart';
${eventImport}import '$folder/${name}_state.dart';

class ${pascal}Page extends StatelessWidget {
  static const routePath = '/${name.replaceAll('_', '-')}';

  const ${pascal}Page({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GetIt.instance<$pascal$type>()$load,
      child: Scaffold(
        appBar: AppBar(title: const Text('$pascal')),
        body: BlocBuilder<$pascal$type, ${pascal}State>(
          builder: (context, state) {
            return Center(
              child: switch (state.status) {
                ${pascal}Status.initial ||
                ${pascal}Status.loading => const CircularProgressIndicator(),
                ${pascal}Status.success => const Text('$pascal View'),
                ${pascal}Status.failure => Text(
                  state.error ?? 'Something went wrong',
                ),
              },
            );
          },
        ),
      ),
    );
  }
}
''';
  }

  /// Returns the model test for feature [name] in [package].
  static String modelTest(String package, String name) {
    final pascal = Utils.pascal(name);

    return '''
import 'package:flutter_test/flutter_test.dart';
import 'package:$package/features/$name/data/${name}_model.dart';

void main() {
  test('survives a round trip through JSON', () {
    const model = ${pascal}Model(id: '1');

    expect(${pascal}Model.fromJson(model.toJson()), model);
  });
}
''';
  }

  /// Returns the Cubit or Bloc test for feature [name] in [package].
  static String stateTest(String package, String name, {required bool isBloc}) {
    final pascal = Utils.pascal(name);
    final import = 'package:$package/features/$name';
    final type = isBloc ? 'Bloc' : 'Cubit';
    final folder = isBloc ? 'bloc' : 'cubit';
    final act = isBloc
        ? '(bloc) => bloc.add(const Get${pascal}Event())'
        : '(cubit) => cubit.load()';
    final eventImport = isBloc
        ? "import '$import/bloc/${name}_event.dart';\n"
        : '';

    return '''
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '$import/$folder/${name}_$folder.dart';
${eventImport}import '$import/$folder/${name}_state.dart';
import '$import/data/${name}_model.dart';
import '$import/data/${name}_repository.dart';

class _MockRepository extends Mock implements ${pascal}Repository {}

void main() {
  const model = ${pascal}Model(id: '1');
  late ${pascal}Repository repository;

  setUp(() => repository = _MockRepository());

  $pascal$type build() => $pascal$type(repository: repository);

  blocTest<$pascal$type, ${pascal}State>(
    'emits loading then success',
    setUp: () =>
        when(repository.get$pascal).thenAnswer((_) async => model),
    build: build,
    act: $act,
    expect: () => const [
      ${pascal}State(status: ${pascal}Status.loading),
      ${pascal}State(status: ${pascal}Status.success, data: model),
    ],
  );

  blocTest<$pascal$type, ${pascal}State>(
    'emits loading then failure',
    setUp: () => when(repository.get$pascal).thenThrow(Exception('oops')),
    build: build,
    act: $act,
    expect: () => const [
      ${pascal}State(status: ${pascal}Status.loading),
      ${pascal}State(
        status: ${pascal}Status.failure,
        error: 'Exception: oops',
      ),
    ],
  );
}
''';
  }
}
