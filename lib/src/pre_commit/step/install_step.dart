import 'dart:io';

import 'package:gh_tools/src/pre_commit/step/step.dart';
import 'package:gh_tools/src/pre_commit/templates.dart';

/// Installs `.pre-commit-config.yaml`, missing GitHub workflows, and `prek` hooks.
class const InstallStep({required super.context}) extends PreCommitStep {
  this : super(PreCommitStepType.install);

  /// Builder for [InstallStep].
  factory InstallStep.builder(PreCommitStepContext context) =>
      InstallStep(context: context);

  @override
  Future<void> run() async {
    stdout.writeln('Installing prek hooks...');

    installConfigAndWorkflows(
      absTargetPath: context.absTargetPath,
      fs: context.fs,
    );

    await runCommand('prek', ['install', '-f']);
  }
}
