import 'dart:io';

import 'package:file/file.dart';
import 'package:gh_tools/src/pre_commit/step/step.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:yaon/yaon.dart';

/// Result of running [runCheckVersion].
class const CheckVersionResult({
  final String? latestVersion,
  final bool modified = false,
  final String? previousVersion,
  final bool skipped = false,
}) {}

/// Checks `.pre-commit-config.yaml` `rev` against the latest tag in the
/// `gh_tools` repository and updates it if they do not match.
Future<CheckVersionResult> runCheckVersion({
  required String absTargetPath,
  required FileSystem fs,
  Future<String?> Function(String repoUrl)? getLatestTag,
}) async {
  final configFile = fs.file('$absTargetPath/.pre-commit-config.yaml');
  if (!configFile.existsSync()) {
    return const CheckVersionResult(skipped: true);
  }

  final rawContent = configFile.readAsStringSync();
  final parsedYaml = yaon.parse(rawContent);
  if (parsedYaml is! Map) {
    return const CheckVersionResult(skipped: true);
  }

  final repos = parsedYaml['repos'];
  if (repos is! List) {
    return const CheckVersionResult(skipped: true);
  }

  String? repoUrl;
  String? currentRev;
  for (final repo in repos) {
    if (repo is Map) {
      final url = repo['repo']?.toString() ?? '';
      if (url.contains('gh_tools')) {
        repoUrl = url;
        currentRev = repo['rev']?.toString();
        break;
      }
    }
  }

  if (repoUrl == null || currentRev == null || currentRev.isEmpty) {
    return const CheckVersionResult(skipped: true);
  }

  final latestTag = await (getLatestTag ?? _fetchLatestGitTag)(repoUrl);
  if (latestTag == null || latestTag.isEmpty) {
    return const CheckVersionResult(skipped: true);
  }

  if (currentRev == latestTag) {
    return CheckVersionResult(
      latestVersion: latestTag,
      previousVersion: currentRev,
    );
  }

  final updated = _updateGhToolsRev(rawContent, latestTag);
  if (updated == null || updated == rawContent) {
    return CheckVersionResult(
      latestVersion: latestTag,
      previousVersion: currentRev,
    );
  }

  configFile.writeAsStringSync(updated);
  return CheckVersionResult(
    latestVersion: latestTag,
    modified: true,
    previousVersion: currentRev,
  );
}

Future<String?> _fetchLatestGitTag(String repoUrl) async {
  final result = await Process.run('git', [
    'ls-remote',
    '--tags',
    '--refs',
    repoUrl,
  ], runInShell: Platform.isWindows);
  if (result.exitCode != 0) {
    throw StepFailedException(
      message: 'Error: Failed to fetch tags from $repoUrl: ${result.stderr}',
    );
  }

  final stdoutStr = result.stdout as String;
  String? bestTag;
  Version? bestVersion;

  for (final rawLine in stdoutStr.split(RegExp(r'\r?\n'))) {
    final line = rawLine.trim();
    if (line.isEmpty) {
      continue;
    }
    const prefix = 'refs/tags/';
    final idx = line.indexOf(prefix);
    if (idx == -1) {
      continue;
    }
    final tag = line.substring(idx + prefix.length).trim();
    final versionStr = tag.startsWith('v') ? tag.substring(1) : tag;
    try {
      final parsed = Version.parse(versionStr);
      if (bestVersion == null || parsed > bestVersion) {
        bestVersion = parsed;
        bestTag = tag;
      }
    } catch (_) {
      // Ignore non-semver tags.
    }
  }

  return bestTag;
}

String? _updateGhToolsRev(String rawContent, String latestTag) {
  final eol = rawContent.contains('\r\n') ? '\r\n' : '\n';
  final lines = rawContent.split(RegExp(r'\r?\n'));
  var inGhToolsRepo = false;

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final repoMatch = RegExp(r'^(\s*-\s*repo:\s*)(.+)$').firstMatch(line);
    if (repoMatch != null) {
      inGhToolsRepo = repoMatch.group(2)!.contains('gh_tools');
      continue;
    }

    if (inGhToolsRepo) {
      final revMatch = RegExp(r'^(\s*rev:\s*)([^\s#]+)(.*)$').firstMatch(line);
      if (revMatch != null) {
        lines[i] = '${revMatch.group(1)}$latestTag${revMatch.group(3)}';
        return lines.join(eol);
      }
    }
  }

  return null;
}

/// Checks `.pre-commit-config.yaml` `rev` against the latest tag in `gh_tools`.
class const CheckVersionStep({required super.context}) extends PreCommitStep {
  this : super(PreCommitStepType.checkVersion);

  /// Builder for [CheckVersionStep].
  factory CheckVersionStep.builder(PreCommitStepContext context) =>
      CheckVersionStep(context: context);

  @override
  Future<void> run() async {
    final result = await runCheckVersion(
      absTargetPath: context.absTargetPath,
      fs: context.fs,
    );
    if (result.skipped) {
      stdout.writeln(
        '==> [${context.displayPath}] No gh_tools entry found in .pre-commit-config.yaml. Skipping version check.',
      );
      return;
    }

    if (result.modified) {
      throw StepFailedException(
        message:
            'Alert: Updated .pre-commit-config.yaml rev from ${result.previousVersion} to ${result.latestVersion}. Please stage .pre-commit-config.yaml and re-run prek.',
      );
    }

    stdout.writeln(
      '==> [${context.displayPath}] .pre-commit-config.yaml rev (${result.latestVersion}) is up to date.',
    );
  }
}
