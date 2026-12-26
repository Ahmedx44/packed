import 'package:packed/templates/core_template.dart';
import 'package:packed/utils/project.dart';

/// Packages the generated core and feature code imports.
const coreDependencies = [
  'flutter_bloc',
  'get_it',
  'equatable',
  'dartz',
  'internet_connection_checker',
];

/// Packages the generated tests import.
const testDependencies = ['bloc_test', 'mocktail'];

/// Writes the parts of the core layer that every project shares.
void generateCore(Project project) {
  project
    ..write('lib/core/error/failures.dart', CoreTemplate.failureTemplate())
    ..write('lib/core/usecases/usecase.dart', CoreTemplate.usecaseTemplate())
    ..write(
      'lib/core/network/network_info.dart',
      CoreTemplate.networkInfoTemplate(),
    );
}

/// Adds the core layer, DI container and dependencies to an existing project.
Future<void> initializeProject(Project project) async {
  generateCore(project);
  project.write(
    'lib/injection_container.dart',
    CoreTemplate.injectionContainerTemplate(),
  );
  await project.addDependencies(coreDependencies);
  project.logger.info(
    'Call "await di.init();" from lib/injection_container.dart in main() '
    'before runApp().',
  );
}
