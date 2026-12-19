import 'dart:io';

import 'package:gh_tools/src/pre_commit/step/step.dart';

/// Runs `dart analyze`.
class const AnalyzeStep({required super.context}) extends PreCommitStep {
  this : super(PreCommitStepType.analyze);

  /// Builder for [AnalyzeStep].
  factory AnalyzeStep.builder(PreCommitStepContext context) =>
      AnalyzeStep(context: context);

  @override
  Future<void> run() async {
    context.requirePubspecYaml();
    stdout.writeln('==> [${context.displayPath}] Running dart analyze...');
    await runCommand('dart', ['analyze']);
  }
}
