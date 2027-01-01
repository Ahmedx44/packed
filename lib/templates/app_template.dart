import 'package:packed/utils/architecture.dart';

/// Templates for the app shell written by `packed create`.
class AppTemplate {
  /// Returns every app-level file for package [name], keyed by path.
  static Map<String, String> files(
    String name, {
    required String materialImport,
    required Architecture architecture,
  }) {
    final isClean = architecture == Architecture.clean;
    final title = name
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
    return {
      'lib/main.dart': _main,
      for (final environment in ['development', 'staging', 'production'])
        'lib/main_$environment.dart': _environmentMain(environment),
      'lib/bootstrap.dart': _bootstrap,
      'lib/injection_container.dart': _container(isClean: isClean),
      'lib/app/app.dart': _app(materialImport),
      'lib/core/config/app_config.dart': _config,
      'lib/core/network/dio_client.dart': _dioClient,
      'lib/core/router/app_router.dart': _router,
      'lib/core/theme/app_theme.dart': _theme(materialImport),
      'lib/l10n/l10n.dart': _l10n,
      'lib/l10n/arb/app_en.arb':
          '{\n'
          '  "@@locale": "en",\n'
          '  "appTitle": "$title",\n'
          '  "@appTitle": {"description": "The name of the app"}\n'
          '}\n',
      'l10n.yaml': _l10nConfig,
      'analysis_options.yaml': _analysisOptions,
      'test/app/app_test.dart': _appTest(name, isClean: isClean),
      '.github/workflows/ci.yaml': _ci,
      '.vscode/launch.json': _launch,
      'README.md': _readme(title, isClean: isClean),
    };
  }

  static const _main = '''
import 'package:flutter/foundation.dart';

import 'bootstrap.dart';
import 'core/config/app_config.dart';

/// Used by a plain `flutter run` or `flutter build`.
Future<void> main() =>
    bootstrap(kReleaseMode ? AppConfig.production : AppConfig.development);
''';

  static String _environmentMain(String environment) =>
      '''
import 'bootstrap.dart';
import 'core/config/app_config.dart';

Future<void> main() => bootstrap(AppConfig.$environment);
''';

  static const _bootstrap = r'''
import 'dart:developer';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'injection_container.dart' as di;

class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    log('${bloc.runtimeType}', error: error, stackTrace: stackTrace);
    super.onError(bloc, error, stackTrace);
  }
}

Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = const AppBlocObserver();
  await di.init(config);
  runApp(const App());
}
''';

  static String _container({required bool isClean}) =>
      '''
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
${isClean ? "import 'package:internet_connection_checker/internet_connection_checker.dart';\n" : ''}import 'core/config/app_config.dart';
import 'core/network/dio_client.dart';
${isClean ? "import 'core/network/network_info.dart';\n" : ''}import 'core/router/app_router.dart';

final sl = GetIt.instance;

Future<void> init(AppConfig config) async {
  //! Core
  sl.registerSingleton<AppConfig>(config);
${isClean ? '  sl.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl(sl()));\n' : ''}  sl.registerLazySingleton<GoRouter>(createRouter);

  //! External
  sl.registerLazySingleton<Dio>(() => createDio(sl()));
${isClean ? '  sl.registerLazySingleton(() => InternetConnectionChecker.instance);\n' : ''}
  // Features will be registered here
}
''';

  static String _app(String materialImport) =>
      '''
import '$materialImport';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../l10n/l10n.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: GetIt.instance<GoRouter>(),
    );
  }
}
''';

  static const _config = '''
enum Environment { development, staging, production }

/// Settings that differ between environments. Do not put secrets here: they
/// can be extracted from the app.
class AppConfig {
  final Environment environment;
  final String apiBaseUrl;

  const AppConfig({required this.environment, required this.apiBaseUrl});

  // TODO: Replace the example URLs with your own.
  static const development = AppConfig(
    environment: Environment.development,
    apiBaseUrl: 'https://dev.api.example.com',
  );

  static const staging = AppConfig(
    environment: Environment.staging,
    apiBaseUrl: 'https://staging.api.example.com',
  );

  static const production = AppConfig(
    environment: Environment.production,
    apiBaseUrl: 'https://api.example.com',
  );
}
''';

  static const _dioClient = '''
import 'package:dio/dio.dart';

import '../config/app_config.dart';

/// Creates the HTTP client shared by all remote data sources.
Dio createDio(AppConfig config) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  if (config.environment == Environment.development) {
    // Headers are left out because they often carry credentials.
    dio.interceptors.add(
      LogInterceptor(requestHeader: false, responseHeader: false),
    );
  }
  return dio;
}
''';

