# Contributing to DMUnLoader

Thank you for helping. This guide says how to build and test the package and its example
app, what a test must do, and how to propose a change. [ENGINEERING.md](ENGINEERING.md) has the
compatibility and release policy, and what the package is made of.

## Build and test

You need Xcode 26.0 or later (Swift 6.2) and an iOS simulator. The package's tests run on a
simulator:

```bash
xcodebuild test -scheme DMUnLoader -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.5' -skipPackagePluginValidation -enableCodeCoverage YES
```

CI runs them on iOS 26.5, 26.2 and 18.6. The package declares iOS 18.0 as its oldest supported
version; the oldest runtime that a test runs on is iOS 18.6.

`Scripts/prepare-simulator.sh "<device type name>" <version>` boots the simulator that a CI job
uses, creates its device when the image has none, and prints the udid. It is one of the scripts
that DMDevKit provides (see "The tools"). A job with other work to do starts the boot in its first
step with `--start <folder> "<device type name>" <version>`, which returns at once, and reads the
udid in the step that needs it with `--wait <folder> --timeout <seconds>`; the CI workflow does so.

`Scripts/launch-example.sh --udid <udid> [--screenshot <file.png>] [-- <example arguments>]` builds the
example, starts it on that simulator and, with `--screenshot`, saves a picture once the screen stands
still (see "The example app" for the arguments).

## The checks

The checks are scripts in `Scripts/`, and CI runs them as you do, except
`check-example-project.sh`, which needs XcodeGen, and `check-wrappers.sh`, which CI replaces by the
command it forwards to, `swift run --quiet --package-path Tools devkit check-wrappers`, so that a
fault of the script cannot turn the check into another one. Two checks have no script here and run
straight from DMDevKit: `ci-changes --check-workflow` and `check-cli-docs`, described below the
table.

