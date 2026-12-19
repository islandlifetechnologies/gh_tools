import 'package:gh_tools/src/pre_commit/step/step.dart';

/// Runs all default pre-commit validation steps sequentially.
class const AllStep({required super.context}) extends PreCommitStep {
  this : super(PreCommitStepType.all);

  /// Builder for [AllStep].
  factory AllStep.builder(PreCommitStepContext context) =>
      AllStep(context: context);

  static const _kSteps = [
    PreCommitStepType.pubGet,
    PreCommitStepType.buildRunner,
    PreCommitStepType.format,
    PreCommitStepType.analyze,
    PreCommitStepType.test,
    PreCommitStepType.integrationTest,
    PreCommitStepType.changelogVersion,
    PreCommitStepType.branchVersion,
  ];

  @override
  Future<void> run() async {
    for (final stepType in _kSteps) {
      await PreCommitStep.create(stepType, context: context).run();
    }
  }
}
