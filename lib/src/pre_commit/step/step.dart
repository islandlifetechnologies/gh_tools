import 'dart:io';

import 'package:file/file.dart';
import 'package:gh_tools/src/pre_commit/step/all_step.dart';
import 'package:gh_tools/src/pre_commit/step/analyze_step.dart';
import 'package:gh_tools/src/pre_commit/step/branch_version_step.dart';
import 'package:gh_tools/src/pre_commit/step/build_runner_step.dart';
import 'package:gh_tools/src/pre_commit/step/changelog_version_step.dart';
import 'package:gh_tools/src/pre_commit/step/check_version_step.dart';
import 'package:gh_tools/src/pre_commit/step/format_fail_step.dart';
import 'package:gh_tools/src/pre_commit/step/format_step.dart';
import 'package:gh_tools/src/pre_commit/step/install_step.dart';
import 'package:gh_tools/src/pre_commit/step/integration_test_step.dart';
import 'package:gh_tools/src/pre_commit/step/monorepo_step.dart';
import 'package:gh_tools/src/pre_commit/step/pub_get_step.dart';
import 'package:gh_tools/src/pre_commit/step/publish_dry_run_step.dart';
import 'package:gh_tools/src/pre_commit/step/test_step.dart';
import 'package:yaon/yaon.dart';

/// Builder function for constructing a [PreCommitStep] from [context].
typedef PreCommitStepBuilder = PreCommitStep Function(
  PreCommitStepContext context,
);

/// Supported `dart_pre_commit` execution steps.
enum PreCommitStepType {
  all('all', 'Run all pre-commit steps sequentially.', AllStep.builder),
  analyze('analyze', 'Run "dart analyze".', AnalyzeStep.builder),
  branchVersion(
    'branch-version',
    'Verify that the version in pubspec.yaml does not match the default branch.',
    BranchVersionStep.builder,
  ),
  buildRunner(
    'build-runner',
    'If build_runner is a dependency or dev_dependency, run "dart run build_runner build".',
    BuildRunnerStep.builder,
  ),
  changelogVersion(
    'changelog-version',
    'Verify that the version in pubspec.yaml has an entry in CHANGELOG.md.',
    ChangelogVersionStep.builder,
  ),
  checkVersion(
    'check-version',
    'Check .pre-commit-config.yaml rev against the latest tag and update if needed.',
    CheckVersionStep.builder,
  ),
  format(
    'format',
    'Run "dart format" on each existing folder and re-add changed files.',
    FormatStep.builder,
  ),
  formatFail(
    'format-fail',
    'Run "dart format --set-exit-if-changed" on each existing folder.',
    FormatFailStep.builder,
  ),
  install(
    'install',
    'Creates / updates the .pre-commit-config.yaml file as necessary.',
    InstallStep.builder,
  ),
  integrationTest(
    'integration-test',
    'Run "flutter test integration_test" or "dart test integration_test" if an "integration_test" folder exists.',
    IntegrationTestStep.builder,
  ),
  monorepo(
    'monorepo',
    'Ensure .pre-commit-config.yaml and detect_changes workflows include all packages.',
    MonorepoStep.builder,
  ),
  pubGet('pub-get', 'Run "dart pub get".', PubGetStep.builder),
  publishDryRun(
    'publish-dry-run',
    'Run "dart pub publish --dry-run".',
    PublishDryRunStep.builder,
  ),
  test(
    'test',
    'Run "flutter test" or "dart test" if a "test" folder exists.',
    TestStep.builder,
  );

  const PreCommitStepType(this.key, this.description, this.builder);

  final PreCommitStepBuilder builder;
  final String description;
  final String key;

  /// Map of step CLI keys to help descriptions.
  static Map<String, String> get allowedHelp => {
    for (final value in values) value.key: value.description,
  };

  /// Looks up a [PreCommitStepType] by its CLI [key].
  static PreCommitStepType fromKey(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw ArgumentError.value(key, 'key', 'Unknown step'),
  );
}

