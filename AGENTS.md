# Rules for changing DMUnLoader

These rules are for anyone who changes this package, by hand or with a tool. The reasons and the
details are in [ENGINEERING.md](ENGINEERING.md) and [CONTRIBUTING.md](CONTRIBUTING.md).

- The public interface is a contract. Classify every change as none, additive or breaking, as
  ENGINEERING.md defines them. A change of observable behaviour is breaking.
- Add no dependency without the maintainer's approval.
- Test through the public API: no `@testable import` in a new test. Every new test must be able to
  fail: name the change to the code that it fails on.
- To see the example app in a state, run `Scripts/launch-example.sh` on a booted simulator; its
  options are in CONTRIBUTING.md, "Build and test", and the arguments of the example in "The
  example app".
- Keep the build free of warnings, and run `Scripts/lint.sh` and `Scripts/check-api.sh` before a
  pull request.
- The library's own code never terminates the process: no `fatalError`, no force unwrap, no
  `try!` and no `as!`.
- One topic per commit, with a conventional prefix: `test:`, `fix:`, `feat:`, `refactor:`,
  `docs:`, `chore:`, `ci:` or `perf:`.
