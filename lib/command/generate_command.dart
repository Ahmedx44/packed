import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:packed/command/generate_feature_command.dart';
import 'package:packed/command/generate_init_command.dart';
import 'package:packed/command/generate_usecase_command.dart';
import 'package:packed/utils/project.dart';

/// Groups the commands that add code to an existing project.
class GenerateCommand extends Command<int> {
  /// Creates the command and its subcommands.
  GenerateCommand(Logger logger, ProcessRunner runner, Directory directory) {
    Project project() => Project(directory, logger, runner);
    addSubcommand(GenerateInitCommand(project));
    addSubcommand(GenerateFeatureCommand(project));
    addSubcommand(GenerateUsecaseCommand(project));
  }

  @override
  String get name => 'generate';

  @override
  List<String> get aliases => ['g'];

  @override
  String get description => 'Add features and usecases to a Flutter project.';
}