/// Shared execution context passed to each [PreCommitStep].
class PreCommitStepContext({
  required final String absTargetPath,
  required final String displayPath,
  required final FileSystem fs,
  final Map<dynamic, dynamic>? pubspecYaml,
  required final String relPrefix,
}) {
  late Map<dynamic, dynamic>? _cachedPubspecYaml = pubspecYaml;

  /// Loads and caches `pubspec.yaml` from [absTargetPath], throwing
  /// [StepFailedException] if missing or invalid.
  Map<dynamic, dynamic> requirePubspecYaml() {
    final cached = _cachedPubspecYaml;
    if (cached != null) {
      return cached;
    }

    final pubspecFile = fs.file('$absTargetPath/pubspec.yaml');
    if (!pubspecFile.existsSync()) {
      throw StepFailedException(
        message: "Error: pubspec.yaml not found in '$displayPath'.",
      );
    }

    final rawYaml = yaon.parse(pubspecFile.readAsStringSync());
    if (rawYaml is! Map) {
      throw StepFailedException(
        message: "Error: Unable to parse '$displayPath/pubspec.yaml' as a map.",
      );
    }

    final parsed = Map<dynamic, dynamic>.from(rawYaml);
    _cachedPubspecYaml = parsed;
    return parsed;
  }
}

/// Exception thrown when a pre-commit step fails with a non-zero exit code.
class const StepFailedException({final int exitCode = 1, final String? message})
    implements Exception {}

/// Base class for individualized `dart_pre_commit` steps.
abstract class const PreCommitStep(
  final PreCommitStepType type, {
  required final PreCommitStepContext context,
}) {
  /// Creates a [PreCommitStep] instance for [type] with [context].
  static PreCommitStep create(
    PreCommitStepType type, {
    required PreCommitStepContext context,
  }) => type.builder(context);

  /// Returns `true` if [pkg] is declared in `dependencies` (or
  /// `dev_dependencies` when [includeDev] is `true`).
  bool hasDependency(
    Map<dynamic, dynamic> pubspecYaml,
    String pkg, {
    bool includeDev = false,
  }) {
    final deps = pubspecYaml['dependencies'];
    if (deps is Map && deps.containsKey(pkg)) {
      return true;
    }
    if (includeDev) {
      final devDeps = pubspecYaml['dev_dependencies'];
      if (devDeps is Map && devDeps.containsKey(pkg)) {
        return true;
      }
    }
    return false;
  }

  /// Executes this pre-commit step.
  Future<void> run();

  /// Runs [executable] with [arguments] inheriting stdio, throwing
  /// [StepFailedException] on a non-zero exit code.
  Future<void> runCommand(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    final process = await Process.start(
      executable,
      arguments,
      mode: ProcessStartMode.inheritStdio,
      runInShell: Platform.isWindows,
      workingDirectory: workingDirectory ?? context.absTargetPath,
    );
    final code = await process.exitCode;
    if (code != 0) {
      throw StepFailedException(exitCode: code);
    }
  }

  /// Runs `flutter test` or `dart test` (with optional [extraArgs]) if
  /// [folderName] exists in [PreCommitStepContext.absTargetPath].
  Future<void> runTestFolder({
    List<String> extraArgs = const [],
    required String folderName,
  }) async {
    final dir = context.fs.directory('${context.absTargetPath}/$folderName');
    if (!dir.existsSync()) {
      stdout.writeln(
        '==> [${context.displayPath}] No $folderName directory found. Skipping.',
      );
      return;
    }

    final pubspecYaml = context.requirePubspecYaml();
    final executable = testExecutable(pubspecYaml);
    final args = ['test', ...extraArgs];
    stdout.writeln(
      '==> [${context.displayPath}] Running $executable ${args.join(' ')}...',
    );
    await runCommand(executable, args);
  }

  /// Returns `'flutter'` when `flutter` is a dependency in [pubspecYaml], or
  /// `'dart'` otherwise.
  String testExecutable(Map<dynamic, dynamic> pubspecYaml) =>
      hasDependency(pubspecYaml, 'flutter') ? 'flutter' : 'dart';
}
