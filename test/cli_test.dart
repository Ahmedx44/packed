import 'dart:io';

import 'package:mason_logger/mason_logger.dart';
import 'package:packed/packed.dart';
import 'package:packed/version.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  late Directory dir;
  late List<String> calls;
  late int processExitCode;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('packed_test');
    calls = [];
    processExitCode = 0;
  });
  tearDown(() => dir.deleteSync(recursive: true));

  File file(String path) => File(p.join(dir.path, path));
  String read(String path) => file(path).readAsStringSync();

  /// Records calls, and stands in for `flutter create`.
  Future<ProcessResult> fakeProcess(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    calls.add('$executable ${arguments.join(' ')}');
    if (arguments.first == 'create' && processExitCode == 0) {
      File(p.join(arguments.last, 'pubspec.yaml'))
        ..createSync(recursive: true)
        ..writeAsStringSync(
          'name: my_app\ndependencies:\n  flutter:\n    sdk: flutter\n\n'
          'flutter:\n  uses-material-design: true\n',
        );
    }
    return ProcessResult(0, processExitCode, '', 'boom');
  }

  Future<int> run(List<String> args) => PackedCli(
    logger: Logger(level: Level.quiet),
    processRunner: fakeProcess,
    workingDirectory: dir,
  ).run(args);

  void createProject() => file(
    'pubspec.yaml',
  ).writeAsStringSync('name: existing\ndependencies:\n  equatable: ^2.0.0\n');

  test('the version matches pubspec.yaml', () {
    final pubspec = loadYaml(File('pubspec.yaml').readAsStringSync()) as Map;
    expect(packageVersion, pubspec['version']);
  });

  test('exit codes', () async {
    expect(await run(['--version']), 0);
    expect(await run([]), 0);
    expect(await run(['nope']), ExitCode.usage.code);
    expect(await run(['generate', 'feature']), ExitCode.usage.code);
    expect(await run(['generate', 'feature', 'x']), ExitCode.software.code);
    expect(dir.listSync(), isEmpty);
  });

  group('create', () {
    test('writes the template with a registered home feature', () async {
      expect(
        await run(['create', 'my_app', '-a', 'clean', '--platforms', 'web']),
        0,
      );

      expect(calls.first, contains('--platforms=web'));
      expect(
        (loadYaml(read('my_app/pubspec.yaml')) as Map)['flutter'],
        containsPair('generate', true),
      );
      expect(
        read('my_app/lib/injection_container.dart'),
        contains('await initHomeFeature();'),
      );
      expect(
        read('my_app/lib/core/router/app_router.dart'),
        allOf(contains('path: HomePage.routePath'), contains('home_page.dart')),
      );
      expect(file('my_app/test/app/app_test.dart').existsSync(), isTrue);
    });

    test('rejects bad names and non-empty directories', () async {
      expect(await run(['create', 'My-App']), ExitCode.usage.code);
      file('my_app/keep.txt').createSync(recursive: true);
      expect(
        await run(['create', 'my_app', '-a', 'clean']),
        ExitCode.software.code,
      );
      expect(calls, isEmpty);
    });

    test('fails when flutter fails', () async {
      processExitCode = 1;
      expect(
        await run(['create', 'my_app', '-a', 'clean']),
        ExitCode.software.code,
      );
      expect(calls, hasLength(1));
    });
  });

  group('generate feature', () {
    setUp(createProject);

    test('initializes the project and adds only missing packages', () async {
      expect(
        await run([
          'generate',
          'feature',
          'user-profile',
          '-a',
          'clean',
          '-s',
          'bloc',
        ]),
        0,
      );

      expect(
        read('lib/injection_container.dart'),
        contains('await initUserProfileFeature();'),
      );
      expect(
        file(
          'lib/features/user_profile/presentation/bloc/user_profile_event.dart',
        ).existsSync(),
        isTrue,
      );
      final added = calls.where((call) => call.contains('pub add')).join('\n');
      expect(added, contains('internet_connection_checker'));
      expect(added, contains('dev:bloc_test'));
      expect(added, isNot(contains('equatable')));
    });

    test('keeps existing code unless forced', () async {
      const path = 'lib/features/cart/domain/entities/cart_entity.dart';
      await run(['g', 'feature', 'cart', '-a', 'clean', '-s', 'cubit']);
      file(path).writeAsStringSync('mine');

      expect(
        await run(['g', 'feature', 'cart', '-a', 'clean', '-s', 'cubit']),
        ExitCode.software.code,
      );
      expect(read(path), 'mine');

      expect(
        await run(['g', 'feature', 'cart', '-a', 'clean', '-s', 'cubit', '-f']),
        0,
      );
      expect(read(path), contains('class CartEntity'));
      expect(
        'initCartFeature'.allMatches(read('lib/injection_container.dart')),
        hasLength(1),
      );
    });

    test('--no-tests skips tests and their packages', () async {
      await run([
        'g',
        'feature',
        'cart',
        '-a',
        'clean',
        '-s',
        'cubit',
        '--no-tests',
      ]);
      expect(Directory(p.join(dir.path, 'test')).existsSync(), isFalse);
      expect(calls.join(), isNot(contains('mocktail')));
    });
  });

  test('init keeps files that already exist', () async {
    createProject();
    file('lib/core/error/failures.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('mine');
    expect(await run(['generate', 'init', '-a', 'clean']), 0);
    expect(read('lib/core/error/failures.dart'), 'mine');
  });

  test('generate usecase registers it in the feature', () async {
    createProject();
    expect(
      await run(['g', 'usecase', 'ClearCart', 'cart']),
      ExitCode.software.code,
    );
    await run(['g', 'feature', 'cart', '-a', 'clean', '-s', 'cubit']);
    expect(await run(['g', 'usecase', 'ClearCart', 'cart']), 0);
    expect(
      read('lib/features/cart/di/cart_di.dart'),
      allOf(
        contains("import '../domain/usecases/clear_cart_usecase.dart';"),
        contains('ClearCartUseCase(sl())'),
      ),
    );
  });

  group('simple architecture', () {
    const cart = 'lib/features/cart';
    const container = 'lib/injection_container.dart';

    test('create leaves out the clean layers and packages', () async {
      expect(await run(['create', 'my_app', '-a', 'simple']), 0);

      expect(read('my_app/packed.yaml'), contains('architecture: simple'));
      expect(
        file('my_app/lib/features/home/home_page.dart').existsSync(),
        isTrue,
      );
      for (final path in [
        'core/usecases',
        'core/error',
        'features/home/domain',
      ]) {
        expect(
          Directory(p.join(dir.path, 'my_app/lib', path)).existsSync(),
          isFalse,
          reason: path,
        );
      }
      final added = calls.join('\n');
      expect(added, isNot(contains('dartz')));
      expect(added, isNot(contains('internet_connection_checker')));
    });

    test('init is remembered by later features', () async {
      createProject();
      expect(await run(['g', 'init', '-a', 'simple']), 0);
      expect(await run(['g', 'feature', 'cart', '-s', 'cubit']), 0);

      expect(file('$cart/cart_page.dart').existsSync(), isTrue);
      expect(
        read(container),
        allOf(
          contains('CartRepository.new'),
          contains('CartCubit(repository: sl())'),
        ),
      );
    });

    test('a clean feature can be added to a simple project', () async {
      createProject();
      await run(['g', 'init', '-a', 'simple']);
      expect(
        await run(['g', 'feature', 'cart', '-a', 'clean', '-s', 'cubit']),
        0,
      );

      expect(file('lib/core/usecases/usecase.dart').existsSync(), isTrue);
      expect(calls.join('\n'), contains('dartz'));
      expect(read('packed.yaml'), contains('architecture: simple'));
    });

    test('projects without packed.yaml stay clean', () async {
      createProject();
      file(container)
        ..createSync(recursive: true)
        ..writeAsStringSync('Future<void> init() async {\n}\n');
      Directory(p.join(dir.path, 'lib/core')).createSync();

      expect(await run(['g', 'feature', 'cart', '-s', 'cubit']), 0);
      expect(Directory(p.join(dir.path, '$cart/domain')).existsSync(), isTrue);
    });

    test('--force keeps the architecture and edited registrations', () async {
      createProject();
      await run(['g', 'init', '-a', 'clean']);
      await run(['g', 'feature', 'cart', '-a', 'simple', '-s', 'cubit']);
      final edited = read(
        container,
      ).replaceFirst('CartRepository.new', '() => CartRepository(sl())');
      file(container).writeAsStringSync(edited);

      expect(await run(['g', 'feature', 'cart', '-s', 'cubit', '-f']), 0);
      expect(read(container), edited);
      expect(
        await run(['g', 'feature', 'cart', '-a', 'clean', '-s', 'cubit', '-f']),
        ExitCode.software.code,
      );
    });

    test('has no usecases', () async {
      createProject();
      await run(['g', 'feature', 'cart', '-a', 'simple', '-s', 'cubit']);
      expect(
        await run(['g', 'usecase', 'ClearCart', 'cart']),
        ExitCode.software.code,
      );
    });

    test('an invalid packed.yaml is reported', () async {
      createProject();
      file('packed.yaml').writeAsStringSync('architecture: hexagonal');
      expect(
        await run(['g', 'feature', 'cart', '-s', 'cubit']),
        ExitCode.software.code,
      );
    });
  });
}
