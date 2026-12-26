import 'package:packed/utils/utils.dart';

/// Templates for the unit tests of a feature.
class FeatureTestTemplate {
  /// Returns the repository test for feature [name] in [package].
  static String repositoryTest(String package, String name) {
    final pascal = Utils.pascal(name);
    final import = 'package:$package/features/$name';

    return '''
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '$import/data/datasources/${name}_remote_datasource.dart';
import '$import/data/models/${name}_model.dart';
import '$import/data/repositories/${name}_repository_impl.dart';

class _MockRemoteDataSource extends Mock implements ${pascal}RemoteDataSource {}

void main() {
  late ${pascal}RemoteDataSource remoteDataSource;
  late ${pascal}RepositoryImpl repository;

  setUp(() {
    remoteDataSource = _MockRemoteDataSource();
    repository = ${pascal}RepositoryImpl(remoteDataSource: remoteDataSource);
  });

  test('returns the data from the remote data source', () async {
    const model = ${pascal}Model(id: '1');
    when(remoteDataSource.get$pascal).thenAnswer((_) async => model);

    final result = await repository.get$pascal();

    expect(result.getOrElse(() => throw StateError('left')), model);
  });

  test('returns a failure when the remote data source throws', () async {
    when(remoteDataSource.get$pascal).thenThrow(Exception('oops'));

    final result = await repository.get$pascal();

    expect(result.isLeft(), isTrue);
  });
}
''';
  }

  /// Returns the usecase test for feature [name] in [package].
  static String usecaseTest(String package, String name) {
    final pascal = Utils.pascal(name);
    final import = 'package:$package/features/$name';

    return '''
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:$package/core/usecases/usecase.dart';
import '$import/domain/entities/${name}_entity.dart';
import '$import/domain/repositories/${name}_repository.dart';
import '$import/domain/usecases/get_${name}_usecase.dart';

class _MockRepository extends Mock implements ${pascal}Repository {}

void main() {
  test('gets the entity from the repository', () async {
    const entity = ${pascal}Entity(id: '1');
    final repository = _MockRepository();
    when(repository.get$pascal).thenAnswer((_) async => const Right(entity));

    final result = await Get${pascal}UseCase(repository)(NoParams());

    expect(result.getOrElse(() => throw StateError('left')), entity);
    verify(repository.get$pascal).called(1);
  });
}
''';
  }

  /// Returns the cubit or bloc test for feature [name] in [package].
  static String stateTest(String package, String name, {required bool isBloc}) {
    final pascal = Utils.pascal(name);
    final import = 'package:$package/features/$name';
    final type = isBloc ? 'Bloc' : 'Cubit';
    final folder = isBloc ? 'bloc' : 'cubit';
    final act = isBloc
        ? '(bloc) => bloc.add(const Get${pascal}Event())'
        : '(cubit) => cubit.load()';
    final eventImport = isBloc
        ? "import '$import/presentation/bloc/${name}_event.dart';\n"
        : '';

    return '''
import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:$package/core/error/failures.dart';
import 'package:$package/core/usecases/usecase.dart';
import '$import/domain/entities/${name}_entity.dart';
import '$import/domain/usecases/get_${name}_usecase.dart';
import '$import/presentation/$folder/${name}_$folder.dart';
${eventImport}import '$import/presentation/$folder/${name}_state.dart';

class _MockUseCase extends Mock implements Get${pascal}UseCase {}

void main() {
  const entity = ${pascal}Entity(id: '1');
  late Get${pascal}UseCase useCase;

  setUpAll(() => registerFallbackValue(NoParams()));
  setUp(() => useCase = _MockUseCase());

  $pascal$type build() => $pascal$type(get${pascal}UseCase: useCase);

  blocTest<$pascal$type, ${pascal}State>(
    'emits loading then success',
    setUp: () => when(
      () => useCase(any()),
    ).thenAnswer((_) async => const Right(entity)),
    build: build,
    act: $act,
    expect: () => const [
      ${pascal}State(status: ${pascal}Status.loading),
      ${pascal}State(status: ${pascal}Status.success, data: entity),
    ],
  );

  blocTest<$pascal$type, ${pascal}State>(
    'emits loading then failure',
    setUp: () => when(
      () => useCase(any()),
    ).thenAnswer((_) async => const Left(ServerFailure('oops'))),
    build: build,
    act: $act,
    expect: () => const [
      ${pascal}State(status: ${pascal}Status.loading),
      ${pascal}State(status: ${pascal}Status.failure, error: 'oops'),
    ],
  );
}
''';
  }
}
