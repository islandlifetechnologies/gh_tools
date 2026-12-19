import 'package:file/memory.dart';
import 'package:gh_tools/gh_tools.dart';
import 'package:test/test.dart';

void main() {
  group('runCheckVersion', () {
    late MemoryFileSystem fs;
    const root = '/repo';

    setUp(() {
      fs = MemoryFileSystem();
      fs.directory(root).createSync(recursive: true);
    });

    test('skips when .pre-commit-config.yaml does not exist', () async {
      final result = await runCheckVersion(
        absTargetPath: root,
        fs: fs,
        getLatestTag: (_) async => 'v1.2.0',
      );
      expect(result.skipped, isTrue);
      expect(result.modified, isFalse);
    });

    test('passes without modifying when rev matches latest tag', () async {
      const original = '''
repos:
  - repo: https://github.com/islandlifetechnologies/gh_tools
    rev: v1.2.0
    hooks:
      - id: check-version
        priority: 1
''';
      fs.file('$root/.pre-commit-config.yaml').writeAsStringSync(original);

      final result = await runCheckVersion(
        absTargetPath: root,
        fs: fs,
        getLatestTag: (_) async => 'v1.2.0',
      );
      expect(result.skipped, isFalse);
      expect(result.modified, isFalse);
      expect(
        fs.file('$root/.pre-commit-config.yaml').readAsStringSync(),
        equals(original),
      );
    });

    test(
      'updates rev and preserves custom steps and comments when outdated',
      () async {
        const original = '''
# Keep this header comment
repos:
  - repo: https://github.com/islandlifetechnologies/gh_tools
    rev: v1.1.0 # inline comment
    hooks:
      - id: check-version
        priority: 1
      - id: custom-hook
        name: Custom Hook
        entry: dart run tool/custom.dart
  - repo: local
    hooks:
      - id: my-local-step
        name: My Local Step
        entry: ./scripts/check.sh
        language: system
''';
        fs.file('$root/.pre-commit-config.yaml').writeAsStringSync(original);

        final result = await runCheckVersion(
          absTargetPath: root,
          fs: fs,
          getLatestTag: (_) async => 'v1.2.0',
        );
        expect(result.skipped, isFalse);
        expect(result.modified, isTrue);
        expect(result.previousVersion, equals('v1.1.0'));
        expect(result.latestVersion, equals('v1.2.0'));

        final updated = fs
            .file('$root/.pre-commit-config.yaml')
            .readAsStringSync();
        expect(updated, contains('# Keep this header comment'));
        expect(updated, contains('rev: v1.2.0 # inline comment'));
        expect(updated, contains('- id: custom-hook'));
        expect(updated, contains('- repo: local'));
        expect(updated, contains('- id: my-local-step'));
      },
    );
  });
}
