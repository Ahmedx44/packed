import 'dart:io';

import 'package:args/args.dart';
import 'package:mason_logger/mason_logger.dart';

/// How much structure generated features have.
enum Architecture {
  /// Separate data, domain and presentation layers.
  clean('Separate data, domain and presentation layers'),

  /// A model, a repository, a Cubit or Bloc, and a page.
  simple('A model, a repository, a Cubit or Bloc, and a page');

  const Architecture(this.description);

  /// A one-line explanation for help texts and prompts.
  final String description;
}

/// Adds the `--architecture` option to [parser].
void addArchitectureOption(ArgParser parser, {required String help}) {
  parser.addOption(
    'architecture',
    abbr: 'a',
    allowed: Architecture.values.map((value) => value.name),
    allowedHelp: {
      for (final value in Architecture.values) value.name: value.description,
    },
    help: help,
  );
}

/// The value of `--architecture` in [args], or null when it was omitted.
Architecture? architectureFrom(ArgResults args) =>
    switch (args.option('architecture')) {
      final name? => Architecture.values.byName(name),
      null => null,
    };

/// Asks which architecture to use. Defaults to clean without a terminal.
Architecture askForArchitecture(Logger logger) => askChoice(
  logger,
  'Choose an architecture:',
  Architecture.values,
  display: (value) => '${value.name}: ${value.description}',
);

/// Asks the user to pick one of [choices]. Returns the first one when there is
/// no terminal to ask in.
T askChoice<T extends Object>(
  Logger logger,
  String question,
  List<T> choices, {
  String Function(T choice)? display,
}) {
  if (!stdin.hasTerminal) return choices.first;
  try {
    return logger.chooseOne(
      question,
      choices: choices,
      defaultValue: choices.first,
      display: display,
    );
  } on StdinException {
    // Some non-interactive inputs, such as /dev/null, look like a terminal.
    return choices.first;
  }
}
