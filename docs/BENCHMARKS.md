# Benchmark protocol

These are proposed acceptance targets. No reference implementation, benchmark runner or
measured performance is available yet. Report the workload, resource limits and failures
alongside every timing result.

## Single-host comparisons

Use four CPU cores, 8 GiB of memory and local storage. Include all service processes in
the budget. Use two distinct sessions of at least one million events each. For development,
smaller runs may use the same workload definitions with the scale stated explicitly.

| Workload | Initial demand | Additional demand while busy |
| --- | --- | --- |
| Shared desk | 4,000 and 1,000 full-session runs on different sessions | 100 each of one-minute, one-hour and full-session runs, plus 100 historical queries |
| Interactive | 5,000 full-session variants on session A | 100 ten-second backtests alternating between sessions A and B |
| Overload | The shared-desk workload | Double the arrival rate of additional requests in successive trials until the service reaches a declared limit |

Include strategies with unequal processing costs. Repeat the interactive run with the
same work split across many strategy IDs. Use nonempty windows for latency comparisons
and measure empty historical requests separately. Fix arrival offsets from a busy
preliminary run and reuse them across candidates. Verify that work actually overlaps.

Repeat the shared-desk workload on one, two and three hosts. Compare both a fixed
aggregate CPU and memory budget split across hosts and a fixed budget per host.
Report the actual resources used, including network and storage.

## Release workload

The release test represents a portfolio review during a busy research day. Use synthetic
data so every run can be reproduced without a subscription. Freeze the generator, inputs,
workload mix and expected outcomes before comparing builds.

| Dimension | Required scale |
| --- | --- |
| Capacity | Three hosts, each limited to 8 CPU cores, 16 GiB RAM and 100 GiB local storage. Record available network bandwidth and any external services. |
| History | 20 sessions of 5 million events each across at least 50 instruments, two currencies and two feeds |
| Portfolios | Five distinct portfolios with shared cash within each portfolio, overnight positions and exposure limits |
| Execution | Four declared scenarios covering ordinary conditions, higher fees, longer execution delays and reduced liquidity |
| Evaluation | Five successive four-session periods. Select on the first three sessions of each period and evaluate on the fourth. |
| Competing requests | 400 historical queries, 300 ten-second backtests, 200 one-hour backtests and 100 full-session backtests from three other workspaces |

For each portfolio, execution scenario and period, run 999 distinct parameter sets over
the three selection sessions. Freeze the winner under a declared ranking and tie rule,
then run that winner once on the held-out fourth session. Specify the starting portfolio
for evaluation and keep it consistent across comparisons.

**5 portfolios × 4 scenarios × 5 periods × (999 selection runs + 1 evaluation run)
= 100,000 runs.** The 1,000 additional requests have separate identities and counts.
The 100 million events describe the unique input history, independent of replay volume.

Include a symbol change, delisting, split, dividend, halt, stale quote, delayed correction
and a missing exchange rate. Require nontrivial order and fill activity in every portfolio.
Record events consumed, orders, fills and output sizes so different builds can be checked
for equivalent work.

### Trial sequence

1. **Controls.** Measure the batch alone and competing requests alone on the same hosts.
   Set the additional arrivals evenly between 10% and 70% of a preliminary batch duration.
   Freeze these offsets. Confirm the batch remains active throughout the arrival interval.
2. **Contention.** Run both together without failure. Keep the arrival schedule independent
   of response times. Compare each class with its control. Keep the batch clock running
   until all 100 evaluation results and their reports are available.
3. **Interruption.** Repeat with the same arrivals. At 40% of the preliminary batch duration,
   disconnect a busy host for 60 seconds. Record its unfinished work. Restore the host and
   account for any late results. Compare against the uninterrupted mixed run. A trial with
   no interrupted work is invalid.
4. **Revision.** After publication, release a corrected input that changes at least one
   simulated execution. Reproduce the original report and run the affected experiments
   under the new revision. Explain the first divergence and any changed selection.
   Report this additional work separately from the original 100,000 runs.

## Release criteria

The following initial thresholds are engineering goals. Revisit them after the first
baseline study through a documented change to the protocol, before evaluating candidates.

