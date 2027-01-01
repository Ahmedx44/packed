import 'dart:io';

import 'package:mason_logger/mason_logger.dart';
import 'package:packed/utils/architecture.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// Runs an external program and returns its result.
typedef ProcessRunner =
    Future<ProcessResult> Function(
      String executable,
      List<String> arguments, {
      String? workingDirectory,
    });

/// The default [ProcessRunner].
Future<ProcessResult> runProcess(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
}) => Process.run(
  executable,
  arguments,
  workingDirectory: workingDirectory,
  // `flutter` and `dart` are .bat files on Windows.
  runInShell: Platform.isWindows,
);

/// A failure with a message meant for the user.
class PackedException implements Exception {
  /// Creates an exception with a user-facing [message].
  const PackedException(this.message);

  /// What went wrong.
  final String message;

  @override
  String toString() => message;
}

/// A Flutter project on disk that code is generated into.
class Project {
  /// Creates a project rooted at [root].
  Project(this.root, this.logger, this._runProcess);

  /// The directory that contains `pubspec.yaml`.
  final Directory root;

  /// Where progress is reported.
  final Logger logger;

  final ProcessRunner _runProcess;
  final _written = <String>[];

  /// The file at the project-relative [path].
  File file(String path) => File(p.join(root.path, path));

  /// Whether the project-relative [path] is an existing directory.
  bool hasDirectory(String path) =>
      Directory(p.join(root.path, path)).existsSync();

  /// Whether the DI container and, in clean projects, the core layer exist.
  bool get isInitialized =>
      file('lib/injection_container.dart').existsSync() &&
      (hasDirectory('lib/core') || file(_settingsPath).existsSync());

  static const _settingsPath = 'packed.yaml';

  /// The architecture of this project, or null when it isn't initialized.
  ///
  /// Projects from before `packed.yaml` existed are clean.
  Architecture? get architecture {
    final settings = file(_settingsPath);
    if (!settings.existsSync()) {
      return isInitialized ? Architecture.clean : null;
    }
    Object? yaml;
    try {
      yaml = loadYaml(settings.readAsStringSync());
    } on YamlException catch (e) {
      throw PackedException('Could not read $_settingsPath: ${e.message}');
    }
    final name = yaml is YamlMap ? yaml['architecture'] : null;
    return Architecture.values.asNameMap()[name] ??
        (throw const PackedException(
          '$_settingsPath must contain "architecture: clean" or '
          '"architecture: simple".',
        ));
  }

  /// Records [architecture] as the default for new features.
  void saveArchitecture(Architecture architecture) => write(
    _settingsPath,
    '# Settings for Packed CLI.\n'
    '# The architecture of new features: clean or simple.\n'
    'architecture: ${architecture.name}\n',
    overwrite: true,
  );

  /// Throws unless [root] contains a `pubspec.yaml`.
  void ensureExists() {
    if (!file('pubspec.yaml').existsSync()) {
      throw const PackedException(
        'No pubspec.yaml found. Run this from the root of a Flutter project, '
        'or start one with "packed create <project-name>".',
      );
    }
  }

  YamlMap get _pubspec {
    try {
      final yaml = loadYaml(file('pubspec.yaml').readAsStringSync());
      if (yaml is YamlMap) return yaml;
    } on YamlException catch (e) {
      throw PackedException('Could not read pubspec.yaml: ${e.message}');
    }
    throw const PackedException('pubspec.yaml is not a valid pubspec.');
  }

  /// The package name declared in `pubspec.yaml`.
  String get packageName => _pubspec['name'].toString();

  /// The Material library to import.
  ///
  /// Newer Flutter versions ship it as the `material_ui` package.
  String get materialImport => switch (_pubspec['dependencies']) {
    final YamlMap map when map.containsKey('material_ui') =>
      'package:material_ui/material_ui.dart',
    _ => 'package:flutter/material.dart',
  };

  /// Writes [content] to [path]. Existing files are kept unless [overwrite].
  void write(String path, String content, {bool overwrite = false}) {
    final target = file(path);
    if (target.existsSync() && !overwrite) {
      logger.detail('Kept existing $path');
      return;
    }
    target
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
    _written.add(path);
  }

  /// Replaces the contents of [path] with the result of [edit].
  void edit(String path, String Function(String source) edit) {
    final target = file(path);
    target.writeAsStringSync(edit(target.readAsStringSync()));
  }

  /// Adds the [packages] and [devPackages] missing from `pubspec.yaml`.
  Future<void> addDependencies(
    List<String> packages, {
    List<String> devPackages = const [],
  }) async {
    final pubspec = _pubspec;
    final present = {
      for (final section in ['dependencies', 'dev_dependencies'])
        if (pubspec[section] case final YamlMap map) ...map.keys,
    };
    bool isMissing(String package) =>
        !present.contains(package.split(':').first);
    final missing = [
      ...packages.where(isMissing),
      ...devPackages.where(isMissing).map((package) => 'dev:$package'),
    ];
    if (missing.isEmpty) return;
    await run('Adding dependencies', 'flutter', ['pub', 'add', ...missing]);
  }

  /// Formats the Dart files written so far.
  Future<void> formatWritten() async {
    final paths = _written.where((path) => path.endsWith('.dart')).toList();
    if (paths.isEmpty) return;
    await run('Formatting', 'dart', ['format', ...paths]);
    _written.clear();
  }

  /// Runs a program in the project, showing [label] as progress.
  Future<void> run(String label, String executable, List<String> arguments) =>
      runStep(logger, _runProcess, label, executable, arguments, root.path);
}

/// Runs a program in [directory], throwing a [PackedException] if it fails.
Future<void> runStep(
  Logger logger,
  ProcessRunner runProcess,
  String label,
  String executable,
  List<String> arguments,
  String directory,
) async {
  final progress = logger.progress(label);
  final ProcessResult result;
  try {
    result = await runProcess(
      executable,
      arguments,
      workingDirectory: directory,
    );
  } on ProcessException catch (e) {
    progress.fail();
    throw PackedException('Could not run "$executable": ${e.message}');
  }
  if (result.exitCode != 0) {
    progress.fail();
    final output = '${result.stdout}\n${result.stderr}'.trim();
    throw PackedException(
      '"$executable ${arguments.join(' ')}" failed:\n$output',
    );
  }
  progress.complete();
}
