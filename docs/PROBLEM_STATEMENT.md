# System requirements

## The decision a research desk needs to make

A portfolio team has selected a strategy from thousands of historical simulations.
The apparent advantage disappears when another researcher repeats the experiment.
The market data has since been corrected, the execution assumptions have changed and a
worker failed during the original sweep. The desk needs to determine which difference
changed the result and whether the original selection used information available at the time.

The service must support the full investigation while other teams continue to run
experiments. Its scope covers historical simulation and research operations. Live order
routing and exchange connectivity are outside the release boundary.

## Historical information

Each run identifies the exact market history, security identifiers, symbol history,
trading calendar and corporate actions it used. A correction creates a distinct revision.
Researchers must be able to reproduce an earlier result, identify affected experiments
and compare the original history with the correction.

For each event, distinguish when it occurred from when it became available. A strategy
must never observe information early, including a later correction, a future universe
change or a future adjustment. Instruments that subsequently delist remain eligible for
historical selection while they were active.

Queries select a receive-time interval including its start and excluding its end. Preserve
source order, duplicates and original fields even if timestamps tie or move backwards.
For multiple sources, the run must declare how simultaneous observations are ordered.
Missing history, corrupt input, market closure and a valid empty result are distinct outcomes.

## Execution and portfolio risk

A strategy can trade several instruments against shared cash and exposure limits across
sessions. The simulation must account for order submission, acknowledgement, rejection,
replacement, cancellation, expiry and partial or complete fills. A fill can race a
cancellation. The recorded outcome must agree with the declared timing and execution rules.

Each run specifies latency, liquidity, fee, slippage and rounding assumptions. A reviewer
must be able to distinguish observed market events from simulated executions. Results
must identify assumptions that the depth or resolution of the input cannot substantiate.

Portfolio history includes available and reserved cash, holdings, open orders, fees,
realized and unrealized profit or loss, and exposure by instrument and currency. Account
for splits, dividends, exchange rates and overnight positions. Missing or stale prices
must be visible in valuations. Breaches and rejected orders must identify the applicable
limit, its value and the attempted exposure.

## Experiment lifecycle

Researchers define a universe, initial portfolio, strategy revision, parameters, random
seed, execution rules and observation periods. They must be able to submit, inspect,
cancel, retry and compare runs individually or as a batch through a documented client
interface and an automated interface.

Parameter selection uses only observations from its declared selection period. Record
the selected parameters before evaluating later sessions. Report selection and evaluation
returns separately, with drawdown, turnover, transaction costs and exposure. Disclose
missing or failed variants and the ranking rule used to resolve ties.

A published result must identify its inputs, software build, dependencies and assumptions.
A reviewer must be able to reproduce it independently and trace the earliest divergence
between runs from a market observation through a decision, order, fill and portfolio change.
Execution placement, retries and concurrent load must not alter the economic outcome.

## Shared capacity

Teams submit large sweeps, full-session experiments, short runs and historical queries
against finite CPU, memory, storage and network capacity. Operators assign workspace
limits and service priorities. One team splitting a sweep into thousands of strategy IDs
must gain no extra entitlement. New requests must not indefinitely delay admitted work.

Researchers need the status of each request and the batch as a whole, including waiting
time, progress, resource consumption and the reason for any delay or rejection. Operators
need to distinguish capacity exhaustion from slow data access or a failing worker.

## Failure and access boundaries

Each logical request must have one authoritative outcome. Repeating a request after a lost
response must not duplicate its result or charge. An acknowledged cancellation cannot
later become a successful run. A disconnected worker returning late cannot overwrite a
published result. Incomplete work must remain distinguishable from a valid empty portfolio.

Workspace permissions govern submissions, datasets, run history, exports and cancellation.
An audit record must identify who requested, changed, cancelled or published a result.
Revoking access must prevent further restricted reads while preserving permitted audit
evidence. If reproduction requires unavailable data, the service must identify that
dependency and refuse to substitute another revision.

See the [development roadmap](MILESTONES.md) for acceptance scenarios and the
[benchmark protocol](BENCHMARKS.md) for release criteria.
