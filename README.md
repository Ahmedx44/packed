# Packed CLI 📦

[![Pub Version](https://img.shields.io/pub/v/packed?color=blue)](https://pub.dev/packages/packed)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

A CLI to create Flutter apps with **Clean Architecture** or a lighter **simple** structure, using **BLoC/Cubit**, and to keep adding features to them without writing boilerplate.

---

## 🚀 Features

- 🏁 **Full app template**: `packed create` gives you a running app with environments, routing, networking, theming, localization, tests and CI.
- 🏗️ **Clean or simple**: Full Data, Domain, and Presentation layers, or just a model, repository, Cubit/Bloc and page.
- 🧪 **Tests included**: Every feature comes with Cubit/Bloc tests and tests for its data and usecases.
- 💉 **Dependency Injection**: Automatic `get_it` registration for all layers.
- 🧭 **Routing**: New features are added to the `go_router` configuration of created apps.
- 📦 **Auto-Dependencies**: Installs only the packages your project is missing.
- 🛡️ **Safe**: Never overwrites your code unless you pass `--force`.

---

## 📥 Installation

```bash
dart pub global activate packed
```

---

## 🛠️ Usage

### 1. Create an App

```bash
packed create my_app
```

| Option | Description |
| --- | --- |
| `-a, --architecture` | `clean` or `simple`. Asks when omitted |
| `-o, --output-directory` | Where to create the project folder |
| `--org` | Organization, such as `com.acme` (default `com.example`) |
| `--description` | Project description |
| `--platforms` | Comma-separated platforms, such as `android,ios` |
| `-s, --state` | `cubit` (default) or `bloc` for the home feature |

**What you get:**

```text
my_app/
├── .github/workflows/ci.yaml   # Format, analyze and test
├── lib/
│   ├── app/                    # The root widget
│   ├── core/                   # Config, errors, network, router, theme, usecases
│   ├── features/home/          # A working example feature
│   ├── l10n/                   # Translations
│   ├── bootstrap.dart          # Startup shared by all environments
│   ├── injection_container.dart
│   ├── main.dart
│   └── main_development.dart, main_staging.dart, main_production.dart
└── test/
```

The environments differ in Dart configuration only. Native Android flavors and iOS schemes are not generated.

> The commands below must be run from the **root directory** of a Flutter project.

### Clean or Simple?

| | `clean` | `simple` |
| --- | --- | --- |
| Files per Cubit feature | 11, plus 3 tests | 5, plus 2 tests |
| Data | Entity, model, data source, repository contract and implementation | Model and repository |
| Logic | Usecase, then Cubit/Bloc | Cubit/Bloc calls the repository |
| Errors | `Either<Failure, T>` | Exceptions, caught in the Cubit/Bloc |

Packed saves the choice in `packed.yaml` and uses it for new features. Both kinds can live in the same app. Projects without `packed.yaml` are clean.

### 2. Add Packed to an Existing Project

Apps made with `packed create` don't need this step.

```bash
packed generate init
```

Asks for an architecture, then creates `lib/injection_container.dart` and, for `clean`, the core layer. Then initialize the container in your `main.dart`, or the generated pages will crash:

```dart
import 'injection_container.dart' as di;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await di.init(); // Initialize dependencies
  runApp(const MyApp());
}
```

### 3. Generate a Feature

```bash
packed generate feature home
```

| Option | Description |
| --- | --- |
| `-a, --architecture` | `clean` or `simple`. Defaults to that of the project |
| `-s, --state` | `cubit` or `bloc`. Asks when omitted |
| `--no-tests` | Don't generate tests |
| `-f, --force` | Overwrite the generated files of an existing feature |

**Generated structure with `simple`:**

```text
lib/features/home/
├── data/
│   ├── home_model.dart
│   └── home_repository.dart
├── cubit/ (or bloc/)
│   ├── home_cubit.dart
│   └── home_state.dart
└── home_page.dart
```

**Generated structure with `clean`:**

```text
lib/features/home/
├── data/
│   ├── datasources/home_remote_datasource.dart
│   ├── models/home_model.dart
│   └── repositories/home_repository_impl.dart
├── domain/
│   ├── entities/home_entity.dart
│   ├── repositories/home_repository.dart
│   └── usecases/get_home_usecase.dart
├── presentation/
│   ├── cubit/ (or bloc/)
│   │   ├── home_cubit.dart & home_state.dart
│   │   └── (or home_bloc.dart, home_event.dart & home_state.dart)
│   └── pages/home_page.dart & home_view.dart
└── di/
    └── home_di.dart (Dependency Injection)
```

### 4. Generate a Standalone Usecase

Adds a new usecase to an existing `clean` feature and automatically registers it in the feature's DI file.

```bash
packed generate usecase <usecase_name> <feature_name>
```

**Example:**

```bash
packed generate usecase UpdateProfile Home
```

**This command will:**

1. Create `update_profile_usecase.dart` in `lib/features/home/domain/usecases/`.
2. Add the necessary import to `lib/features/home/di/home_di.dart`.
3. Register `UpdateProfileUseCase` in the `GetIt` container within the DI file.

---

## 🏛️ Clean Architecture Overview

### 🎨 Presentation Layer

- **Cubit / Bloc**: Handles state management using the Cubit or Bloc pattern.
- **Page**: The entry point widget that provides the Cubit/Bloc using `GetIt`.
- **View**: The actual UI layout, separated from the Page for better testing and readability.

### 🌐 Domain Layer

- **Entities**: Simple business objects extending `Equatable`.
- **Repositories**: Abstract interfaces defining the contract for data operations.
- **Usecases**: Single-responsibility classes containing business logic.

### 💾 Data Layer

- **Models**: Data Transfer Objects (DTOs) with JSON serialization (extends Entities).
- **Datasources**: Remote and Local data handling logic.
- **Repository Impl**: Concrete implementation of domain repositories.

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
