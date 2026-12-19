import 'dart:io';

import 'package:gh_tools/src/pre_commit/step/step.dart';

/// Runs `dart run build_runner build` when `build_runner` is a dependency.
class const BuildRunnerStep({required super.context}) extends PreCommitStep {
  this : super(PreCommitStepType.buildRunner);

  /// Builder for [BuildRunnerStep].
  factory BuildRunnerStep.builder(PreCommitStepContext context) =>
      BuildRunnerStep(context: context);

  @override
  Future<void> run() async {
    final pubspecYaml = context.requirePubspecYaml();
    if (hasDependency(pubspecYaml, 'build_runner', includeDev: true)) {
      stdout.writeln(
        '==> [${context.displayPath}] Running dart run build_runner build...',
      );
      await runCommand('dart', ['run', 'build_runner', 'build']);
    } else {
      stdout.writeln(
        '==> [${context.displayPath}] build_runner is not a dependency. Skipping.',
      );
    }
  }
}