| Property | Acceptance target |
| --- | --- |
| Correctness | Every completed run matches its isolated economic result. Every selected variant is reproducible. No future observation changes a prior decision. |
| Completeness | All 101,000 logical requests succeed in each mixed release trial. Zero missing or duplicate outcomes, repeated charges or unauthorized disclosures. |
| Throughput | Under contention retain at least 80% of batch-only throughput on the same capacity. |
| Latency | For each additional request class, mixed p95 completion time is at most 3 times its requests-only p95. |
| Fairness | No continuously ready workspace goes more than 30 seconds without advancing useful work in the failure-free mixed trial, including initial wait. |
| Recovery | After host loss, interrupted work resumes on surviving capacity within 60 seconds. The batch finishes within 1.5 times the uninterrupted mixed duration. |
| Resource limits | No host exceeds its declared limits. Include all supporting processes and disclose any shared infrastructure within the budget. |

Apply latency, throughput and recovery ratios to the median of at least five paired trials.
Report the worst trial as well. Correctness, accounting, fairness and capacity checks apply
to each relevant trial. A scaled-down run can establish functionality but cannot satisfy
the full release criteria.

## Metrics and evidence

- **Batch duration** runs from scheduled submission to the last required result. Divide
  completed batch runs by this interval in seconds for throughput. Report each batch
  separately and the time to drain the entire workload.
- **Latency** starts at scheduled arrival, including admission delay. Report time to first
  service and completion by request type. Record median, p95, p99 and maximum. For
  nearest-rank p95 use the observation at position `ceil(0.95 × count)` in ascending order.
- **Progress** means advancing simulated events, completing a query or producing a required
  result. A status update alone does not qualify. Count work waiting for capacity as ready.
  Report the longest progress gap by workspace and strategy.
- **Cost** includes CPU time, peak resident memory, storage high-water mark, bytes read,
  network traffic and repeated work after interruption. Report counts of successful,
  rejected, cancelled and failed requests even for overload trials.

For performance milestones retain a baseline and two measured revisions. Record the expected
impact before each change. Use at least five paired trials on identical hardware and inputs,
alternating the order of builds. Preserve raw timings, run identities, arrival offsets,
cache conditions, software versions, machine limits and reproduction commands. Report
variation, regressions and all failed trials.

Use independently calculated cases to validate simulation rules before using isolated
runs as the concurrency reference. Compare ordered decisions, fills, charges, positions
and balances. Exclude execution host and elapsed time from economic equality. Freeze the
candidate before a reviewer supplies an independent input seed. Compare equivalent
completed work only.

## Market data

Synthetic sessions are sufficient for all workloads. Record the generator revision and seed.
For each input, retain the source, version, record count, time units and file checksum.
Report synthetic and exchange results separately. Distribute only data permitted by its terms.

**Small public sample.** The [Databento test collection](https://github.com/databento/dbn/tree/main/tests/data) includes [test_data.mbp-1.v3.dbn.zst](https://github.com/databento/dbn/blob/main/tests/data/test_data.mbp-1.v3.dbn.zst). The [MBP-1 field definitions](https://databento.com/docs/schemas/mbp-1) describe trades and changes at the best bid and offer. This file is useful for checking a few records. It is too small to establish performance at scale.

**Exchange samples.** The [NYSE TAQ directory](https://ftp.nyse.com/Historical%20Data%20Samples/TAQ%20NYSE%20BBO/) lists [trades](https://ftp.nyse.com/Historical%20Data%20Samples/TAQ%20NYSE%20BBO/EQY_US_TAQ_NYSE_4_TRADES_20260701.gz) and [best bids and offers](https://ftp.nyse.com/Historical%20Data%20Samples/TAQ%20NYSE%20BBO/EQY_US_TAQ_NYSE_4_BBO_20260701.gz) for July 1, 2026. These are separate files with their own ordering. Consult the [NYSE specifications](https://www.nyse.com/market-data/technical-documents) for the corresponding product. Treat each file as a separate source unless a joint order is established.

**Optional full sessions.** For [Databento XNAS.ITCH](https://databento.com/docs/datasets/xnas-itch), select MBP-1 for AAPL, MSFT, NVDA and SPY, from 04:00 to 20:00 New York time on June 11 and 12, 2024. Check [access and pricing](https://databento.com/pricing) before requesting data. Keep restricted files private.
