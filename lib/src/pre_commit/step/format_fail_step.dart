import 'package:gh_tools/src/pre_commit/step/format_step.dart';
import 'package:gh_tools/src/pre_commit/step/step.dart';

/// Runs `dart format --set-exit-if-changed` on each existing Dart folder.
class const FormatFailStep({required super.context}) extends FormatStep {
  this : super(setExitIfChanged: true, type: PreCommitStepType.formatFail);

  /// Builder for [FormatFailStep].
  factory FormatFailStep.builder(PreCommitStepContext context) =>
      FormatFailStep(context: context);
}
