import 'package:file/memory.dart';
import 'package:gh_tools/gh_tools.dart';
import 'package:test/test.dart';
import 'package:yaon/yaon.dart';

void main() {
  group('renderTemplate', () {
    test('renders single-package pre-commit template with version', () {
      final rendered = renderTemplate(
        kPreCommitSinglePackageTemplate,
        version: '1.2.3',
      );
      expect(rendered, contains('- id: check-version'));
      expect(rendered, contains('rev: v1.2.3'));
      expect(rendered, isNot(contains('{{version}}')));
      final parsed = yaon.parse(rendered);
      expect(parsed, isA<Map>());
    });

    test('expands {{package}} blocks in workspace pre-commit template', () {
      final rendered = renderTemplate(
        kPreCommitWorkspaceTemplate,
        packages: ['alpha', 'beta'],
        version: '1.2.3',
      );
      expect(rendered, contains('- id: check-version'));
      expect(rendered, contains('rev: v1.2.3'));
      expect(rendered, isNot(contains('{{package}}')));
      expect(
        rendered,
        contains(
          '      - id: monorepo\n'
          '        name: monorepo\n'
          '        priority: 1\n'
          '      - id: check-version\n'
          '        priority: 1\n'
          '      - id: all\n'
          '        name: alpha\n'
          '        args: ["--path=packages/alpha"]\n'
          '        files: ^packages/alpha/\n'
          '        priority: 2\n'
          '      - id: all\n'
          '        name: beta\n'
          '        args: ["--path=packages/beta"]\n'
          '        files: ^packages/beta/\n'
          '        priority: 2',
        ),
      );
      final parsed = yaon.parse(rendered);
      expect(parsed, isA<Map>());
    });

    test('expands {{package}} blocks in workspace workflow templates', () {
      for (final template in [
        kGithubPullRequestWorkspaceTemplate,
        kGithubPublishWorkspaceTemplate,
      ]) {
        final rendered = renderTemplate(template, packages: ['alpha', 'beta']);
        expect(rendered, isNot(contains('{{package}}')));
        expect(
          rendered,
          contains(
            '    alpha:\n'
            '      paths: [packages/alpha/**]\n'
            '    beta:\n'
            '      paths: [packages/beta/**]',
          ),
        );
        final parsed = yaon.parse(rendered);
        expect(parsed, isA<Map>());
      }
    });

    test('parses single-package workflow templates as valid YAML', () {
      expect(yaon.parse(kGithubPullRequestSinglePackageTemplate), isA<Map>());
      expect(yaon.parse(kGithubPublishSinglePackageTemplate), isA<Map>());
    });
  });

  group('installConfigAndWorkflows', () {
    late MemoryFileSystem fs;
    const root = '/repo';

    setUp(() {
      fs = MemoryFileSystem();
      fs.directory(root).createSync(recursive: true);
    });

    test('creates single-package pre-commit config and workflows', () {
      installConfigAndWorkflows(absTargetPath: root, fs: fs, version: '2.0.0');

      final preCommit = fs
          .file('$root/.pre-commit-config.yaml')
          .readAsStringSync();
      expect(preCommit, contains('rev: v2.0.0'));
      expect(preCommit, contains('- id: pub-get'));
      expect(preCommit, isNot(contains('- id: monorepo')));

      final prWorkflow = fs
          .file('$root/.github/workflows/pull_request.yaml')
          .readAsStringSync();
      expect(prWorkflow, contains('scan_pubspec'));
      expect(
        prWorkflow,
        contains("if: steps.pubspec.outputs.PUBSPEC_FLUTTER_SDK == 'true'"),
      );
      expect(
        prWorkflow,
        contains("if: steps.pubspec.outputs.PUBSPEC_FLUTTER_SDK != 'true'"),
      );
      expect(prWorkflow, contains('dart_pre_commit --step=branch-version'));
      expect(prWorkflow, contains('dart_pre_commit --step=publish-dry-run'));

      final publishWorkflow = fs
          .file('$root/.github/workflows/publish.yaml')
          .readAsStringSync();
      expect(publishWorkflow, contains('scan_pubspec'));
      expect(
        publishWorkflow,
        contains('dart_pre_commit --step=publish-dry-run'),
      );
      expect(publishWorkflow, contains('pubspec_tag'));
      expect(publishWorkflow, isNot(contains('branch-version')));
    });

    test('PublishDryRunStep is registered under publish-dry-run', () {
      final context = PreCommitStepContext(
        absTargetPath: root,
        displayPath: '.',
        fs: fs,
        relPrefix: '',
      );
      final step = PreCommitStep.create(
        PreCommitStepType.fromKey('publish-dry-run'),
        context: context,
      );
      expect(step, isA<PublishDryRunStep>());
    });

    test('TestStep selects flutter or dart based on pubspec dependencies', () {
      final context = PreCommitStepContext(
        absTargetPath: root,
        displayPath: '.',
        fs: fs,
        relPrefix: '',
      );
      final testStep = TestStep(context: context);
      final integrationStep = IntegrationTestStep(context: context);

      const flutterPubspec = {
        'name': 'my_flutter_app',
        'dependencies': {
          'flutter': {'sdk': 'flutter'},
        },
      };
      const dartPubspec = {
        'name': 'my_dart_pkg',
        'dependencies': {'args': '^2.7.0'},
      };

      expect(testStep.testExecutable(flutterPubspec), equals('flutter'));
      expect(testStep.testExecutable(dartPubspec), equals('dart'));
      expect(integrationStep.testExecutable(flutterPubspec), equals('flutter'));
      expect(integrationStep.testExecutable(dartPubspec), equals('dart'));
    });

    test('creates workspace config and workflows in sync with monorepo', () {
      fs.directory('$root/packages/pkg_b').createSync(recursive: true);
      fs.directory('$root/packages/pkg_a').createSync(recursive: true);

      installConfigAndWorkflows(absTargetPath: root, fs: fs, version: '2.0.0');

      final preCommit = fs
          .file('$root/.pre-commit-config.yaml')
          .readAsStringSync();
      expect(preCommit, contains('name: pkg_a'));
      expect(preCommit, contains('name: pkg_b'));

      final prWorkflow = fs
          .file('$root/.github/workflows/pull_request.yaml')
          .readAsStringSync();
      expect(prWorkflow, contains('paths: [packages/pkg_a/**]'));
      expect(prWorkflow, contains('paths: [packages/pkg_b/**]'));

      final publishWorkflow = fs
          .file('$root/.github/workflows/publish.yaml')
          .readAsStringSync();
      expect(publishWorkflow, contains('paths: [packages/pkg_a/**]'));
      expect(publishWorkflow, contains('paths: [packages/pkg_b/**]'));

      // Generated files should already be in sync with monorepo check.
      final checkResult = runMonorepoCheck(absTargetPath: root, fs: fs);
      expect(checkResult.skipped, isFalse);
      expect(checkResult.modifiedFiles, isEmpty);
    });

    test('does not overwrite existing workflow files', () {
      fs.directory('$root/.github/workflows').createSync(recursive: true);
      fs
          .file('$root/.github/workflows/pull_request.yaml')
          .writeAsStringSync('custom: pr\n');
      fs
          .file('$root/.github/workflows/publish.yaml')
          .writeAsStringSync('custom: publish\n');

      installConfigAndWorkflows(absTargetPath: root, fs: fs, version: '2.0.0');

      expect(
        fs.file('$root/.github/workflows/pull_request.yaml').readAsStringSync(),
        equals('custom: pr\n'),
      );
      expect(
        fs.file('$root/.github/workflows/publish.yaml').readAsStringSync(),
        equals('custom: publish\n'),
      );
    });
  });
}
