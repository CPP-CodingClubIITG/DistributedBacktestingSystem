# Investigating a disputed fill

**Proposed single-host benchmark** · This supplements the [roadmap](MILESTONES.md).
It adds no release requirement, external dependency or live exchange connection.

A research report credits a resting buy order with a fill. An event-by-event replay
leaves the order open. Both reports show the same best bid, best offer and trade price.
During a busy replay, the order decision also arrives late.

Identify the earliest difference that could explain each observation. Establish what
the recorded data proves, which results depend on the execution model and how much
time the C++ system actually spends processing each update.

## 1. Can the market state be trusted?

**Milestones 02 and 04** · Use a synthetic venue with a published price-time priority
rule, visible orders and a known initial book. Replay a sequenced recording containing
adds, changes, partial executions and cancellations. Check displayed depth and remaining
order quantities against independently prepared snapshots.

Replay the same source through a local network feed with a duplicate packet, a missing
sequence number and a late recovery. Distinguish duplicate delivery from two legitimate
events with identical fields. Identify the interval of uncertainty and every decision
that depended on it. Once complete history is available, a fresh replay must match the
clean recording. Keep the original record of what was known during the gap.

## 2. Did the order earn a fill?

**Milestone 04** · Use two synthetic histories with the same sequence of displayed best
prices, sizes, order counts and trade prints. A hypothetical order joins between two
equal-sized orders at the same price. In one history the earlier order is cancelled.
In the other the later order is cancelled. A trade consumes one order's worth of volume.
End the comparison at that trade.

Obtain an independent expected fill quantity for each history under the venue rules.
Explain the result using order identities, arrival priority and available volume.
Repeat with only the aggregate observations. State which conclusions can still be
supported and how the unresolved fill affects reported profit or loss.

The [MBP-1 field definitions](https://databento.com/docs/schemas/mbp-1) describe the
best price level. For an order-level comparison, use the synthetic histories or a
[market-by-order feed](https://databento.com/docs/schemas/mbo) with confirmed coverage
of individual orders. A hypothetical order's fill remains a simulation.

## 3. Did research and replay make the same decision?

**Milestones 03 and 07** · Specify a time-dependent signal using two instruments with
different update rates. Compare an independent Python research calculation with the
C++ event-by-event result on the same observations. Neither implementation may consume
the other's computed values.

Compare input availability, signal values, order intent, risk outcome and resulting
positions at each decision. Declare numerical tolerances for continuous quantities
before seeing results. Require exact agreement on discrete decisions and quantities.
Cover missing observations, tied timestamps, the first complete window and a value
near the decision threshold. Change future observations and check every earlier output.

On a held-out period, report how the conclusion changes under both fill assumptions
and after fees. Keep the parameters fixed. Then repeat the
[999-variant selection](BENCHMARKS.md#release-workload) across independent synthetic
sessions where past observations have no predictive value for future price changes.
Compare the selected winner with a predeclared fixed variant, both during selection and
out of sample. Report the distribution of differences across seeds, including losses.
This tests how often the selection process rewards luck. Synthetic results cannot
establish real trading profitability.

## 4. Can the system keep up during a burst?

**Milestone 08** · Run a paced, gap-free local feed alone and alongside the
[5,000-run sweep](BENCHMARKS.md#single-host-comparisons). Keep the input schedule
independent of consumer speed. Include short bursts and an interval above sustainable
capacity. Use the same host clock for all measured times.

| Measure | Evidence |
| --- | --- |
| Response time | Scheduled release to completed risk decision, including a decision to take no action. Also report actual receipt to decision separately. |
| Tail latency | Per-trial p50, p99, p99.9 and maximum over at least one million scheduled decisions. Report scheduled, completed, late, missing and duplicate counts against a deadline fixed in advance. |
| Saturation | Offered and completed decisions per second, peak backlog, time to catch up after a burst and batch throughput lost to the feed. |
| C++ performance | A profile of the slow interval, an explanation tied to measured CPU, memory or synchronization costs, and paired trials of a proposed change on identical input. |

Report latency for completed decisions alongside all missed work. Keep simulated
exchange delay fixed while changing host load. In a lossless replay, slower wall-clock
execution must leave the economic result unchanged. Report local measurements as such.

Repeat the burst while a run is cancelled and a worker stops. Account for each
in-flight decision and explain who owns its data during shutdown. Include a separate
concurrency correctness run. Exclude instrumented builds from latency comparisons.

## Review record

Provide a replay command, source and build identities, the first divergent event, the
expected and observed outcomes, and the raw measurements. A second reviewer changes
one input condition without changing the contract. Record the predicted effect before
the rerun and account for any discrepancy.
