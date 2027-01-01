import 'package:packed/templates/bloc_template.dart';
import 'package:packed/templates/cubit_template.dart';
import 'package:packed/templates/datasource_template.dart';
import 'package:packed/templates/di_template.dart';
import 'package:packed/templates/entity_template.dart';
import 'package:packed/templates/event_template.dart';
import 'package:packed/templates/feature_test_template.dart';
import 'package:packed/templates/model_template.dart';
import 'package:packed/templates/page_template.dart';
import 'package:packed/templates/repository_impl_template.dart';
import 'package:packed/templates/repository_template.dart';
import 'package:packed/templates/simple_feature_template.dart';
import 'package:packed/templates/state_template.dart';
import 'package:packed/templates/usecase_template.dart';
import 'package:packed/templates/view_template.dart';
import 'package:packed/utils/architecture.dart';
import 'package:packed/utils/project.dart';
import 'package:packed/utils/utils.dart';

/// Marks where features are initialized in the DI container.
const featuresMarker = '// Features will be registered here';

/// Marks where routes are added in the app router.
const routesMarker = '// Routes will be registered here';

const _routerPath = 'lib/core/router/app_router.dart';
const _containerPath = 'lib/injection_container.dart';

/// Writes the snake_case [feature] and registers it in the DI container and,
/// when the project has one, the app router.
void generateFeature(
  Project project,
  String feature, {
  required bool isBloc,
  required Architecture architecture,
  bool tests = true,
  bool overwrite = false,
}) {
  final isClean = architecture == Architecture.clean;
  final files = isClean
      ? _cleanFiles(project, feature, isBloc: isBloc, tests: tests)
      : _simpleFiles(project, feature, isBloc: isBloc, tests: tests);
  for (final MapEntry(key: path, value: content) in files.entries) {
    project.write(path, content, overwrite: overwrite);
  }

  if (isClean) {
    _registerCleanFeature(project, feature);
  } else {
    _registerSimpleFeature(project, feature, isBloc: isBloc);
  }
  _registerRoute(
    project,
    feature,
    isClean
        ? 'presentation/pages/${feature}_page.dart'
        : '${feature}_page.dart',
  );
}

/// The architecture of the existing [feature], or null when there is none.
Architecture? existingArchitecture(Project project, String feature) {
  final base = 'lib/features/$feature';
  if (project.hasDirectory('$base/domain')) return Architecture.clean;
  if (project.file('$base/data/${feature}_repository.dart').existsSync()) {
    return Architecture.simple;
  }
  return null;
}

Map<String, String> _cleanFiles(
  Project project,
  String feature, {
  required bool isBloc,
  required bool tests,
}) {
  final base = 'lib/features/$feature';
  final folder = isBloc ? 'bloc' : 'cubit';
  final presentation = '$base/presentation';

  return {
    '$base/di/${feature}_di.dart': DiTemplate.diTemplate(
      feature,
      isBloc: isBloc,
    ),
    if (isBloc) ...{
      '$presentation/bloc/${feature}_bloc.dart': BlocTemplate.blocTemplate(
        feature,
      ),
      '$presentation/bloc/${feature}_event.dart': EventTemplate.eventTemplate(
        feature,
      ),
    } else
      '$presentation/cubit/${feature}_cubit.dart': CubitTemplate.cubitTemplate(
        feature,
      ),
    '$presentation/$folder/${feature}_state.dart': StateTemplate.stateTemplate(
      feature,
    ),
    '$presentation/pages/${feature}_page.dart': PageTemplate.pageTemplate(
      feature,
      isBloc: isBloc,
      materialImport: project.materialImport,
    ),
    '$presentation/pages/${feature}_view.dart': ViewTemplate.viewTemplate(
      feature,
      isBloc: isBloc,
      materialImport: project.materialImport,
    ),
    '$base/domain/entities/${feature}_entity.dart':
        EntityTemplate.entityTemplate(feature),
    '$base/domain/repositories/${feature}_repository.dart':
        RepositoryTemplate.repositoryTemplate(feature),
    '$base/domain/usecases/get_${feature}_usecase.dart':
        UsecaseTemplate.usecaseTemplate('get_$feature', feature),
    '$base/data/datasources/${feature}_remote_datasource.dart':
        DatasourceTemplate.datasourceTemplate(feature),
    '$base/data/models/${feature}_model.dart': ModelTemplate.modelTemplate(
      feature,
    ),
    '$base/data/repositories/${feature}_repository_impl.dart':
        RepositoryImplTemplate.repositoryImplTemplate(feature),
    if (tests) ..._testFiles(project.packageName, feature, folder, isBloc),
  };
}

