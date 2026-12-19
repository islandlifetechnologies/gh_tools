import 'dart:io';

import 'package:gh_tools/src/pre_commit/step/step.dart';
import 'package:yaon/yaon.dart';

/// Verifies that the version in `pubspec.yaml` does not match the version in
/// the repository's default branch.
class const BranchVersionStep({required super.context}) extends PreCommitStep {
  this : super(PreCommitStepType.branchVersion);

  /// Builder for [BranchVersionStep].
  factory BranchVersionStep.builder(PreCommitStepContext context) =>
      BranchVersionStep(context: context);

  @override
  Future<void> run() async {
    final pubspecYaml = context.requirePubspecYaml();
    final version = pubspecYaml['version']?.toString().trim() ?? '';
    if (version.isEmpty) {
      throw StepFailedException(
        message:
            "Error: Could not find 'version' in ${context.displayPath}/pubspec.yaml.",
      );
    }

    final pubspecGitPath = '${context.relPrefix}pubspec.yaml';
    final defaultBranch = await _getDefaultBranch(context.absTargetPath);
    if (defaultBranch == null) {
      stdout.writeln(
        '==> [${context.displayPath}] No default branch found in repository. Passing validation.',
      );
      return;
    }

    final catFileResult = await Process.run(
      'git',
      ['cat-file', '-e', '$defaultBranch:$pubspecGitPath'],
      runInShell: Platform.isWindows,
      workingDirectory: context.absTargetPath,
    );

    if (catFileResult.exitCode != 0) {
      stdout.writeln(
        '==> [${context.displayPath}] $pubspecGitPath does not exist in default branch ($defaultBranch). Passing validation.',
      );
      return;
    }

    final showResult = await Process.run(
      'git',
      ['show', '$defaultBranch:$pubspecGitPath'],
      runInShell: Platform.isWindows,
      workingDirectory: context.absTargetPath,
    );
    if (showResult.exitCode != 0) {
      throw StepFailedException(
        message:
            'Error: Unable to read $defaultBranch:$pubspecGitPath: ${showResult.stderr}',
      );
    }

    final defaultYaml = yaon.parse(showResult.stdout as String);
    final defaultBranchVersion = defaultYaml is Map
        ? (defaultYaml['version']?.toString().trim() ?? '')
        : '';

    if (version == defaultBranchVersion) {
      throw StepFailedException(
        message:
            "Error: Version '$version' in $pubspecGitPath matches the version in default branch ($defaultBranch).",
      );
    }

    stdout.writeln(
      "==> [${context.displayPath}] Verified version '$version' does not match $defaultBranch ('$defaultBranchVersion').",
    );
  }

  Future<String?> _getDefaultBranch(String workingDirectory) async {
    final symRef = await Process.run(
      'git',
      ['symbolic-ref', '--quiet', '--short', 'refs/remotes/origin/HEAD'],
      runInShell: Platform.isWindows,
      workingDirectory: workingDirectory,
    );
    if (symRef.exitCode == 0) {
      final ref = (symRef.stdout as String).trim();
      if (ref.isNotEmpty && await _gitRefExists(workingDirectory, ref)) {
        return ref;
      }
    }

    for (final candidate in const [
      'origin/main',
      'origin/master',
      'origin/develop',
      'main',
      'master',
      'develop',
    ]) {
      if (await _gitRefExists(workingDirectory, candidate)) {
        return candidate;
      }
    }

    final configRef = await Process.run(
      'git',
      ['config', '--get', 'init.defaultBranch'],
      runInShell: Platform.isWindows,
      workingDirectory: workingDirectory,
    );
    if (configRef.exitCode == 0) {
      final configured = (configRef.stdout as String).trim();
      if (configured.isNotEmpty) {
        for (final candidate in ['origin/$configured', configured]) {
          if (await _gitRefExists(workingDirectory, candidate)) {
            return candidate;
          }
        }
      }
    }

    return null;
  }

  Future<bool> _gitRefExists(String workingDirectory, String ref) async {
    final result = await Process.run(
      'git',
      ['rev-parse', '--verify', '--quiet', ref],
      runInShell: Platform.isWindows,
      workingDirectory: workingDirectory,
    );
    return result.exitCode == 0;
  }
}
