# Distributed Backtesting System

A C++20 project for replaying historical market data and running portfolio
simulations on a fixed pool of machines.

This checkout contains the build setup. The engine, tests and benchmarks
have yet to be implemented. There are no performance results to report.

## Build

Use CMake 3.25 or newer, Make and a C++20 compiler. No package downloads are needed.

```sh
cmake --preset debug
cmake --build --preset debug --parallel
```

To select a compiler, set `CXX` before the first configure. For example, on macOS
with Homebrew GCC 16, run `CXX=g++-16 cmake --preset debug`.

## Performance and diagnostics

Use the same preset for configuration and build. Each has its own directory
under `build/`.

| Preset | Purpose |
| --- | --- |
| `debug` | Local development |
| `release` | Optimized build with benchmarks enabled |
| `profile` | Optimized build with debug information and frame pointers |
| `asan` | Address and undefined behavior checks |
| `tsan` | Data race checks |

Use `release` for timing comparisons. Keep the inputs, machine and resource
limits fixed, and verify that both builds produce the same output. Local
datasets in `data/` and measurements in `results/` are ignored by Git.

Once tests are registered, run `ctest --preset debug`. An empty suite returns
an error by design.

For the design and benchmark protocol, switch to the `project-docs` branch.
