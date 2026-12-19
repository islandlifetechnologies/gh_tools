import 'package:gh_tools/src/pre_commit/step/integration_test_step.dart';
import 'package:gh_tools/src/pre_commit/step/step.dart';

/// Runs `flutter test` or `dart test` (plus integration tests if present).
class const TestStep({required super.context}) extends PreCommitStep {
  this : super(PreCommitStepType.test);

  /// Builder for [TestStep].
  factory TestStep.builder(PreCommitStepContext context) =>
      TestStep(context: context);

  @override
  Future<void> run() async {
    await runTestFolder(folderName: 'test');
    await IntegrationTestStep(context: context).run();
  }
}
