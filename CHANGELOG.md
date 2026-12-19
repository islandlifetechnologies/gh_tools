## 1.2.2

- Fixed `publish` job step order in workspace `publish.yaml` template so `actions/checkout@v7` runs before `islandlifetechnologies/gh_tools@v1`.

## 1.2.1+1

- Checked in generated files

## 1.2.0+2

- Support `dart_pre_commit install` as a shorthand for `dart_pre_commit --step install`.
- Embedded `.pre-commit-config.yaml` and GitHub Actions (`pull_request.yaml`, `publish.yaml`) templates for both single-package and workspace repositories.
- Updated `install` to generate `.pre-commit-config.yaml` and missing GitHub workflow files from the embedded templates.
- Added `check-version` step to verify `.pre-commit-config.yaml` `rev` against the latest `gh_tools` tag, update it if outdated, and fail when modified; added as a default global hook in the pre-commit templates.
- Added `publish-dry-run` step (`dart pub publish --dry-run`) and included it as the final validation step in the GitHub workflow templates.
- Updated `monorepo` to add/remove packages using the embedded template blocks while preserving custom hooks, repos, filters, and workflow jobs/steps, and scoped workspace pre-commit hooks with `files: ^packages/<package>/`.
- Updated GitHub workflow templates to run `scan_pubspec` and conditionally set up the Flutter or Dart SDK based on `PUBSPEC_FLUTTER_SDK`.
- Refactored `dart_pre_commit` steps into individual classes under `lib/src/pre_commit/step/`.

## 1.1.8

- Switched `dry-run` from a true/false option to a simple flag.

## 1.1.7

- Found more binaries that needed excluded and excluded them.

## 1.1.6

- Added `outbin` to ignore to greatly reduce package size.

## 1.1.5

- Added monorepo step.
- Deprecated scan-packages step.

## 1.1.4

- Updated to set priority so prek can run things in parallel

## 1.1.3

- Switched from `pre-commit` to `prek`

## 1.1.2

- Switched to using `ilt_lints` v2.0.0.

## 1.1.1

- Added exclude for pubspec.g.dart in analysis_options.yaml.

## 1.1.0

- Added `dart_pre_commit` which installs pre-commit hooks for Dart projects.

## 1.0.0

- Initial Release