  static const _router = '''
import 'package:go_router/go_router.dart';

GoRouter createRouter() {
  return GoRouter(
    initialLocation: HomePage.routePath,
    routes: [
      // Routes will be registered here
    ],
  );
}
''';

  static String _theme(String materialImport) =>
      '''
import '$materialImport';

abstract final class AppTheme {
  static const _seed = Colors.indigo;

  static ThemeData get light =>
      ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: _seed));

  static ThemeData get dark => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    ),
  );
}
''';

  static const _l10n = '''
import 'package:flutter/widgets.dart';

import 'gen/app_localizations.dart';

export 'gen/app_localizations.dart';

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
''';

  static const _l10nConfig = '''
arb-dir: lib/l10n/arb
template-arb-file: app_en.arb
output-dir: lib/l10n/gen
output-localization-file: app_localizations.dart
nullable-getter: false
''';

  static const _analysisOptions = '''
include: package:flutter_lints/flutter.yaml

analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
  exclude:
    - lib/l10n/gen/**
''';

  static String _appTest(String name, {required bool isClean}) =>
      '''
import 'package:flutter_test/flutter_test.dart';
import 'package:$name/app/app.dart';
import 'package:$name/core/config/app_config.dart';
import 'package:$name/features/home/${isClean ? 'presentation/pages/' : ''}home_page.dart';
import 'package:$name/injection_container.dart' as di;

void main() {
  setUp(() => di.init(AppConfig.development));
  tearDown(di.sl.reset);

  testWidgets('starts on the home page', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Home View'), findsOneWidget);
  });
}
''';

  static const _ci = '''
name: CI

on:
  push:
    branches: [main]
  pull_request:

permissions:
  contents: read

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true
      - run: flutter pub get
      - run: dart format --output=none --set-exit-if-changed lib test
      - run: flutter analyze
      - run: flutter test
''';

  static const _launch = '''
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "Development",
      "request": "launch",
      "type": "dart",
      "program": "lib/main_development.dart"
    },
    {
      "name": "Staging",
      "request": "launch",
      "type": "dart",
      "program": "lib/main_staging.dart"
    },
    {
      "name": "Production",
      "request": "launch",
      "type": "dart",
      "program": "lib/main_production.dart"
    }
  ]
}
''';

  static const _cleanTree = '''
├── features/<feature>/
│   ├── data/                 # Data sources, models, repository implementations
│   ├── domain/               # Entities, repository contracts, usecases
│   ├── presentation/         # Cubits or blocs, pages, widgets
│   └── di/                   # Dependency registration
''';

  static const _simpleTree = '''
├── features/<feature>/
│   ├── data/                 # Model and repository
│   ├── cubit/ or bloc/       # State management
│   └── <feature>_page.dart   # UI
''';

  static const _cleanRule = '''
`presentation` and `data` depend on `domain`, never the other way around.
''';

  static const _simpleRule = '''
Pages talk to Cubits or Blocs, and those talk to repositories.
''';

  static String _readme(String title, {required bool isClean}) =>
      '''
# $title

A Flutter app created by [Packed CLI](https://pub.dev/packages/packed).

## Run

```bash
flutter run                                  # development
flutter run -t lib/main_staging.dart         # staging
flutter run -t lib/main_production.dart      # production
```

Without `-t`, release builds use production and all others use development.
Set the API URLs in `lib/core/config/app_config.dart`.

The environments share one application id. To install them side by side, add
native Android flavors and iOS schemes.

## Structure

```text
lib/
├── app/                      # The root widget
├── core/                     # Config, network, router, theme
${isClean ? _cleanTree : _simpleTree}├── l10n/                     # Translations
├── bootstrap.dart            # Startup shared by all environments
└── injection_container.dart  # Dependency container
```

${isClean ? _cleanRule : _simpleRule}
## Add code

```bash
packed generate feature profile
${isClean ? 'packed generate usecase update_profile profile\n' : ''}```

New features use the architecture in `packed.yaml`. Pass `--architecture clean`
or `--architecture simple` to choose another one for a single feature.

## Translate

Add strings to `lib/l10n/arb/app_en.arb`, run `flutter gen-l10n`, and read them
with `context.l10n`.

## Test

```bash
flutter test
```
''';
}
