// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'templates.dart';

// **************************************************************************
// StrEmbeddingGenerator
// **************************************************************************

const _$kPreCommitSinglePackageTemplate = r'''
repos:
  - repo: https://github.com/islandlifetechnologies/gh_tools
    rev: v{{version}}
    hooks:
      - id: check-version
        priority: 1
      - id: pub-get
        priority: 1
      - id: build-runner
        priority: 1
      - id: format
        priority: 2
      - id: analyze
        priority: 2
      - id: test
        priority: 2
      - id: integration-test
        priority: 2
      - id: changelog-version
        priority: 2
      - id: branch-version
        priority: 2

''';

const _$kPreCommitWorkspaceTemplate = r'''
repos:
  - repo: https://github.com/islandlifetechnologies/gh_tools
    rev: v{{version}}
    hooks:
      - id: monorepo
        name: monorepo
        priority: 1
      - id: check-version
        priority: 1
      - id: all
        name: {{package}}
        args: ["--path=packages/{{package}}"]
        files: ^packages/{{package}}/
        priority: 2

''';

const _$kGithubPullRequestSinglePackageTemplate = r'''
name: Pull Request Checker

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

on:
  workflow_dispatch:
  pull_request:
    branches: [main]

jobs:
  build:
    runs-on: ubuntu-latest

    steps:
      - uses: actions/checkout@v7
        with:
          fetch-depth: 0

      - uses: islandlifetechnologies/gh_tools@v1

      - name: Scan Pubspec
        id: pubspec
        shell: bash
        run: scan_pubspec

      - name: Setup Flutter SDK
        if: steps.pubspec.outputs.PUBSPEC_FLUTTER_SDK == 'true'
        uses: flutter-actions/setup-flutter@v5

      - name: Setup Dart SDK
        if: steps.pubspec.outputs.PUBSPEC_FLUTTER_SDK != 'true'
        uses: dart-lang/setup-dart@v1

      - name: Validate
        shell: bash
        run: |
          set -e

          dart_pre_commit --step=pub-get
          dart_pre_commit --step=build-runner
          dart_pre_commit --step=format-fail
          dart_pre_commit --step=analyze
          dart_pre_commit --step=test
          dart_pre_commit --step=integration-test
          dart_pre_commit --step=changelog-version
          dart_pre_commit --step=branch-version
          dart_pre_commit --step=publish-dry-run

''';

const _$kGithubPullRequestWorkspaceTemplate = r'''
name: Pull Request Checker

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

on:
  workflow_dispatch:
  pull_request:
    branches: [main]

env:
  filters: |
    {{package}}:
      paths: [packages/{{package}}/**]

jobs:
  detect_changes:
    name: "Detect Changes"
    runs-on: ubuntu-latest
    outputs:
      CHANGES: ${{ steps.detect_changes.outputs.CHANGES }}
      CHANGES_ARRAY: ${{ steps.detect_changes.outputs.CHANGES_ARRAY }}
    steps:
      - name: Checkout Code Base
        uses: actions/checkout@v7

      - uses: islandlifetechnologies/gh_tools@v1

      - name: Look for Changes
        id: detect_changes
        shell: bash
        run: |
          detect_changes \
            --filters "${{ env.filters }}" \
            --token "${{ secrets.GITHUB_TOKEN }}"

  validate:
    needs:
      - detect_changes
    if: ${{ needs.detect_changes.outputs.CHANGES_ARRAY != '[]' && needs.detect_changes.outputs.CHANGES_ARRAY != '' }}
    strategy:
      fail-fast: false
      matrix:
        package: ${{ fromJSON(needs.detect_changes.outputs.CHANGES_ARRAY) }}
    name: "Validate ${{ matrix.package }}"
    runs-on: ubuntu-latest
    steps:
      - name: Checkout Code Base
        uses: actions/checkout@v7
        with:
          fetch-depth: 0

      - uses: islandlifetechnologies/gh_tools@v1

      - name: Scan Pubspec
        id: pubspec
        shell: bash
        run: scan_pubspec --pubspec "packages/${{ matrix.package }}/pubspec.yaml"

      - name: Setup Flutter SDK
        if: steps.pubspec.outputs.PUBSPEC_FLUTTER_SDK == 'true'
        uses: flutter-actions/setup-flutter@v5

      - name: Setup Dart SDK
        if: steps.pubspec.outputs.PUBSPEC_FLUTTER_SDK != 'true'
        uses: dart-lang/setup-dart@v1

      - name: Validate ${{ matrix.package }}
        shell: bash
        run: |
          set -e

          dart_pre_commit --step=pub-get --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=build-runner --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=format-fail --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=analyze --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=test --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=integration-test --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=changelog-version --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=branch-version --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=publish-dry-run --path="packages/${{ matrix.package }}"

''';

