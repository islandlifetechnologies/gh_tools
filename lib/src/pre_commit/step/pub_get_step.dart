import 'dart:io';

import 'package:gh_tools/src/pre_commit/step/step.dart';

/// Runs `dart pub get`.
class const PubGetStep({required super.context}) extends PreCommitStep {
  this : super(PreCommitStepType.pubGet);

  /// Builder for [PubGetStep].
  factory PubGetStep.builder(PreCommitStepContext context) =>
      PubGetStep(context: context);

  @override
  Future<void> run() async {
    context.requirePubspecYaml();
    stdout.writeln('==> [${context.displayPath}] Running dart pub get...');
    await runCommand('dart', ['pub', 'get']);
  }
}
