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
import 'package:packed/templates/state_template.dart';
import 'package:packed/templates/usecase_template.dart';
import 'package:packed/templates/view_template.dart';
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
  bool tests = true,
  bool overwrite = false,
}) {
  final base = 'lib/features/$feature';
  final folder = isBloc ? 'bloc' : 'cubit';
  final presentation = '$base/presentation';

  final files = {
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
  for (final MapEntry(key: path, value: content) in files.entries) {
    project.write(path, content, overwrite: overwrite);
  }

  _registerInContainer(project, feature);
  _registerRoute(project, feature);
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

void _registerInContainer(Project project, String feature) {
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

void _registerRoute(Project project, String feature) {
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
      "import '../../features/$feature/presentation/pages/"
      "${feature}_page.dart';",
    );
  });
}
