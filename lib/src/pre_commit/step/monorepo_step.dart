import 'dart:io';

import 'package:gh_tools/src/pre_commit/monorepo.dart';
import 'package:gh_tools/src/pre_commit/step/step.dart';

/// Ensures `.pre-commit-config.yaml` and `detect_changes` workflows include all
/// workspace packages.
class const MonorepoStep({required super.context}) extends PreCommitStep {
  this : super(PreCommitStepType.monorepo);

  /// Builder for [MonorepoStep].
  factory MonorepoStep.builder(PreCommitStepContext context) =>
      MonorepoStep(context: context);

  @override
  Future<void> run() async {
    final result = runMonorepoCheck(
      absTargetPath: context.absTargetPath,
      fs: context.fs,
    );
    if (result.skipped) {
      stdout.writeln(
        '==> [${context.displayPath}] Not a multi-package monorepo. Skipping monorepo check.',
      );
      return;
    }

    if (result.modifiedFiles.isNotEmpty) {
      final files = result.modifiedFiles.join(', ');
      throw StepFailedException(
        message:
            'Alert: Updated $files to sync with the packages folder. Please stage the updated file(s) and re-run prek.',
      );
    }

    stdout.writeln(
      '==> [${context.displayPath}] Monorepo configuration is in sync.',
    );
  }
}
