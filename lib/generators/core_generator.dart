import 'package:packed/templates/core_template.dart';
import 'package:packed/utils/architecture.dart';
import 'package:packed/utils/project.dart';

/// Packages the generated tests import.
const testDependencies = ['bloc_test', 'mocktail'];

const _networkInfoPath = 'lib/core/network/network_info.dart';

/// Packages that generated code of [architecture] imports in [project].
List<String> codeDependencies(Project project, Architecture architecture) => [
  'flutter_bloc',
  'get_it',
  'equatable',
  if (architecture == Architecture.clean) 'dartz',
  if (project.file(_networkInfoPath).existsSync())
    'internet_connection_checker',
];

/// Writes the core files that every clean feature imports, if missing.
void generateFeatureCore(Project project) {
  project
    ..write('lib/core/error/failures.dart', CoreTemplate.failureTemplate())
    ..write('lib/core/usecases/usecase.dart', CoreTemplate.usecaseTemplate());
}

/// Writes the core layer of a clean project, keeping existing files.
void generateCleanCore(Project project) {
  generateFeatureCore(project);
  project.write(_networkInfoPath, CoreTemplate.networkInfoTemplate());
}

/// Prepares an existing project for features of [architecture].
Future<void> initializeProject(
  Project project,
  Architecture architecture,
) async {
  if (architecture == Architecture.clean) generateCleanCore(project);
  project
    ..write(
      'lib/injection_container.dart',
      CoreTemplate.injectionContainerTemplate(architecture),
    )
    ..saveArchitecture(architecture);
  await project.addDependencies(codeDependencies(project, architecture));
  project.logger.info(
    'Call "await di.init();" from lib/injection_container.dart in main() '
    'before runApp().',
  );
}
