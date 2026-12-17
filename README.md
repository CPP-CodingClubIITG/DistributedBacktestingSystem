# Distributed Backtesting System

This branch holds the design and teaching materials. For CMake presets,
switch to `main` with `git switch main`. Keep documentation changes on `project-docs`.

## System design

Start with the [system requirements](docs/PROBLEM_STATEMENT.md) and the
[twelve-step roadmap](docs/MILESTONES.md). The [benchmark protocol](docs/BENCHMARKS.md)
defines the workloads and acceptance criteria. The [disputed fill scenario](docs/EXECUTION_VALIDATION.md)
shows how to investigate a difference between simulations.

The [contribution guide](CONTRIBUTING.md) and [coding agent instructions](AGENTS.md)
apply when working on the implementation on `main`.

The [workflow](drafts/github/workflows/ci.yml) and [Dependabot configuration](drafts/github/dependabot.yml)
are inactive drafts for a future pull request once the project has C++ code.

## Course materials

The course uses its own eight milestones and a smaller workload. Use the system
design above for release targets.

- [Problem statement](course/docs/PROBLEM_STATEMENT.md) · [PDF](course/output/pdf/market-data-storage-problem-statement.pdf)
- [Project guide](course/docs/PROJECT_GUIDE.md) · [Learning path](course/docs/LEARNING_PATH.md)
- [Course milestones](course/docs/MILESTONES.md) · [PDF](course/output/pdf/backtesting-milestones.pdf)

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
