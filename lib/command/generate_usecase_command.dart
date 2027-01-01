import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:packed/generators/feature_generator.dart';
import 'package:packed/templates/usecase_template.dart';
import 'package:packed/utils/architecture.dart';
import 'package:packed/utils/project.dart';
import 'package:packed/utils/utils.dart';

/// A command to generate a new usecase for an existing feature.
class GenerateUsecaseCommand extends Command<int> {
  /// Creates the command.
  GenerateUsecaseCommand(this._project);

  final Project Function() _project;

  @override
  String get name => 'usecase';

  @override
  String get description =>
      'Add a usecase to a feature with the clean architecture.';

  @override
  String get invocation =>
      'packed generate usecase <usecase-name> <feature-name>';

  @override
  Future<int> run() async {
    final rest = argResults!.rest;
    if (rest.length != 2) {
      usageException('Expected a usecase name and a feature name.');
    }
    final usecase = Utils.snake(rest[0]);
    final feature = Utils.snake(rest[1]);
    for (final name in [usecase, feature]) {
      if (!Utils.isValidName(name)) {
        usageException('"$name" is not a valid name.');
      }
    }

    final project = _project()..ensureExists();
    final base = 'lib/features/$feature';
    if (existingArchitecture(project, feature) == Architecture.simple) {
      throw PackedException(
        'Feature "$feature" uses the simple architecture, which has no '
        'usecases. Add a method to '
        '$base/data/${feature}_repository.dart instead.',
      );
    }
    final diPath = '$base/di/${feature}_di.dart';
    if (!project
        .file('$base/domain/repositories/${feature}_repository.dart')
        .existsSync()) {
      throw PackedException(
        'Feature "$feature" does not exist. '
        'Create it with "packed generate feature $feature".',
      );
    }
    final path = '$base/domain/usecases/${usecase}_usecase.dart';
    if (project.file(path).existsSync()) {
      throw PackedException('$path already exists.');
    }

    project.write(path, UsecaseTemplate.usecaseTemplate(usecase, feature));
    if (project.file(diPath).existsSync()) {
      project.edit(diPath, (source) {
        final registration =
            '  sl.registerLazySingleton('
            '() => ${Utils.pascal(usecase)}UseCase(sl()));';
        final edited = Utils.addImport(
          source,
          "import '../domain/usecases/${usecase}_usecase.dart';",
        );
        return Utils.insertAfterMarker(edited, '// Usecases', registration) ??
            Utils.insertBeforeLastBrace(edited, registration);
      });
    } else {
      project.logger.warn('$diPath not found. Register the usecase yourself.');
    }
    await project.formatWritten();
    project.logger.success('Usecase generated at $path');
    return ExitCode.success.code;
  }
}
