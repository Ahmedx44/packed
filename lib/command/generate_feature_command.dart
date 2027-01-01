import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:packed/generators/core_generator.dart';
import 'package:packed/generators/feature_generator.dart';
import 'package:packed/utils/architecture.dart';
import 'package:packed/utils/project.dart';
import 'package:packed/utils/utils.dart';

/// A command to generate a new feature with Clean Architecture layers.
class GenerateFeatureCommand extends Command<int> {
  /// Creates the command.
  GenerateFeatureCommand(this._project) {
    addArchitectureOption(
      argParser,
      help:
          'The architecture of this feature. Defaults to that of the project.',
    );
    argParser
      ..addOption(
        'state',
        abbr: 's',
        allowed: ['cubit', 'bloc'],
        help: 'State management to use. Asks when omitted.',
      )
      ..addFlag('tests', defaultsTo: true, help: 'Generate unit tests.')
      ..addFlag(
        'force',
        abbr: 'f',
        negatable: false,
        help: 'Overwrite the feature if it already exists.',
      );
  }

  final Project Function() _project;

  @override
  String get name => 'feature';

  @override
  String get description =>
      'Generate a feature with state management and tests.';

  @override
  String get invocation => 'packed generate feature <feature-name> [arguments]';

  @override
  Future<int> run() async {
    final args = argResults!;
    if (args.rest.length != 1) {
      usageException('Expected exactly one feature name.');
    }
    final feature = Utils.snake(args.rest.single);
    if (!Utils.isValidName(feature)) {
      usageException('"${args.rest.single}" is not a valid feature name.');
    }

    final project = _project()..ensureExists();
    final force = args.flag('force');
    final path = 'lib/features/$feature';
    if (!force && project.hasDirectory(path)) {
      throw PackedException(
        '$path already exists. Use --force to overwrite its generated files.',
      );
    }

    final existing = existingArchitecture(project, feature);
    final architecture =
        architectureFrom(args) ??
        existing ??
        project.architecture ??
        askForArchitecture(project.logger);
    if (existing != null && existing != architecture) {
      throw PackedException(
        '$path uses the ${existing.name} architecture and cannot be '
        'regenerated as ${architecture.name}. Remove the feature first.',
      );
    }

    final state =
        args.option('state') ??
        askChoice(project.logger, 'Choose state management:', [
          'cubit',
          'bloc',
        ]);
    if (!project.isInitialized) {
      project.logger.info(
        'Project not initialized. '
        'Setting up the ${architecture.name} architecture.',
      );
      await initializeProject(project, architecture);
    }
    if (architecture == Architecture.clean) generateFeatureCore(project);
    final tests = args.flag('tests');
    await project.addDependencies(
      codeDependencies(project, architecture),
      devPackages: tests ? testDependencies : const [],
    );
    generateFeature(
      project,
      feature,
      isBloc: state == 'bloc',
      architecture: architecture,
      tests: tests,
      overwrite: force,
    );
    await project.formatWritten();
    project.logger.success(
      'Feature "${Utils.pascal(feature)}" generated in $path',
    );
    return ExitCode.success.code;
  }
}
