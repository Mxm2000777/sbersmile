# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Install / sync dependencies
flutter pub get

# Run on a connected device or emulator
flutter run

# Run tests
flutter test

# Run a single test file
flutter test test/widget_test.dart

# Analyze (lint)
flutter analyze

# Build for a specific platform
flutter build apk          # Android
flutter build ios          # iOS
flutter build web          # Web
flutter build windows      # Windows
flutter build macos        # macOS
flutter build linux        # Linux
```

During `flutter run`: press `r` for hot reload, `R` for hot restart (resets state), `q` to quit.

## Architecture

This is a fresh Flutter multiplatform app (Android, iOS, Web, Windows, macOS, Linux) targeting Dart SDK `^3.14.0`.

**Key dependency:** the app imports from `package:material_ui` (`material_ui: ^1.1.0`) rather than `package:flutter/material.dart`. All widget imports and Material component references must come from `material_ui`, not the standard Flutter SDK path.

**Current structure:** a single entry point at `lib/main.dart` with the standard counter demo — `MyApp` (StatelessWidget root) → `MaterialApp` → `MyHomePage` (StatefulWidget). As the app grows, new features should be added under `lib/` using feature-based subdirectories.

**Tests:** `test/widget_test.dart` holds the only current test, covering the counter widget. New feature tests go in `test/` alongside it.

**Dart 3 syntax in use:** the codebase uses shorthand enum/constructor dot notation (e.g., `.fromSeed(...)`, `.center`) where the type is inferred from context — this is valid Dart 3 syntax and should be preserved.

**Linting:** `flutter_lints ^6.0.0` via `analysis_options.yaml`. Platform directories (`android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/`) are excluded from analysis — only code under `lib/` and `test/` is linted. Individual rules can be suppressed with `// ignore: rule_name` on a line or `// ignore_for_file: rule_name` at the top of a file.
## Agent Delegation

Use subagents proactively:
- flutter-researcher: before complex changes, for codebase exploration and debugging.
- flutter-implementer: for implementing features and fixing bugs.
- flutter-reviewer: after significant code changes, before reporting completion.

The main agent is responsible for planning, coordinating subagents,
reviewing their results, and making final decisions.

Do not ask the user which agent to use unless there is a genuine ambiguity.