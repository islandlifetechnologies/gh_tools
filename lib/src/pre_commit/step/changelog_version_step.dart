import 'dart:io';

import 'package:gh_tools/src/pre_commit/step/step.dart';

/// Verifies that the version in `pubspec.yaml` has an entry in `CHANGELOG.md`.
class const ChangelogVersionStep({required super.context})
    extends PreCommitStep {
  this : super(PreCommitStepType.changelogVersion);

  /// Builder for [ChangelogVersionStep].
  factory ChangelogVersionStep.builder(PreCommitStepContext context) =>
      ChangelogVersionStep(context: context);

  @override
  Future<void> run() async {
    final pubspecYaml = context.requirePubspecYaml();
    final version = pubspecYaml['version']?.toString().trim() ?? '';
    if (version.isEmpty) {
      throw StepFailedException(
        message:
            "Error: Could not find 'version' in ${context.displayPath}/pubspec.yaml.",
      );
    }

    final changelogFile = context.fs.file(
      '${context.absTargetPath}/CHANGELOG.md',
    );
    if (!changelogFile.existsSync()) {
      throw StepFailedException(
        message: "Error: CHANGELOG.md not found in '${context.displayPath}'.",
      );
    }

    final changelogContent = changelogFile.readAsStringSync();
    if (!_hasChangelogEntry(changelogContent, version)) {
      throw StepFailedException(
        message:
            "Error: Version '$version' in ${context.displayPath}/pubspec.yaml does not have an entry in ${context.displayPath}/CHANGELOG.md.",
      );
    }

    stdout.writeln(
      "==> [${context.displayPath}] Verified version '$version' has an entry in CHANGELOG.md.",
    );
  }

  bool _hasChangelogEntry(String changelogContent, String version) {
    final headingPrefix = RegExp(r'^(#+\s+)?(\[?v?)?');
    final trailingBoundary = RegExp(r'^(\]|[^0-9A-Za-z._+-])');

    for (final rawLine in changelogContent.split('\n')) {
      final line = rawLine.trimRight();
      final match = headingPrefix.firstMatch(line);
      if (match == null) {
        continue;
      }
      final stripped = line.substring(match.end);
      if (stripped.startsWith(version)) {
        final rest = stripped.substring(version.length);
        if (rest.isEmpty || trailingBoundary.hasMatch(rest)) {
          return true;
        }
      }
    }
    return false;
  }
}
