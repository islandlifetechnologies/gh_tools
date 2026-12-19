import 'dart:async';

import 'package:args/args.dart';
import 'package:gh_tools/gh_tools.dart';
import 'package:test/test.dart';

void main() {
  group('ArgUtil', () {
    test('parses options normally', () {
      final parser = ArgParser()..addOption('name', abbr: 'n');

      final cliParser = ArgUtil(parser: parser);
      final results = cliParser.parse(['--name', 'foo']);

      expect(results['name'], 'foo');
      expect(results['help'], isFalse);
      expect(results['version'], isFalse);
    });

    test('intercepts --help with allowExit: false', () {
      final parser = ArgParser();
      final cliParser = ArgUtil(parser: parser);

      expect(
        () => cliParser.parse(['--help'], allowExit: false),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('intercepts -h with allowExit: false', () {
      final parser = ArgParser();
      final cliParser = ArgUtil(parser: parser);

      expect(
        () => cliParser.parse(['-h'], allowExit: false),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('intercepts -v / --version with allowExit: false', () {
      final parser = ArgParser();
      final cliParser = ArgUtil(parser: parser);

      expect(
        () => cliParser.parse(['-v'], allowExit: false),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('emits provided tool name on --help and --version', () {
      final printed = <String>[];
      final parser = ArgParser();
      final cliParser = ArgUtil(name: 'my_tool', parser: parser);

      runZoned(
        () {
          expect(
            () => cliParser.parse(['--version'], allowExit: false),
            throwsA(isA<UnsupportedError>()),
          );
        },
        zoneSpecification: ZoneSpecification(
          print: (_, _, _, line) => printed.add(line),
        ),
      );

      expect(printed, hasLength(1));
      expect(printed.first, startsWith('my_tool '));
    });
  });
}