| Script | What it checks |
|---|---|
| `Scripts/lint.sh` | SwiftLint, at the version pinned in `.swiftlint.yml`. The first run fetches that version into `.build/tools` and checks its checksum; runs at once on one checkout do not disturb each other. `--analyze <xcodebuild log>` also runs the analyzer rules, which CI does on the log of a build of the library |
| `Scripts/check-lint-contract.sh` | that the lint rules fire where they should: it lints the fixtures of `Fixtures/Lint` where their folder says (the root as files of the library, `Domain/`, `Presentation/` and `Adapters/` as files of that folder, `Outside/` outside the library) and compares the diagnostics of the rules named in `devkit.conf` with the ones each line expects |
| `Scripts/check-lint-tool.sh` | that the helper which fetches SwiftLint (DMDevKit's `swiftlint-tool.sh`) is safe to run twice at once: with a fake archive and shims for `unzip`, `curl` and `mv` it checks that the tool stays whole while another run unpacks and is replaced by a rename, that two first-time runs both succeed, that a wrong checksum never reaches the unpack, and that a failed download or unpack leaves no part file and no unpack folder behind |
| `Scripts/check-wrappers.sh` | that the eleven scripts which `WRAPPERS` in `devkit.conf` lists forward to `devkit` faithfully (`lint`, `check-lint-contract`, `check-lint-tool`, `prepare-simulator`, `launch-example`, `check-api`, `check-release`, `export-coverage`, `count-tests`, `check-warnings` and this one): `devkit check-wrappers` copies each into a scratch repository whose path holds a space and, with a shim in place of `swift`, checks the command and the arguments that reach `devkit`, the directory, the exit status and both standard streams, that the script ends in an `exec`, that `DEVELOPER_DIR` and standard input reach `swift` as the caller had them, that the first line is `#!/bin/bash`, and that each script works from any directory. Without `WRAPPERS` it ends with status 2 |
| `Scripts/check-api.sh` | the public interface against `Fixtures/API/public-interface.txt`; `--self-test` runs the cases of its normalisation, which DMDevKit carries; `--since <ref>` prints, without a compiler, the lines the baseline lost, changed or gained since a git ref such as a release tag. A deliberate change of the public API runs it with `--update` and commits the new baseline in the same commit; the message of a failed comparison names `devkit check-api --update`, which is this script |
| `Scripts/check-manifest.sh` | the manifest, installation by version, the consumer fixture, and every Swift block of `README.md`, of the documentation catalog and of `Documentation/Migration-2.0.md`, each on its own, in Swift 6 and Swift 5 mode: a manifest block is evaluated, every other block compiled. A warning in a compiled block fails it too; a manifest block is only evaluated, so a warning in it is not checked. Installation by version is the manifest block of `README.md`, pointed at a tagged copy and built for the iOS simulator on a cache of its own; its `Package.resolved` must hold this package, DMAction, DMCore and DMVariableBlurView and nothing else, so a library that only the tests use is not fetched for a consumer. `--self-test` runs the cases of the readers of the README and of `Package.resolved` |
| `Scripts/coverage-gate.sh <result bundle>` | the line coverage of the library against its floor |
| `Scripts/check-release.sh <version>` | that the newest heading of the changelog is that version with a real release date and has notes under it; it also takes the previous release from the tags (the highest release tag below the version that the commit reaches) and refuses a changelog whose heading below the newest does not name it, is not lower than the version or skips a reachable tag; it compares the release with it and refuses a version that keeps its major version after a removed or changed line of the interface, or after a breaking-changes heading in the notes (a heading of any level, or a bold line, whose first word is "breaking"); it refuses a release whose previous release is not an ancestor of the commit, and, when the newest heading is for the version, stops with exit 2 in a shallow clone. Under GitHub Actions the reminder for added lines is also a warning annotation. `--notes` prints the notes; `--self-test` runs these decisions on scratch repositories, and the API check runs it |
| `Scripts/export-coverage.sh <result bundle> <target> <output>` | not a check: it exports the line coverage of the library from a result bundle to LCOV, for CI to upload to Codecov. CI runs it only in the `test (iOS 26.5)` job, so Codecov holds one report per commit, from iOS 26.5; every cell of the `test` job keeps the coverage floor and the test count |
| `Scripts/count-tests.sh [--label <text>] <result bundle> <glob>...` | that every test method of the files the globs name ran and passed in the result bundle: a run that lost a test class or skipped a test passes the build and the coverage floor too. A glob that names no tracked file ends with status 2 |
| `Scripts/check-warnings.sh <build log>` | that no compiler warning points into this repository; CI runs it on the logs of the package tests, of the example's build, of the Release build and of the floor build. It refuses a log in which no Swift file of the checkout was compiled, such as a second build on a built tree (exit 2); the manifest does not count as a compiled file. It is the wrapper of `devkit check-warnings`, which has the tests of the scan |
| `Scripts/check-example-project.sh` | that the example's Xcode project matches its XcodeGen spec |
| `Scripts/test-example.sh <simulator udid>` | the example's tests, below; `--build` builds them with no simulator and `--no-build <simulator udid>` runs a build that `--build` made |
| `Scripts/check-example-results.sh <family> <bundle>...` | that the runs of the example held as many tests as its sources have test methods and skipped only what may skip on that device (family `phone`: the two tests that need a second scene; `pad`: nothing, and both ran and passed); `Scripts/test-example.sh` runs it after its last group, and `--self-test` runs the cases of its reader |

CI does not run every job for every change. Its `changes` job asks the `ci-changes` command of
DMDevKit, at the revision that `Tools/Package.resolved` pins, what the paths of a pull request or of
a push to `main` need; `devkit.conf` names the jobs of the two groups, and the job first proves, with
`ci-changes --check-workflow`, that every job of `ci.yml` asks for the answer of its group. A change
of documents only (a Markdown file, `LICENSE` or a file under `Documentation`,
`DocumentationAndBluePrints` or `.agents`, none of them under `Sources`, `Tests`, `Examples`,
`Fixtures`, `Tools`, `Scripts` or `.github`) skips the heavy jobs, the test runs and the build with
the oldest compiler (`test`, `example`, `thread-sanitizer`, which also holds the build with the oldest compiler), and a change of `.coderabbit.yaml` alone skips every job
but `changes`. Any other path, a diff that cannot be made and every other event, a push of a version
tag among them, run all of them. The
[command reference on DMDevKit's main branch](https://github.com/nikolay-dementiev/DMDevKit/blob/main/Documentation/CLI.md)
has the exact rules.

The light jobs are one job, `checks`, so that a run asks GitHub for fewer machines. Its steps are named
by their check, `Lint: ...`, `API: ...`, `Docs: ...` and `Consumer: ...`, and every check runs even when an
earlier one is red: the job is red when any check is, and the page of the run shows which.

The Lint check of the `checks` job also checks the command line section of the README, with no script of its own:
`swift run --quiet --package-path Tools devkit check-cli-docs` fails when a command that `WRAPPERS`
lists has no entry there.

CI keeps the packages that a job fetches and the tools that it builds from one run to the next, with
`actions/cache`: the `SourcePackages` of the package scheme (in the Lint check, the one under its own
derived data directory), the `.build/example-packages` of the example, and `Tools/.build`. The key is
made of a version token, the job, the Xcode of the job and the hash of `Package.resolved`,
`Tools/Package.resolved` and `Tools/Package.swift`, so a change to any of them starts a cache of its
own. A missing cache costs only the fetch and the build that it replaces, and a damaged one is
repaired by the next resolve and build. A saved entry never changes, so one that a newer compiler
rejects stays until the token `spm-v1` in the keys of `ci.yml` is raised or `gh cache delete`
removes it. The floor steps keep no cache, because it checks that the tools build with the oldest
Xcode.

CI also builds the documentation, with DocC's warnings as errors:

```bash
xcodebuild docbuild -scheme DMUnLoader -destination 'generic/platform=iOS Simulator' -skipPackagePluginValidation OTHER_DOCC_FLAGS=--warnings-as-errors
```

The checks and the tests run code that the branch contains: the scripts in `Scripts/`, `devkit.conf`,
which is shell code that runs with your rights, the tests and the example app, `Package.swift`,
`Tools/Package.swift`, `Package.resolved` and the manifest blocks of the README through Swift
Package Manager, and `project.yml` through XcodeGen.
Tests in a simulator run as your macOS user. Before you run anything of someone else's branch,
read what it changes in those files; the CI run of a pull request, with its read-only token, is
the safer place to see it work.

## The tools

`Scripts/lint.sh`, `Scripts/check-lint-contract.sh`, `Scripts/check-lint-tool.sh`,
`Scripts/prepare-simulator.sh`, `Scripts/launch-example.sh`, `Scripts/check-api.sh`,
`Scripts/check-release.sh`, `Scripts/export-coverage.sh`, `Scripts/count-tests.sh`,
`Scripts/check-warnings.sh` and
`Scripts/check-wrappers.sh` are wrappers of [DMDevKit](https://github.com/nikolay-dementiev/DMDevKit), the tooling that DMAction,
DMVariableBlurView and DMUnLoader are to share. Each goes to the repository root, which `devkit`
finds with git, so run them in a clone, and runs
`swift run --quiet --package-path Tools devkit <command>` with the arguments it was given, so the
paths that CI and this file name stay as they were. A relative path in an argument is relative to
the root. The other scripts of `Scripts/` have not moved: `check-manifest.sh`,
`coverage-gate.sh`, `test-example.sh`, `check-example-project.sh`,
`check-example-results.sh` and the two `analyze_*` scripts.

- `Tools/Package.swift` is a package of its own. It pins a release of DMDevKit, and
  `Tools/Package.resolved` pins its commit; Dependabot proposes the newer releases. SwiftPM reads
  only the manifest at the root of a dependency, so a package that depends on DMUnLoader does not
  fetch DMDevKit.
- `devkit.conf` holds the settings of this repository that the commands read: the module and the
  library folder, the compiler flags of the interface check, the lint rules and the folder of their
  fixtures, that the repository has no pod (`COCOAPODS`), the list of the wrappers (`WRAPPERS`)
  and the two groups of CI jobs (`CI_LIGHT_JOBS`, `CI_HEAVY_JOBS`). Each setting is written there
  once, except the compiler flags: `SWIFT_FLAGS` repeats what `Package.swift` sets, and no check
  compares the two, so change both. A change to a command is a change to DMDevKit.
- The first run builds `devkit`, takes several seconds and prints the lines that SwiftPM writes
  while it fetches DMDevKit; each next run adds a second or two to the script, the cost of
  `swift run` itself. If `swift run` itself fails, a fetch or a build, the script ends with its
  status, which can be 1, the status that the scripts also use for findings.
- `devkit` ends with 64 when it is started outside a git repository, or with no command or an
  unknown one, and with 70 when it fails before it runs a script. Any other status is the
  script's: 1 for a finding, 2 for a usage or configuration error. The README of DMDevKit lists
  them.
- A clean checkout gets SwiftLint, at the version that `.swiftlint.yml` pins, by running
  `Scripts/lint.sh`, or alone with
  `swift run --quiet --package-path Tools devkit swiftlint-fetch 0.65.1`.
  Both need `curl`, `unzip` and `shasum`. `.swiftlint.yml` can pin only a version that DMDevKit
  has a checksum for: for another one `Scripts/lint.sh` ends with status 2 and says so, so a
  bump of SwiftLint waits for a DMDevKit release that knows the version.
- `swift run --quiet --package-path Tools devkit --help` lists the commands.

## The example app

`Examples/DMUnLoaderExample` uses the package from this checkout. Its app-hosted tests and
UI tests run with one script, on the simulator whose udid you pass
(`xcrun simctl list devices available` lists them):

```bash
Scripts/test-example.sh <simulator udid>
```

The same run in two steps lets a simulator boot while the example builds: `--build` builds for
the generic simulator destination, one architecture, and touches no simulator, and
`--no-build <simulator udid>` runs the tests of that build and ends with status 2 when there is
none.

The example is one app that starts in several integration modes: SwiftUI, SwiftUI with a
manager written by the host, UIKit, and UIKit with such a manager. A launch that ends with
the app in the background leaves its scene session saved, and the next launch restores it
with the scene delegate of the earlier mode, so a UIKit launch after a SwiftUI one can show
nothing. The script builds once, runs the app-hosted tests, and then runs the UI test
classes in one group per scene delegate, with the app uninstalled before each group. A UI
test class launches the modes of one group only, and the script refuses a class that no
group names. CI runs the same script on iOS 26.5 and 18.6.

`--initial-state loading|success|failure` starts the SwiftUI example with that HUD already on
screen, with or without `--auto-hide` (a success or a failure then leaves after the default
2 seconds). It also works with `--injected`. With `--uikit` or `--custom-manager`, without a
value, or with another value, the app shows a text that names the argument and the value in
place of the demo. A loading HUD never stands still, so `launch-example --screenshot` ends
with status 1 for it. `--auto-hide <seconds>` closes a HUD after that many seconds, so
`--auto-hide 600` keeps one on the screen long enough for a picture.

The Xcode project is generated with XcodeGen 2.45.3 from
`Examples/DMUnLoaderExample/project.yml`, and both are committed. Change the spec, not the
project, run `Scripts/check-example-project.sh --update` after a change to the spec, and commit
both. `Scripts/check-example-project.sh` alone checks that they agree.

## Tests

- XCTest, through the public API: no `@testable import` in a new test. A collaborator that a
  test must replace is declared `package`, and the test imports the module plainly.
- One `makeSUT()` factory per test class, and hand-written spies that record calls.
- Names say the subject, the condition and the expected result:
  `test_<subject>_<condition>_<expected>`.
- In a test with two or more assertions, every assertion carries a message.
- A test must be able to fail. Show it red against the code before your change, or, for a test of
  behaviour that already holds, with a temporary change of the code it covers.
- A fix starts with a test that reproduces the defect.
- The tests that host the HUD and read its accessibility tree (`makeHostedHUD`) ask the system's
  accessibility service for its automation mode from the test process, because SwiftUI builds the tree
  only while that mode is on, and leave the system as they found it when the test ends. The switch is
  test code only, in `AccessibilityAutomation.swift`, and a system that drops it fails those tests with
  a message that names it.
- A snapshot reference is named for its iOS version, `<name>_ios<major>_<minor>`. A local run
  records a missing reference and fails once; CI never records one. Look at a new picture before
  you commit it.

## Commits and pull requests

- One topic per commit, with a conventional prefix: `test:`, `fix:`, `feat:`, `refactor:`, `docs:`,
  `chore:`, `ci:` or `perf:`.
- The commit with a failing test comes before the commit that makes it pass.
- A change of the public interface updates `Fixtures/API/public-interface.txt` in the same commit.
- Pull requests go to `main` and are merged with a merge commit, so the test and fix pairs stay
  visible.
- A review, by a person or by an automated reviewer, follows the lanes of
  [Documentation/Review/README.md](Documentation/Review/README.md).
- A change that people using the package can notice gets an entry in `CHANGELOG.md`.

## Releases

A release starts from a tag that is the version itself, such as `1.1.0`, on a commit of `main`:
merge first, then tag. Before the tag is pushed:

1. The newest heading of `CHANGELOG.md` is `## [<version>] -` with the release date and the notes
   under it. `Scripts/check-release.sh <version>` checks it. The `check-release` example in the
   command line section of `README.md` moves to the new version in the same commit as the
   heading, since that command fails for an older version.
2. Every breaking change, as ENGINEERING.md defines it, needs a new major version, with no
   exception for a small one. A removed or changed line of the interface is one:
   `Scripts/check-api.sh --since <previous version>` lists them. A change of behaviour is another,
   and the notes of the release declare it in a `### Breaking changes` heading, because no script
   can see behaviour: a heading of any level, or a line in bold, in any letter case, whose first
   word is "breaking" (`#### Breaking changes (API)` counts, `### No breaking changes` does not). A
   change listed under `### Changed` alone does not count.
   `Scripts/check-release.sh` takes the previous release from the tags, not from the changelog: the
   heading below the newest one has to name the highest release tag below the version that the
   commit reaches, so a release that the changelog skips is named. A run before the tag needs the
   whole history and the tags: in a shallow clone it stops (`git fetch --unshallow --tags`). The
   script refuses a version that keeps the major version of the previous one when the baseline
   lost or changed a line, or when the notes have a breaking-changes heading. Lines that were only
   added pass the script, with a reminder that is also a warning annotation in the log of the
   release run. A new case of a public enum, a protocol requirement without a default
   implementation and an overload that makes an existing call ambiguous are breaking and need a
   new major version; a requirement with a default implementation is additive only when its name
   is new to the protocol and to its extensions. The script cannot see which of them an added line
   is, nor the order of the cases of an enum or of the statements in the body of an inlinable
   function. It cannot tell a line that a new compiler reworded from a line that the code changed,
   so both count. Run `Scripts/check-api.sh` first, since the baseline is the interface of the
   library only while that check passes.
3. The example's tests pass on an iPad simulator on iOS 26.2, where two scenes run side by side:
   `Scripts/test-example.sh` with the udid of an iPad Pro 11-inch simulator on iOS 26.2, the one
   whose snapshot references are in the repository. The script fails when any test skipped on an
   iPad, so a run that passes has run the two-scene tests. The iPadOS 18.6 simulator declines a
   second scene, they skip there, and that run fails; on iOS 26.5 the UI tests have no reference
   for an iPad, and fail in CI, while a run without `CI` writes them and fails once. CI runs no
   iPad.
4. The manual VoiceOver pass: the loading, success and failure HUDs of the example app, Retry,
   Close and the escape gesture, and the focus that returns to the app when a HUD goes.

On the tag, the release workflow makes sure the tagged commit is one that `main` has been at (a commit
inside a branch that was merged into `main` does not count), runs the check, runs the whole CI
workflow, makes sure with `devkit check-tag --unmoved` that the tag still points at the commit CI
tested, and drafts a GitHub release from the changelog section. Publishing the release stays a manual step: publish the draft.
Nothing goes to the CocoaPods trunk.

When the package is listed in the Swift Package Index, open its page there once the tag is pushed
and the index has built the new version, and check that the documentation build is green: on the
page of build results, the build that carries the mark for generated documentation shows
Succeeded, and the Documentation link of the package page opens. The package page links the
documentation of the latest release, so this step cannot come before the tag. Until the package
is listed, the step is skipped.

## Security

Do not report a vulnerability in a public issue. See `SECURITY.md`.
