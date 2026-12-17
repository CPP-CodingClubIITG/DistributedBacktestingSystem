# Building and checking the project

The C++20 build lives on `main`. The repository currently has no engine, runnable
test, benchmark executable or external package dependency. A successful build
checks the CMake setup. There is no application to run yet.

## Find the right files

| Path on `main` | Purpose |
| --- | --- |
| `CMakeLists.txt` | Project language, standard, build options and CTest setup |
| `CMakePresets.json` | Configure, build and test presets |
| `cmake/ProjectOptions.cmake` | Warning flags, frame pointers and sanitizer settings for each target |
| `cmake/Dependencies.cmake` | Versioned package declarations when needed |
| `include/backtest/` | Public C++ headers |
| `src/` | Implementation and private headers |
| `tests/` | Correctness tests registered with CTest |
| `benchmarks/` | Reproducible performance workloads |
| `.clang-format` and `.editorconfig` | Formatting conventions |
| `.github/ISSUE_TEMPLATE/task.md` and `.github/pull_request_template.md` | Issue and review prompts |

The four C++ directories currently contain only placeholders. The course's
`tickstore` commands illustrate a proposed interface. DBN, Zstandard, Parquet
and the queue designs in the [project guide](../course/docs/PROJECT_GUIDE.md)
are design references. See [importing an external primitive](../CONTRIBUTING.md#importing-an-external-primitive)
before introducing a dependency.

## Configure a checkout

Use CMake 3.25 or newer, Make and a C++20 compiler. The presets use Unix Makefiles.
Configuration works offline. From a clean checkout of this repository, run

```sh
git switch main
cmake --list-presets=all
cmake --preset debug
cmake --build --preset debug --parallel
```

To choose GCC on Linux, set `export CXX=g++` before the first configure. On macOS,
plain `g++` may select Apple Clang. Check the compiler identification in the
configure output. To change an existing debug build to Homebrew GCC 16, use
`CXX=g++-16 cmake --fresh --preset debug`. This resets that preset's CMake cache.

Use `git show project-docs:README.md` to read the documentation index while
working on `main`. To edit documentation, switch to `project-docs` and base the
documentation pull request on that branch. Base implementation changes on `main`.

## Choose a preset

Each preset stores its build in `build/<preset>/`. Use the same name for
configuration, build and test.

| Preset | CMake configuration | Intended use |
| --- | --- | --- |
| `debug` | Debug | Development and correctness checks |
| `release` | Release | Optimized timing comparisons with benchmarks enabled |
| `profile` | RelWithDebInfo | Benchmarks with debug information and frame pointers on GCC and Clang |
| `asan` | Debug | AddressSanitizer and UndefinedBehaviorSanitizer |
| `tsan` | Debug | ThreadSanitizer for data races |

For example, to prepare a performance build, run

```sh
cmake --preset release
cmake --build --preset release --parallel
```

The sanitizer presets need GCC or Clang and matching platform runtimes.
Use separate builds for `asan` and `tsan`. CMake rejects enabling both at once.
Use the [benchmark protocol](BENCHMARKS.md#metrics-and-evidence) for timing
comparisons and reserve instrumented builds for finding errors.

## Build options and tests

Pass overrides at configure time, for example
`cmake --preset debug -DBACKTEST_WARNINGS_AS_ERRORS=ON`. CMake caches overrides
in that build directory.

| Option | Preset behavior |
| --- | --- |
| `BUILD_TESTING` | On in every preset. Controls inclusion of tests. |
| `BACKTEST_BUILD_BENCHMARKS` | On in `release` and `profile`. |
| `BACKTEST_WARNINGS_AS_ERRORS` | Off by default. Enable for a strict local build. |
| `BACKTEST_ASAN_UBSAN` | On in `asan`. |
| `BACKTEST_TSAN` | On in `tsan`. |

After building debug, use `ctest --test-dir build/debug -N` to list registered
tests. Once the first target has a test, run `ctest --preset debug`. The preset
prints failure output and treats zero tests as an error. Follow the
[contribution guide](../CONTRIBUTING.md#adding-a-target) when adding that target.

## Local files and review

Keep recordings and generated archives under `data/`, and raw measurements under
`results/`. Git ignores both paths, local builds, profiler output covered by
[the ignore rules](../.gitignore) and local environment files. Check
`git status --short` before committing, especially if using other output paths.
Use [synthetic sessions](BENCHMARKS.md#market-data) for reproducible examples.

There is no active CI or Dependabot configuration. References to automated
checks in the course guide describe a future workflow. The
[Actions draft](../drafts/github/workflows/ci.yml) proposes GCC builds and Linux
Clang sanitizer checks. The [Dependabot draft](../drafts/github/dependabot.yml)
covers action updates. Both remain outside `.github/` for a future pull request.
