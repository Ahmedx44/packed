import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:packed/generators/core_generator.dart';
import 'package:packed/utils/architecture.dart';
import 'package:packed/utils/project.dart';

/// A command to initialize the project with core layers and DI.
class GenerateInitCommand extends Command<int> {
  /// Creates the command.
  GenerateInitCommand(this._project) {
    addArchitectureOption(
      argParser,
      help: 'The architecture of new features. Asks when omitted.',
    );
  }

  final Project Function() _project;

  @override
  String get name => 'init';

  @override
  String get description =>
      'Prepare an existing project for generated features.';

  @override
  Future<int> run() async {
    final project = _project()..ensureExists();
    final architecture =
        architectureFrom(argResults!) ??
        project.architecture ??
        askForArchitecture(project.logger);
    await initializeProject(project, architecture);
    await project.formatWritten();
    project.logger.success(
      'Project initialized with the ${architecture.name} architecture.',
    );
    return ExitCode.success.code;
  }
}