const _$kGithubPublishSinglePackageTemplate = r'''
name: Tag & Publish

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

on:
  workflow_dispatch:
  push:
    branches: [main]
    paths:
      - .github/workflows/publish.yaml
      - pubspec.yaml

permissions:
  contents: write

jobs:
  build:
    runs-on: ubuntu-latest

    steps:
      - uses: actions/checkout@v7

      - uses: islandlifetechnologies/gh_tools@v1

      - name: Scan Pubspec
        id: pubspec
        shell: bash
        run: scan_pubspec

      - name: Setup Flutter SDK
        if: steps.pubspec.outputs.PUBSPEC_FLUTTER_SDK == 'true'
        uses: flutter-actions/setup-flutter@v5

      - name: Setup Dart SDK
        if: steps.pubspec.outputs.PUBSPEC_FLUTTER_SDK != 'true'
        uses: dart-lang/setup-dart@v1

      - name: Validate
        shell: bash
        run: |
          set -e

          dart_pre_commit --step=pub-get
          dart_pre_commit --step=build-runner
          dart_pre_commit --step=format-fail
          dart_pre_commit --step=analyze
          dart_pre_commit --step=test
          dart_pre_commit --step=integration-test
          dart_pre_commit --step=changelog-version
          dart_pre_commit --step=publish-dry-run

      - name: Create Tag
        shell: bash
        run: |
          set -e

          pubspec_tag --token "${{ secrets.GITHUB_TOKEN }}"

      - name: Publish
        shell: bash
        run: |
          set -e

          set +e
          mkdir ~/.config
          mkdir ~/.config/dart

          set -e
          printf '${{ secrets.PUB_CREDENTIALS }}' > ~/.config/dart/pub-credentials.json

          dart pub publish --force

''';

const _$kGithubPublishWorkspaceTemplate = r'''
name: Tag & Publish

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

on:
  workflow_dispatch:
  push:
    branches: [main]
    paths:
      - .github/workflows/publish.yaml
      - packages/**/pubspec.yaml

permissions:
  contents: write

env:
  filters: |
    {{package}}:
      paths: [packages/{{package}}/**]

jobs:
  detect_changes:
    name: "Detect Changes"
    runs-on: ubuntu-latest
    outputs:
      CHANGES: ${{ steps.detect_changes.outputs.CHANGES }}
      CHANGES_ARRAY: ${{ steps.detect_changes.outputs.CHANGES_ARRAY }}
    steps:
      - name: Checkout Code Base
        uses: actions/checkout@v7

      - uses: islandlifetechnologies/gh_tools@v1

      - name: Look for Changes
        id: detect_changes
        shell: bash
        run: |
          detect_changes \
            --filters "${{ env.filters }}" \
            --token "${{ secrets.GITHUB_TOKEN }}"

  publish:
    needs:
      - detect_changes
    if: ${{ needs.detect_changes.outputs.CHANGES_ARRAY != '[]' && needs.detect_changes.outputs.CHANGES_ARRAY != '' }}
    strategy:
      fail-fast: false
      matrix:
        package: ${{ fromJSON(needs.detect_changes.outputs.CHANGES_ARRAY) }}
    name: "Tag & Publish ${{ matrix.package }}"
    runs-on: ubuntu-latest
    steps:
      - name: Checkout Code Base
        uses: actions/checkout@v7

      - uses: islandlifetechnologies/gh_tools@v1

      - name: Scan Pubspec
        id: pubspec
        shell: bash
        run: scan_pubspec --pubspec "packages/${{ matrix.package }}/pubspec.yaml"

      - name: Setup Flutter SDK
        if: steps.pubspec.outputs.PUBSPEC_FLUTTER_SDK == 'true'
        uses: flutter-actions/setup-flutter@v5

      - name: Setup Dart SDK
        if: steps.pubspec.outputs.PUBSPEC_FLUTTER_SDK != 'true'
        uses: dart-lang/setup-dart@v1

      - name: Validate ${{ matrix.package }}
        shell: bash
        run: |
          set -e

          dart_pre_commit --step=pub-get --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=build-runner --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=format-fail --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=analyze --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=test --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=integration-test --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=changelog-version --path="packages/${{ matrix.package }}"
          dart_pre_commit --step=publish-dry-run --path="packages/${{ matrix.package }}"

      - name: Create Tag
        shell: bash
        run: |
          set -e

          pubspec_tag \
            --path "packages/${{ matrix.package }}" \
            --prefix "${{ matrix.package }}-v" \
            --token "${{ secrets.GITHUB_TOKEN }}"

      - name: Publish
        shell: bash
        working-directory: packages/${{ matrix.package }}
        run: |
          set -e

          set +e
          mkdir ~/.config
          mkdir ~/.config/dart

          set -e
          printf '${{ secrets.PUB_CREDENTIALS }}' > ~/.config/dart/pub-credentials.json

          dart pub publish --force

''';
