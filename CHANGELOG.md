## 0.4.0

- Feature: Added the `simple` architecture, which generates a model, a repository, a Cubit or Bloc, and one page per feature. Choose it with `--architecture simple` or from the prompt in `packed create` and `packed generate init`.
- Feature: The choice is saved in `packed.yaml` and used for new features. Pass `--architecture` to `packed generate feature` to choose another one for a single feature. Existing projects stay clean.

## 0.3.0

- Feature: Added `packed create <project-name>` to create a complete Clean Architecture app with environments, routing, networking, theming, localization, tests and CI.
- Feature: Generated features now load data end to end (status, data and error) instead of leaving the Cubit or Bloc empty.
- Feature: Generated features include repository, usecase and Cubit/Bloc tests. Skip them with `--no-tests`.
- Feature: Generated features are added to the app router when the project was made with `packed create`.
- Feature: Added `--state` to choose Cubit or Bloc without a prompt, the `g` alias, `--help` and `--version`.
- Feature: Uses `material_ui` instead of the deprecated `flutter/material.dart` in projects that depend on it.
- Fix: Names with hyphens or spaces no longer generate invalid Dart.
- Fix: Errors are reported with a non-zero exit code, including failed `flutter pub add` calls.
- **Breaking**: `generate feature` and `generate usecase` refuse to overwrite existing code. Use `--force` to regenerate a feature.
- **Breaking**: `generate init` keeps core files that already exist.
- **Breaking**: Commands must be run in a directory with a `pubspec.yaml`.

## 0.2.8

- Fix: Updated `InternetConnectionChecker` to use constructor call `()` instead of `instance` in feature DI template.

## 0.2.7

- Feature: Added `internet_connection_checker` to the list of automatically installed dependencies.
- Documentation: Added critical instruction to README about manually initializing dependency injection in `main.dart`.

## 0.2.6

- Refactor: Updated `InternetConnectionChecker` to use `.instance` in core DI template.
- Refactor: Reverted `RemoteDataSourceImpl` to use constructor call `()` instead of `instance` in feature DI template.

## 0.2.5

- Feature: Updated core import paths in templates to use 4-level relative paths (`../../../../core/`).
- Refactor: Updated `RemoteDataSourceImpl` to use a singleton `instance` in DI registration.
- Documentation: Added a note in README that commands must be run from the project's root directory.

## 0.2.4

- Feature: Automatically run `packed generate init` if the project is not initialized when generating a feature or usecase.
- Fix: Added `isInitialized` check to prevent errors when core layers are missing.
- Fix: Resolved missing `dart:io` import in `generate_usecase_command.dart`.

## 0.2.3

- Feature: Added interactive prompt to choose between **Cubit** and **Bloc** when generating a feature.
- Feature: Added Bloc and Event templates for feature generation.
- Refactor: Updated DI, Page, and View templates to support both Cubit and Bloc architectures.

## 0.2.2

- Fix: Added missing documentation comments for public APIs.
- Fix: Added `lints` package and resolved all static analysis warnings.
- Fix: Improved cross-platform compatibility by cleaning up dependencies.

## 0.2.1

- Feature: Added `packed generate init` command to bootstrap project with core layers and DI container.
- Documentation: Improved README with badges, better formatting, and comprehensive usage guides.

## 0.2.0

- Feature: Added automatic installation of required dependencies (`flutter_bloc`, `get_it`, `equatable`, `dartz`).
- Feature: Added Clean Architecture support for feature generation.
- Feature: Added GetIt dependency injection support.
- Feature: Added standalone usecase generation with automatic DI registration.
- Feature: Added Domain layer (entities, repositories, usecases).
- Feature: Added Data layer (datasources, models, repositories).
- Refactor: Moved presentation files to `presentation/` directory.

## 0.1.3

- Chore: Updated versioning and project structure.

## 0.1.2

- Fix: Updated version number to 0.1.2.
