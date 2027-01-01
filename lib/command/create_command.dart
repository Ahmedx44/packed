import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:packed/generators/app_generator.dart';
import 'package:packed/utils/architecture.dart';
import 'package:packed/utils/project.dart';
import 'package:packed/utils/utils.dart';
import 'package:path/path.dart' as p;

/// A command to create a complete Flutter app from the packed template.
class CreateCommand extends Command<int> {
  /// Creates the command.
  CreateCommand(this._logger, this._runProcess, this._workingDirectory) {
    addArchitectureOption(
      argParser,
      help: 'How much structure features have. Asks when omitted.',
    );
    argParser
      ..addOption(
        'output-directory',
        abbr: 'o',
        help: 'Where to create the project folder.',
      )
      ..addOption(
        'description',
        defaultsTo: 'A Flutter app created by Packed CLI.',
        help: 'The description for the new project.',
      )
      ..addOption(
        'org',
        defaultsTo: 'com.example',
        help: 'The organization, in reverse domain name notation.',
      )
      ..addMultiOption(
        'platforms',
        allowed: ['android', 'ios', 'web', 'macos', 'windows', 'linux'],
        help: 'The platforms to support. Defaults to all enabled platforms.',
      )
      ..addOption(
        'state',
        abbr: 's',
        allowed: ['cubit', 'bloc'],
        defaultsTo: 'cubit',
        help: 'State management for the home feature.',
      );
  }

  final Logger _logger;
  final ProcessRunner _runProcess;
  final Directory _workingDirectory;

  @override
  String get name => 'create';

  @override
  String get description =>
      'Create a Flutter app with clean or simple architecture.';

  @override
  String get invocation => 'packed create <project-name> [arguments]';

  @override
  Future<int> run() async {
    final args = argResults!;
    if (args.rest.length != 1) {
      usageException('Expected exactly one project name.');
    }
    final name = args.rest.single;
    if (!Utils.isValidName(name)) {
      usageException(
        '"$name" is not a valid package name. '
        'Use lowercase_with_underscores, for example my_app.',
      );
    }

    final parent = Directory(
      p.join(_workingDirectory.path, args.option('output-directory') ?? ''),
    );
    final root = Directory(p.join(parent.path, name));
    if (FileSystemEntity.typeSync(root.path) != FileSystemEntityType.notFound &&
        (!root.existsSync() || root.listSync().isNotEmpty)) {
      throw PackedException('${root.path} already exists and is not empty.');
    }
    final architecture = architectureFrom(args) ?? askForArchitecture(_logger);
    parent.createSync(recursive: true);

    final platforms = args.multiOption('platforms');
    await runStep(_logger, _runProcess, 'Creating Flutter project', 'flutter', [
      'create',
      '--empty',
      '--no-pub',
      '--project-name=$name',
      '--org=${args.option('org')}',
      '--description=${args.option('description')}',
      if (platforms.isNotEmpty) '--platforms=${platforms.join(',')}',
      root.path,
    ], parent.path);

    await generateApp(
      Project(root, _logger, _runProcess),
      name: name,
      isBloc: args.option('state') == 'bloc',
      architecture: architecture,
    );

    _logger
      ..success('Created $name with the ${architecture.name} architecture')
      ..info('')
      ..info('  cd ${p.relative(root.path, from: _workingDirectory.path)}')
      ..info('  flutter run')
      ..info('')
      ..info('Add a feature with: packed generate feature <feature-name>');
    return ExitCode.success.code;
  }
}
