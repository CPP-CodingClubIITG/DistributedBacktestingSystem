# Distributed Backtesting System

How quickly can a research desk run 5,000 strategy variants while another researcher
waits for ten seconds of market history? The goal is to share a fixed pool of
machines while reproducing every decision, fill and balance from an isolated run.

**Current status** · `main` contains the C++20 build setup. The engine, tests and
benchmarks are planned. All performance figures here are targets. GitHub Actions
and Dependabot are inactive.

## Start here

| I want to… | Where to start |
| --- | --- |
| Understand the research problem | [Course brief](course/docs/PROBLEM_STATEMENT.md) · [Printable brief](course/output/pdf/market-data-storage-problem-statement.pdf) · [System requirements](docs/PROBLEM_STATEMENT.md) |
| Learn the concepts and pick a first task | [Learning path](course/docs/LEARNING_PATH.md) · [Project guide](course/docs/PROJECT_GUIDE.md) · [Starter issues](course/docs/PROJECT_GUIDE.md#starter-issues) |
| Set up a checkout or open a PR | [Build, layout and presets](docs/DEVELOPMENT.md) · [Contributing](CONTRIBUTING.md) · [Coding agent instructions](AGENTS.md) |
| Plan the course demonstration | [Course milestones](course/docs/MILESTONES.md) · [Printable milestones](course/output/pdf/backtesting-milestones.pdf) · [Team responsibilities](course/docs/MILESTONES.md#working-as-a-team) |
| Review a system milestone | [Development roadmap](docs/MILESTONES.md) · [Benchmark protocol](docs/BENCHMARKS.md) · [Disputed fill investigation](docs/EXECUTION_VALIDATION.md) |
| Find the automation drafts | [Actions](drafts/github/workflows/ci.yml) · [Dependabot](drafts/github/dependabot.yml) |

Use `git switch main` for implementation and `git switch project-docs` for
documentation. The course guide describes a proposed command-line interface and
future CI checks. The [development guide](docs/DEVELOPMENT.md) lists what works today.

## How the two roadmaps fit together

The course has eight milestones. The system roadmap has twelve, with additional
requirements for research and operations. Cite the track and number in issues.
For example, course 02 covers time-window queries, while system 02 covers what
a researcher could have known before a correction.

| Course milestone | Related system milestone | Example evidence |
| --- | --- | --- |
| 01 Preserve a session, 02 Answer historical requests | [01 Archive and replay](docs/MILESTONES.md#market-history) | Match source order and duplicates. Include the start of a receive-time window and exclude its end. |
| 03 Run one strategy | [03 Reproduce a run, 04 Model execution](docs/MILESTONES.md#simulation) | Check the four-quote example by hand, then end the window before the last fill. |
| 04 Finish a parameter sweep | [06 Run and compare sweeps](docs/MILESTONES.md#research-workloads) | Compare each of 5,000 variants with its isolated result. |
| 05 Allocate a budget, 06 Stay responsive | [08 Allocate resources](docs/MILESTONES.md#research-workloads) | Report short-job latency, batch throughput and the longest wait for progress. |
| 07 Handle interruptions, 08 Operate across machines | [10 Recover, 11 Execute across hosts](docs/MILESTONES.md#service-operations) | Reconcile every submission after a worker or host leaves. |

The wider system also covers history revisions (02), multi-session portfolios
(05), evaluation on unseen sessions (07), workspace permissions and audits (09),
and the complete research decision (12).

For the [course demonstration](course/docs/MILESTONES.md#the-final-benchmark),
start with the shared-desk and interactive workloads on four cores. The
[contention experiment](course/docs/PROJECT_GUIDE.md#a-reproducible-contention-benchmark)
explains how to compare scheduling and shared decoding. For system release,
use the separate [three-host workload](docs/BENCHMARKS.md#release-workload).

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
