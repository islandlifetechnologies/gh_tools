import 'dart:io';

import 'package:gh_tools/src/pre_commit/step/step.dart';

/// Runs `dart pub publish --dry-run`.
class const PublishDryRunStep({required super.context}) extends PreCommitStep {
  this : super(PreCommitStepType.publishDryRun);

  /// Builder for [PublishDryRunStep].
  factory PublishDryRunStep.builder(PreCommitStepContext context) =>
      PublishDryRunStep(context: context);

  @override
  Future<void> run() async {
    context.requirePubspecYaml();
    stdout.writeln(
      '==> [${context.displayPath}] Running dart pub publish --dry-run...',
    );
    await runCommand('dart', ['pub', 'publish', '--dry-run']);
  }
}
