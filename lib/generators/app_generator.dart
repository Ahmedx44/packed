import 'package:packed/generators/core_generator.dart';
import 'package:packed/generators/feature_generator.dart';
import 'package:packed/templates/app_template.dart';
import 'package:packed/utils/architecture.dart';
import 'package:packed/utils/project.dart';

/// Turns a freshly created, empty Flutter [project] into the packed template.
Future<void> generateApp(
  Project project, {
  required String name,
  required bool isBloc,
  required Architecture architecture,
}) async {
  if (architecture == Architecture.clean) generateCleanCore(project);
  project.saveArchitecture(architecture);
  for (final MapEntry(key: path, value: content) in AppTemplate.files(
    name,
    materialImport: project.materialImport,
    architecture: architecture,
  ).entries) {
    project.write(path, content, overwrite: true);
  }
  // Generates AppLocalizations whenever packages are resolved.
  project.edit(
    'pubspec.yaml',
    (source) => source.replaceFirst(
      RegExp(r'^flutter:[ \t]*$', multiLine: true),
      'flutter:\n  generate: true',
    ),
  );
  generateFeature(project, 'home', isBloc: isBloc, architecture: architecture);

  await project.run('Adding localization support', 'flutter', [
    'pub',
    'add',
    'flutter_localizations',
    '--sdk=flutter',
  ]);
  await project.addDependencies([
    ...codeDependencies(project, architecture),
    'dio',
    'go_router',
    // The version is dictated by flutter_localizations.
    'intl:any',
  ], devPackages: testDependencies);
  await project.run('Generating localizations', 'flutter', ['gen-l10n']);
  await project.run('Formatting', 'dart', ['format', 'lib', 'test']);
}
