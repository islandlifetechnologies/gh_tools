import 'package:gh_tools/src/pre_commit/step/step.dart';

/// Runs `flutter test integration_test` or `dart test integration_test` if
/// an `integration_test` directory exists.
class const IntegrationTestStep({required super.context})
    extends PreCommitStep {
  this : super(PreCommitStepType.integrationTest);

  /// Builder for [IntegrationTestStep].
  factory IntegrationTestStep.builder(PreCommitStepContext context) =>
      IntegrationTestStep(context: context);

  @override
  Future<void> run() => runTestFolder(
    extraArgs: const ['integration_test'],
    folderName: 'integration_test',
  );
}
