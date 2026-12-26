import 'dart:io';

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:packed/command/create_command.dart';
import 'package:packed/command/generate_command.dart';
import 'package:packed/utils/project.dart';
import 'package:packed/version.dart';

/// The main CLI class for the Packed tool.
class PackedCli extends CommandRunner<int> {
  /// Creates the CLI. The parameters exist so tests can replace the logger,
  /// the process runner and the working directory.
  PackedCli({
    Logger? logger,
    ProcessRunner processRunner = runProcess,
    Directory? workingDirectory,
  }) : _logger = logger ?? Logger(),
       super('packed', 'Create and grow Clean Architecture Flutter apps.') {
    final directory = workingDirectory ?? Directory.current;
    argParser.addFlag(
      'version',
      negatable: false,
      help: 'Print the current version.',
    );
    addCommand(CreateCommand(_logger, processRunner, directory));
    addCommand(GenerateCommand(_logger, processRunner, directory));
  }

  final Logger _logger;

  @override
  void printUsage() => _logger.info(usage);

  /// Runs the CLI with the provided [args] and returns the process exit code.
  @override
  Future<int> run(Iterable<String> args) async {
    try {
      return await runCommand(parse(args)) ?? ExitCode.success.code;
    } on UsageException catch (e) {
      _logger
        ..err(e.message)
        ..info('')
        ..info(e.usage);
      return ExitCode.usage.code;
    } on PackedException catch (e) {
      _logger.err(e.message);
      return ExitCode.software.code;
    } on FileSystemException catch (e) {
      _logger.err('${e.message}: ${e.path}');
      return ExitCode.ioError.code;
    }
  }

  @override
  Future<int?> runCommand(ArgResults topLevelResults) async {
    if (topLevelResults.flag('version')) {
      _logger.info(packageVersion);
      return ExitCode.success.code;
    }
    return super.runCommand(topLevelResults);
  }
}