Map<String, String> _simpleFiles(
  Project project,
  String feature, {
  required bool isBloc,
  required bool tests,
}) {
  final base = 'lib/features/$feature';
  final testBase = 'test/features/$feature';
  final folder = isBloc ? 'bloc' : 'cubit';
  final package = project.packageName;
  return {
    '$base/data/${feature}_model.dart': SimpleFeatureTemplate.model(feature),
    '$base/data/${feature}_repository.dart': SimpleFeatureTemplate.repository(
      feature,
    ),
    if (isBloc) ...{
      '$base/bloc/${feature}_bloc.dart': SimpleFeatureTemplate.bloc(feature),
      '$base/bloc/${feature}_event.dart': EventTemplate.eventTemplate(feature),
    } else
      '$base/cubit/${feature}_cubit.dart': SimpleFeatureTemplate.cubit(feature),
    '$base/$folder/${feature}_state.dart': StateTemplate.stateTemplate(
      feature,
      isSimple: true,
    ),
    '$base/${feature}_page.dart': SimpleFeatureTemplate.page(
      feature,
      isBloc: isBloc,
      materialImport: project.materialImport,
    ),
    if (tests) ...{
      '$testBase/data/${feature}_model_test.dart':
          SimpleFeatureTemplate.modelTest(package, feature),
      '$testBase/$folder/${feature}_${folder}_test.dart':
          SimpleFeatureTemplate.stateTest(package, feature, isBloc: isBloc),
    },
  };
}

Map<String, String> _testFiles(
  String package,
  String feature,
  String folder,
  bool isBloc,
) {
  final base = 'test/features/$feature';
  return {
    '$base/data/repositories/${feature}_repository_impl_test.dart':
        FeatureTestTemplate.repositoryTest(package, feature),
    '$base/domain/usecases/get_${feature}_usecase_test.dart':
        FeatureTestTemplate.usecaseTest(package, feature),
    '$base/presentation/$folder/${feature}_${folder}_test.dart':
        FeatureTestTemplate.stateTest(package, feature, isBloc: isBloc),
  };
}

void _registerCleanFeature(Project project, String feature) {
  project.edit(_containerPath, (source) {
    final edited = Utils.addImport(
      source,
      "import 'features/$feature/di/${feature}_di.dart';",
    );
    final call = '  await init${Utils.pascal(feature)}Feature();';
    return Utils.insertAfterMarker(edited, featuresMarker, call) ??
        Utils.insertBeforeLastBrace(edited, call);
  });
}

void _registerSimpleFeature(
  Project project,
  String feature, {
  required bool isBloc,
}) {
  final pascal = Utils.pascal(feature);
  final folder = isBloc ? 'bloc' : 'cubit';
  final stateClass = '$pascal${isBloc ? 'Bloc' : 'Cubit'}';
  final repository = '${pascal}Repository';
  final registrations = {
    repository: (
      'data/${feature}_repository.dart',
      '  sl.registerLazySingleton($repository.new);',
    ),
    stateClass: (
      '$folder/${feature}_$folder.dart',
      '  sl.registerFactory(() => $stateClass(repository: sl()));',
    ),
  };
  project.edit(_containerPath, (source) {
    var edited = source;
    for (final MapEntry(key: type, value: (path, line))
        in registrations.entries) {
      // Registering a type twice crashes at startup, so leave any existing
      // registration alone, even if it was edited.
      if (RegExp('\\b$type\\b').hasMatch(edited)) continue;
      edited = Utils.addImport(edited, "import 'features/$feature/$path';");
      edited =
          Utils.insertAfterMarker(edited, featuresMarker, line) ??
          Utils.insertBeforeLastBrace(edited, line);
    }
    return edited;
  });
}

void _registerRoute(Project project, String feature, String pagePath) {
  if (!project.file(_routerPath).existsSync()) return;
  final page = '${Utils.pascal(feature)}Page';
  project.edit(_routerPath, (source) {
    final edited = Utils.insertAfterMarker(source, routesMarker, '''
      GoRoute(
        path: $page.routePath,
        builder: (context, state) => const $page(),
      ),''');
    if (edited == null) {
      project.logger.warn(
        '"$routesMarker" not found in $_routerPath. '
        'Add a route for $page yourself.',
      );
      return source;
    }
    return Utils.addImport(
      edited,
      "import '../../features/$feature/$pagePath';",
    );
  });
}
