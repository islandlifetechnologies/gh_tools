import 'dart:io';

import 'package:gh_tools/src/pre_commit/step/step.dart';

const _kDartFolders = ['bin', 'lib', 'test', 'tool', 'example'];

/// Runs `dart format` on each existing Dart folder and re-adds changed files.
class const FormatStep({
  required super.context,
  final bool setExitIfChanged = false,
  PreCommitStepType type = PreCommitStepType.format,
}) extends PreCommitStep {
  this : super(type);

  /// Builder for [FormatStep].
  factory FormatStep.builder(PreCommitStepContext context) =>
      FormatStep(context: context);

  @override
  Future<void> run() async {
    context.requirePubspecYaml();
    final changedRegex = RegExp(r'\([1-9]\d* changed\)');

    for (final folder in _kDartFolders) {
      final dir = context.fs.directory('${context.absTargetPath}/$folder');
      if (!dir.existsSync()) {
        continue;
      }

      stdout.writeln(
        '==> [${context.displayPath}] Running dart format $folder...',
      );
      final formatResult = await Process.run(
        'dart',
        [
          'format',
          folder,
          if (setExitIfChanged) ...['--set-exit-if-changed'],
        ],
        runInShell: Platform.isWindows,
        workingDirectory: context.absTargetPath,
      );

      final out = (formatResult.stdout as String).trimRight();
      if (out.isNotEmpty) {
        stdout.writeln(out);
      }
      final err = (formatResult.stderr as String).trimRight();
      if (err.isNotEmpty) {
        stderr.writeln(err);
      }
      if (formatResult.exitCode != 0) {
        throw StepFailedException(exitCode: formatResult.exitCode);
      }

      if (changedRegex.hasMatch(out)) {
        stdout.writeln(
          '==> [${context.displayPath}] Re-adding changed files in $folder...',
        );
        await runCommand('git', ['add', '--', folder]);
      }
    }
  }
}
