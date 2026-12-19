// ignore_for_file: prefer_single_quotes

import 'package:embed_annotation/embed_annotation.dart';
import 'package:file/file.dart';
import 'package:gh_tools/src/util/pubspec.dart';

part 'templates.g.dart';

/// Embedded `.pre-commit-config.yaml` template for a single-package repository.
@EmbedStr('/assets/pre-commit/single_package.yaml')
const kPreCommitSinglePackageTemplate = _$kPreCommitSinglePackageTemplate;

/// Embedded `.pre-commit-config.yaml` template for a workspace repository.
@EmbedStr('/assets/pre-commit/workspace.yaml')
const kPreCommitWorkspaceTemplate = _$kPreCommitWorkspaceTemplate;

/// Embedded `.github/workflows/pull_request.yaml` template for a single-package
/// repository.
@EmbedStr('/assets/github/pull_request/single_package.yaml')
const kGithubPullRequestSinglePackageTemplate =
    _$kGithubPullRequestSinglePackageTemplate;

/// Embedded `.github/workflows/pull_request.yaml` template for a workspace
/// repository.
@EmbedStr('/assets/github/pull_request/workspace.yaml')
const kGithubPullRequestWorkspaceTemplate =
    _$kGithubPullRequestWorkspaceTemplate;

/// Embedded `.github/workflows/publish.yaml` template for a single-package
/// repository.
@EmbedStr('/assets/github/publish/single_package.yaml')
const kGithubPublishSinglePackageTemplate =
    _$kGithubPublishSinglePackageTemplate;

/// Embedded `.github/workflows/publish.yaml` template for a workspace
/// repository.
@EmbedStr('/assets/github/publish/workspace.yaml')
const kGithubPublishWorkspaceTemplate = _$kGithubPublishWorkspaceTemplate;

/// Renders [template] by replacing `{{version}}` with [version] and expanding
/// any YAML block containing `{{package}}` once per entry in [packages].
String renderTemplate(
  String template, {
  List<String> packages = const [],
  String? version,
}) {
  var content = template;
  if (version != null) {
    content = content.replaceAll('{{version}}', version);
  }

  if (!content.contains('{{package}}')) {
    return content;
  }

  final hasTrailingNewline = content.endsWith('\n');
  final lines = content.split(RegExp(r'\r?\n'));
  if (hasTrailingNewline && lines.isNotEmpty && lines.last.isEmpty) {
    lines.removeLast();
  }

  final outLines = <String>[];

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (!line.contains('{{package}}')) {
      outLines.add(line);
      continue;
    }

    final lineIndent = _lineIndent(line);
    var blockIndent = lineIndent;
    final block = <String>[];

    if (outLines.isNotEmpty) {
      final prev = outLines.last;
      final prevTrimmed = prev.trimLeft();
      final prevIndent = prev.length - prevTrimmed.length;
      if (prevIndent < lineIndent && prevTrimmed.startsWith('- ')) {
        outLines.removeLast();
        block.add(prev);
        blockIndent = prevIndent;
      }
    }

    block.add(line);

    var j = i + 1;
    while (j < lines.length) {
      final next = lines[j];
      if (next.trim().isEmpty) {
        break;
      }
      final nextIndent = _lineIndent(next);
      if (nextIndent <= blockIndent) {
        break;
      }
      block.add(next);
      j++;
    }
    i = j - 1;

    for (final pkg in packages) {
      for (final blockLine in block) {
        outLines.add(blockLine.replaceAll('{{package}}', pkg));
      }
    }
  }

  final result = outLines.join('\n');
  return hasTrailingNewline ? '$result\n' : result;
}

/// Discovers sorted, non-hidden package directory names under `packages/`.
List<String> discoverWorkspacePackages({
  required String absTargetPath,
  required FileSystem fs,
}) {
  final packagesDir = fs.directory('$absTargetPath/packages');
  if (!packagesDir.existsSync()) {
    return const [];
  }

  return packagesDir
      .listSync()
      .whereType<Directory>()
      .map((d) => fs.path.basename(d.path))
      .where((name) => !name.startsWith('.'))
      .toList()
    ..sort();
}

/// Writes `.pre-commit-config.yaml` and missing GitHub workflow files
/// (`pull_request.yaml` and `publish.yaml`) using the embedded templates.
void installConfigAndWorkflows({
  required String absTargetPath,
  required FileSystem fs,
  String? version,
}) {
  final resolvedVersion = version ?? kPubspec.version;
  final packagesDir = fs.directory('$absTargetPath/packages');
  final isWorkspace = packagesDir.existsSync();
  final packages = isWorkspace
      ? discoverWorkspacePackages(absTargetPath: absTargetPath, fs: fs)
      : const <String>[];

  final preCommitTemplate = isWorkspace
      ? kPreCommitWorkspaceTemplate
      : kPreCommitSinglePackageTemplate;
  final preCommitFile = fs.file('$absTargetPath/.pre-commit-config.yaml');
  if (!preCommitFile.existsSync()) {
    preCommitFile.createSync(recursive: true);
  }
  preCommitFile.writeAsStringSync(
    renderTemplate(
      preCommitTemplate,
      packages: packages,
      version: resolvedVersion,
    ),
  );

  final workflowsDir = fs.directory('$absTargetPath/.github/workflows');
  final pullRequestFile = workflowsDir.childFile('pull_request.yaml');
  if (!pullRequestFile.existsSync()) {
    pullRequestFile.createSync(recursive: true);
    final template = isWorkspace
        ? kGithubPullRequestWorkspaceTemplate
        : kGithubPullRequestSinglePackageTemplate;
    pullRequestFile.writeAsStringSync(
      renderTemplate(template, packages: packages, version: resolvedVersion),
    );
  }

  final publishFile = workflowsDir.childFile('publish.yaml');
  if (!publishFile.existsSync()) {
    publishFile.createSync(recursive: true);
    final template = isWorkspace
        ? kGithubPublishWorkspaceTemplate
        : kGithubPublishSinglePackageTemplate;
    publishFile.writeAsStringSync(
      renderTemplate(template, packages: packages, version: resolvedVersion),
    );
  }
}

/// Extracts the YAML block containing `{{package}}` from [template] and renders
/// it for [packageName], returning `null` if no `{{package}}` block exists.
String? renderPackageTemplateBlock(String template, String packageName) {
  final lines = template.split(RegExp(r'\r?\n'));
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (!line.contains('{{package}}')) {
      continue;
    }

    final lineIndent = _lineIndent(line);
    var blockIndent = lineIndent;
    final block = <String>[];

    if (i > 0) {
      final prev = lines[i - 1];
      final prevTrimmed = prev.trimLeft();
      final prevIndent = prev.length - prevTrimmed.length;
      if (prevIndent < lineIndent && prevTrimmed.startsWith('- ')) {
        block.add(prev);
        blockIndent = prevIndent;
      }
    }

    block.add(line);

    var j = i + 1;
    while (j < lines.length) {
      final next = lines[j];
      if (next.trim().isEmpty) {
        break;
      }
      final nextIndent = _lineIndent(next);
      if (nextIndent <= blockIndent) {
        break;
      }
      block.add(next);
      j++;
    }

    final minIndent = block
        .where((l) => l.trim().isNotEmpty)
        .map(_lineIndent)
        .reduce((a, b) => a < b ? a : b);

    return block
        .map(
          (l) => (l.length >= minIndent ? l.substring(minIndent) : l.trimLeft())
              .replaceAll('{{package}}', packageName),
        )
        .join('\n');
  }

  return null;
}

int _lineIndent(String line) => line.length - line.trimLeft().length;
