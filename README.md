# Distributed Backtesting System

A C++20 research platform for replaying historical markets, simulating multi-asset
portfolios and scheduling competing experiments across a fixed pool of machines.

**Status** · Design and build infrastructure only. The workloads below are acceptance
targets. This checkout contains no engine, service, executable or measured results.

[System requirements](docs/PROBLEM_STATEMENT.md) · [Roadmap](docs/MILESTONES.md) · [Benchmark protocol](docs/BENCHMARKS.md) · [Contributing](CONTRIBUTING.md)

## The research workflow

A research desk wants to know whether a strategy still performs well after fees, delayed
execution and partial fills. Researchers compare parameter sets on historical sessions,
freeze their selections and evaluate them on later sessions. A reviewer needs to explain
why two runs diverged, down to the market event, order and cash movement.

That work shares capacity with other teams. A researcher investigating a single fill
should get a timely answer while large sweeps keep progressing. When a machine fails or a
data provider corrects a session, the desk must still be able to reproduce the original
experiment and distinguish it from a revised result.

## Release target

The end-to-end test combines **100,000 portfolio runs**, **100 million market events**
and **1,000 additional requests under load** across three hosts. It includes an unseen
evaluation period, a host failure and a correction to previously used history.

| Capability | Evidence required for release |
| --- | --- |
| Historical replay | Recover the events and reference data available at any decision point. |
| Execution and risk | Reconcile each order, fill, fee, position and portfolio limit across sessions. |
| Experiment comparison | Explain the first difference between two runs and reproduce a published result. |
| Resource allocation | Bound interactive latency and waiting time while sustaining batch throughput. |
| Service operations | Enforce workspace permissions, account for every request and recover from interruption. |

A four-core workload provides a smaller comparison before distributed testing.
The [release criteria](docs/BENCHMARKS.md#release-criteria) specify the resource limits,
failure conditions and measurements required to substantiate a performance claim.

## Configure a checkout

Use CMake 3.25 or newer, Make and a C++20 compiler. No package downloads are needed.

```sh
export CXX=g++        # GNU/Linux
# On macOS with Homebrew GCC 16, use export CXX=g++-16 instead.
cmake --preset debug
cmake --build --preset debug --parallel
```

Check the compiler identification in the configure output. On macOS, plain `g++` can select
Apple Clang. To switch compilers in an existing build, run `CXX=g++-16 cmake --fresh --preset debug`.

| Preset | Purpose |
| --- | --- |
| `debug` | Local development |
| `release` | Optimized builds and performance measurements |
| `profile` | Optimized builds with debug information and frame pointers |
| `asan` | Address and undefined behavior checks |
| `tsan` | Data race checks in a separate build |

Use the same preset for configuration, build and test. Each has its own directory under
`build/`. Sanitizers require compiler and platform runtime support. CI uses Clang on Linux for them.
Once tests exist, run `ctest --preset debug`. An empty test suite deliberately returns an error.

## Repository layout

| Path | Owns |
| --- | --- |
| `include/backtest/` | Public C++ headers |
| `src/` | Implementation and private headers |
| `tests/` | Correctness tests registered with CTest |
| `benchmarks/` | Reproducible performance workloads |
| `cmake/` | Build options and external package declarations |
| `docs/` | System requirements, roadmap and benchmark protocol |
| `.github/` | CI and contribution templates |

Reusable primitives belong in independent repositories. This project consumes their versioned
CMake packages as they become necessary. There are no external primitives configured today.
