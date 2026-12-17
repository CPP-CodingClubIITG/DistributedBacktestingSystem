# Contributing

Start with an issue that defines one observable outcome and an acceptance check.
Keep the PR small enough for a reviewer to reproduce the result. Explain any public
API change and its effect on existing callers.

## Adding a target

- Add the directory’s CMakeLists.txt and its root `add_subdirectory` together with its first target.
  List files explicitly. Use `BUILD_TESTING` for tests and `BACKTEST_BUILD_BENCHMARKS` for benchmarks.
- Call `backtest_target_defaults(target_name)` on each first-party compiled target, including
  executables. Keep private compile flags and dependencies local to their target.
- Register correctness checks with CTest. The first C++ PR must include a runnable test.
  CI checks formatting with clang-format 18 and treats compiler warnings as errors.
- State ownership, lifetime and thread-safety requirements for public interfaces. Keep
  implementation details in `src/`.

## Importing an external primitive

Reusable components such as a multi-producer, multi-consumer queue live in their own repositories.
Propose the dependency with its first consumer. Record its upstream URL, release, immutable
revision, license and reproducible installation instructions in the PR and repository.

Install the package into a separate prefix. Set `CMAKE_PREFIX_PATH` to that prefix when configuring.
Declare the exact version with `find_package` in `cmake/Dependencies.cmake` and link the package’s
exported target in the consuming CMakeLists.txt. Update CI to provision the same verified release.
Keep configuration offline. Avoid vendored copies, Git submodules and assumptions about sibling paths.

## Reviewing a performance claim

Check output equivalence first. Compare release builds on the same machine with fixed inputs,
resource limits and cache conditions. Follow the [benchmark protocol](docs/BENCHMARKS.md).
Report raw trials, variation, regressions and the command to reproduce the result. Shared CI
runners check correctness. Use a controlled host for performance numbers.

Keep local data in `data/` and measurements in `results/`. Both directories are ignored.
Only publish fixtures and evidence you have permission to share.
