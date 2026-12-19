import 'dart:io';

import 'package:args/args.dart';
import 'package:file/local.dart';
import 'package:gh_tools/gh_tools.dart';

Future<void> main(List<String> args) async {
  final stepHelp = PreCommitStepType.allowedHelp;
  final parser = ArgParser()
    ..addOption(
      'path',
      abbr: 'p',
      defaultsTo: '.',
      help: 'The path to the project to run the steps against.',
    )
    ..addOption(
      'step',
      abbr: 's',
      allowed: stepHelp.keys,
      allowedHelp: stepHelp,
      defaultsTo: PreCommitStepType.all.key,
      help: 'The pre-commit step to execute.',
    );

  final parsed = ArgUtil(name: 'dart_pre_commit', parser: parser).parse(args);
  var stepKey = parsed['step'] as String;
  var targetPath = parsed['path'] as String;

  const fs = LocalFileSystem();
  final rest = List<String>.from(parsed.parsed.rest);

  if (!parsed.parsed.wasParsed('step') &&
      rest.isNotEmpty &&
      rest.first == PreCommitStepType.install.key) {
    stepKey = rest.removeAt(0);
  }

  if (!parsed.parsed.wasParsed('path') && rest.isNotEmpty) {
    final first = rest.first;
    if (fs.directory(first).existsSync()) {
      targetPath = rest.removeAt(0);
    }
  }

  final targetDir = fs.directory(targetPath);
  if (!targetDir.existsSync()) {
    stderr.writeln(
      "Error: Target path '$targetPath' does not exist or is not a directory.",
    );
    exit(1);
  }

  final absTargetPath = targetDir.resolveSymbolicLinksSync();
  final relPrefixResult = await Process.run(
    'git',
    ['rev-parse', '--show-prefix'],
    runInShell: Platform.isWindows,
    workingDirectory: absTargetPath,
  );
  if (relPrefixResult.exitCode != 0) {
    stderr.writeln(
      'Error: Failed to determine git prefix: ${relPrefixResult.stderr}',
    );
    exit(1);
  }

  final relPrefix = (relPrefixResult.stdout as String).trim();
  final displayPath = relPrefix.isEmpty
      ? '.'
      : relPrefix.replaceAll(RegExp(r'/+$'), '');

  try {
    final stepType = PreCommitStepType.fromKey(stepKey);
    final context = PreCommitStepContext(
      absTargetPath: absTargetPath,
      displayPath: displayPath,
      fs: fs,
      relPrefix: relPrefix,
    );
    await PreCommitStep.create(stepType, context: context).run();
    exit(0);
  } on StepFailedException catch (e) {
    if (e.message != null) {
      stderr.writeln(e.message);
    }
    exit(e.exitCode);
  } catch (e, stack) {
    stderr.writeln('Error: $e');
    stderr.writeln(stack);
    exit(1);
  }
}
