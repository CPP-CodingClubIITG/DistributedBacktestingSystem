# Development roadmap

All twelve milestones are planned. Each extends the same service and retains earlier
acceptance checks. A milestone closes when a reviewer can reproduce its behavior and
measurements from a clean checkout. The [benchmark protocol](BENCHMARKS.md) defines the
common workloads and release criteria.

The proposed [execution validation scenario](EXECUTION_VALIDATION.md) connects milestones
02, 03, 04, 07 and 08 through a disputed simulated fill. It can run on one host before
distributed execution is available.

## Market history

### 01 · Archive and replay

Ingest complete sessions and retrieve arbitrary instrument and receive-time windows.
Preserve original fields, metadata, duplicate events and source order.

**Acceptance** · Compare every record with the source. Exercise tied and decreasing
timestamps, both interval boundaries, an empty session and a truncated file. Measure
stored bytes per event, ingest and replay rates, peak memory, first event and full
response time from ten-second windows through complete sessions.

### 02 · Reconstruct what was known

Support multiple feeds and sessions, symbol changes, delistings, market holidays and
revisions to previously published data.

**Acceptance** · Correct an earlier trade after the close. Reproduce the earlier view,
show which runs depend on the affected history and retrieve the revised view. Change
only future events and verify that earlier decisions remain identical once simulation
is available. Measure the cost of querying both revisions.

## Simulation

### 03 · Reproduce a strategy run

Run one strategy over a declared interval. Return the ordered decisions, trades, cash,
positions and profit or loss. Make each decision traceable to the available observations.

**Acceptance** · Match independently calculated examples including no trades, an open
position and an unfilled order at expiry. Reproduce the same result on repeated runs.
Measure events per second and end-to-end runtime for short and full sessions.

### 04 · Model order execution

Support market and limit orders, partial fills, cancel and replace requests, delayed
acknowledgements, trading halts, fees and configurable execution assumptions.

**Acceptance** · Replay a partially filled order whose cancellation crosses another fill.
Vary the relative arrival times and test equal timestamps. Reconcile every unit against
the effective order quantity, including rejected changes. Report fill prices, remaining
quantities, fees and the runtime cost of each execution model.

### 05 · Reconcile a portfolio across sessions

Trade multiple instruments against shared capital, currency balances and risk limits.
Carry positions and eligible orders across sessions and account for corporate actions.

**Acceptance** · Two instruments compete for the last available cash. Follow the resulting
portfolio through a split, a dividend, a missing exchange rate and the next session.
Reconcile cash and inventory independently at each close. Explain every rejected order,
unavailable valuation and change in equity. Measure cost as portfolio size grows.

## Research workloads

### 06 · Run and compare parameter sweeps

Expose batch submission, status, cancellation, result retrieval and export through a
documented API and command-line client. Preserve individual run identities.

**Acceptance** · Submit 5,000 full-session variants and compare each with its isolated
result. Retry a submission after losing its response. Compare two variants and identify
the first differing decision. Report first and last result times, throughput and peak memory.

### 07 · Evaluate on unseen sessions

Support repeated selection and evaluation periods, multiple execution assumptions and
reproducible reports. Record rankings, exclusions and selected parameters for each period.

**Acceptance** · Change only evaluation-period observations. The chosen parameters for
that period must stay fixed. Reproduce a tied ranking and a failed variant. Reconcile
reported returns, drawdown, turnover and costs with the underlying portfolio history.
Measure time from submission to a complete comparison report.

### 08 · Allocate resources across teams

Enforce workspace budgets and priorities while serving large sweeps, ordinary backtests
and interactive investigations together.

**Acceptance** · Run the shared-desk and interactive workloads. Repeat one sweep under
thousands of strategy IDs with the same workspace budget. Add expensive strategy work
and unrelated history. Report throughput, latency by class, progress gaps and resource
consumption by workspace as demand rises.

## Service operations

### 09 · Isolate workspaces and audit changes

Control access to datasets, runs, exports and administrative actions. Attribute resource
use and changes to the requesting identity.

**Acceptance** · Two workspaces submit identically named experiments. Attempt a cross-team
read, export and cancellation, then revoke a previously valid permission. Verify that
restricted content remains inaccessible and reconcile authorized operations, denials
and usage totals with the audit history.

### 10 · Recover from overload and interruption

Give every logical submission an explicit outcome during bursts, cancellation, worker
failure, service restart and storage exhaustion.

**Acceptance** · Interrupt publication, repeat a request, cancel an active batch and restore
capacity. Reconcile every ID, including late completions. Verify no duplicated charges,
partial successes or missing accepted requests. Measure recovery time and repeated work.

### 11 · Execute across hosts

Distribute a single experiment across machines with different amounts of available
capacity. Preserve results during disconnection, host loss and rejoining.

**Acceptance** · Repeat the same workload on one, two and three hosts. Isolate one host
during a batch, then allow its late results to arrive. Compare all outcomes with the
uninterrupted run. Report throughput per core, network bytes, peak memory per host,
recovery time and the slowest batch.

### 12 · Reproduce a complete research decision

Run the [release workload](BENCHMARKS.md#release-workload) from intake through publication.
A second researcher must be able to review a selected portfolio after a data correction
and a host failure while unrelated work continues.

**Acceptance** · Deliver the original and revised reports, reproducible run identities,
the first attributable divergence, an access and usage audit, and the complete performance
record. Demonstrate every [release criterion](BENCHMARKS.md#release-criteria) on held-out
inputs with settings frozen in advance.
