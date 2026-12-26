import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:packed/generators/core_generator.dart';
import 'package:packed/utils/project.dart';

/// A command to initialize the project with core layers and DI.
class GenerateInitCommand extends Command<int> {
  /// Creates the command.
  GenerateInitCommand(this._project);

  final Project Function() _project;

  @override
  String get name => 'init';

  @override
  String get description =>
      'Add the core layer and DI container to an existing project.';

  @override
  Future<int> run() async {
    final project = _project()..ensureExists();
    await initializeProject(project);
    await project.formatWritten();
    project.logger.success(
      'Project initialized with core layers and a DI container.',
    );
    return ExitCode.success.code;
  }
}
