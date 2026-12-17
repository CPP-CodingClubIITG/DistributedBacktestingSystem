# Data for the challenge

Use the same market history across the team. A backtest asks what a trading rule would have done if it had seen those events as they arrived.

## What is in a session?

A trade records an exchange of shares. A quote describes the prices and quantities available to buyers and sellers. The best bid is the highest buying price. The best offer is the lowest selling price. A session contains many such events, sometimes with identical timestamps.

## Sources you can use

**Small public sample.** The [Databento test collection](https://github.com/databento/dbn/tree/main/tests/data) includes [test_data.mbp-1.v3.dbn.zst](https://github.com/databento/dbn/blob/main/tests/data/test_data.mbp-1.v3.dbn.zst). The [MBP-1 field definitions](https://databento.com/docs/schemas/mbp-1) describe trades and changes at the best bid and offer. This file is useful for checking a few records. It is too small to establish performance at scale.

**Exchange samples.** The [NYSE TAQ directory](https://ftp.nyse.com/Historical%20Data%20Samples/TAQ%20NYSE%20BBO/) lists [trades](https://ftp.nyse.com/Historical%20Data%20Samples/TAQ%20NYSE%20BBO/EQY_US_TAQ_NYSE_4_TRADES_20260701.gz) and [best bids and offers](https://ftp.nyse.com/Historical%20Data%20Samples/TAQ%20NYSE%20BBO/EQY_US_TAQ_NYSE_4_BBO_20260701.gz) for July 1, 2026. These are separate files with their own ordering. Consult the [NYSE specifications](https://www.nyse.com/market-data/technical-documents) for the corresponding product. Treat each file as a separate source unless a joint order is established.

**Optional full sessions.** For [Databento XNAS.ITCH](https://databento.com/docs/datasets/xnas-itch), select MBP-1 for AAPL, MSFT, NVDA and SPY, from 04:00 to 20:00 New York time on June 11 and 12, 2024. Check [access and pricing](https://databento.com/pricing) before requesting data. Keep restricted files private.

## Common evaluation data

The club can run every milestone on synthetic sessions without purchasing data. Agree on the session size, instruments, event fields, time units and trading rules before comparing submissions. Identify each input by its source, version, record count and file checksum.

Use one set of sessions for development. The reviewer keeps a different set for the final evaluation. Report synthetic and exchange results separately. Never present repeated copies of a tiny sample as a real trading day.

> No purchase is required. Share only material that the club has permission to distribute.

# From a session to a research batch

Each milestone adds a capability to the same C++20 system. Earlier checks remain in force. Demonstrate the new behavior and submit the measurements with each release.

## 01   Preserve a market session

**Deliver** a historical archive that accepts a complete session and returns every original event in source order, including duplicates. Incomplete input must be distinguishable from a valid empty session.

**Show** exact agreement on fields, order, count and session metadata. Report total stored bytes per event, ingestion rate, replay rate and peak memory as session size grows.

## 02   Answer historical requests

**Deliver** event retrieval over arbitrary time intervals and instruments. Include the start time and exclude the end time, using receive time. Preserve source order even when timestamps move backwards.

**Show** results for a miss, equal timestamps, a ten-second interval, an hour and a whole session. Report time to first event and time to complete each request. Report empty responses separately.

## 03   Run one strategy

**Deliver** a backtest for a chosen instrument, interval, strategy and parameter set. Return its ordered decisions, executed trades, cash, position and profit or loss under the club’s agreed trading rules.

**Show** agreement with independently calculated examples, including an unfilled order at the end of a run. Repeated runs must agree exactly. Report elapsed time and events processed per second for short and full sessions.

## 04   Finish a parameter sweep

**Deliver** a batch of 5,000 full-session variations. A researcher must be able to identify each submitted variation and retrieve its individual result and the status of the whole batch.

**Show** that every result agrees with the corresponding solo run. Report time to first and last result, completed runs per second, CPU use and peak memory at several batch sizes up to 5,000.

# From a batch to a shared service

The same system now serves several research teams at once. A result that arrives quickly for one team can still hide a long wait for another.

## 05   Allocate a fixed budget

**Deliver** a scheduler for concurrent submissions from independent researchers. The club sets the CPU, memory and storage limits before the run. Each researcher can see when their work starts, progresses and finishes.

**Show** two simultaneous full-session sweeps of unequal size, then add a third with more expensive strategies. Report completion time by batch, resource use, and the longest time each ready strategy went without progress.

## 06   Stay responsive under load

**Deliver** interactive backtests and historical queries while long runs are in progress. Include requests lasting seconds, minutes, hours and full sessions of market time. New submissions must not indefinitely postpone earlier ones.

**Show** how waiting time and completion latency change for each class as demand rises. Include work on unrelated sessions. Report the impact on total batch time and long-run throughput alongside the latency figures.

## 07   Account for overload and interruption

**Deliver** an explicit outcome for every submission when demand exceeds capacity. Allow a researcher to cancel work. An interrupted run must never appear as a successful partial result.

**Show** what happens during a burst, a cancellation and a worker failure. Reconcile every submitted ID with its final status. Check all completed results, count duplicate outcomes and measure time to return to normal service.

## 08   Operate across machines

**Deliver** one service that can run the same mixed workload across multiple machines. Researchers must be able to retrieve a consistent result even if a machine leaves during the experiment.

**Show** the same workload on one host and on at least two. Report total resources, batch time, latency by class, network traffic and recovery time after losing one host. Identify the workload where extra capacity helped least.

# The final benchmark

Can another team reproduce your claim on a session you have never seen? Submit the results of both workloads below.

## The workload

**Shared desk.** Start two batches of 4,000 and 1,000 full-session runs on different sessions. During the run, add 100 one-minute, 100 one-hour and 100 full-session backtests, plus 100 historical queries. Include strategies with unequal processing costs.

**Interactive demand.** Submit 5,000 full-session variants of one strategy on session A. Add 100 ten-second backtests, alternating between sessions A and B. Use nonempty windows. Repeat with the long jobs split across many strategies.

For both tests use four cores on one host. Fix arrival times from a busy preliminary run. Repeat on the declared multi-host budget for milestone 08.

## What the numbers mean

**Batch performance.** Measure elapsed time from scheduled batch arrival to the last result. Divide completed long jobs by that duration for throughput. Also report when the entire workload finishes.

**Responsiveness.** Measure from scheduled arrival, including any wait before admission. Report time to first service and completion by class. For 100 requests, p95 is the 95th time in ascending order. Include the median and worst wait too.

**Fairness and cost.** Report each strategy’s longest gap without progress while ready, including initial wait. Include CPU time, peak memory, archive size and the number of completed, rejected, cancelled and failed requests.

## Evidence for every performance claim

For each milestone, keep a baseline and two measured revisions. Before each revision, record the expected change. Run each comparison at least five times on identical work and hardware. Save raw timings, input identities, machine limits, settings and build revisions. Show the spread and one trade-off.

Freeze the submission before the reviewer supplies the unseen workload. Compare equal completed work. Incorrect results, missing submissions or exceeded budgets invalidate a performance claim. Report regressions too.

> At the demo, show when each batch finished, who waited longest and what each result cost. A reviewer must be able to repeat the comparison from a clean copy.

# Working as a team

Form five groups of five or six students. Everyone contributes to the same release. Each group is responsible for one question. You decide how to design and divide the implementation.

## Five groups, one demonstration

**Market history.** Can a researcher recover the exact events behind any result? Measure accuracy, storage cost and retrieval speed.

**Simulation.** Would the same strategy have made the same trades in isolation? Define the trading rules and compare results with independent examples.

**Batch execution.** How much work can the desk finish with the resources it has? Run the large experiments and account for resources used by each run.

**Scheduling.** When several teams compete, whose work progresses and who waits? Test fairness and response times under contention.

**Service reliability.** What does a researcher see when demand spikes or a machine disappears? Test failure scenarios and lead the end-to-end demonstration.

## Using coding agents

Each member takes one small task through a full review cycle. Write down the behavior you need, ask an agent for a bounded change and examine its work. Run an independent check. Give the agent the observed failure or measurement and review its revision.

Bring the original request, a short diff, the check you ran and one decision you made about the agent’s output. Keep credentials and restricted data out of prompts. You are responsible for explaining every change you submit.

## What each student defends

Show one C++20 contribution. Explain who owns the data it touches, what can go wrong and where the machine spends time. Use a measurement from the integrated system. A member of another group must be able to repeat your check.

> Rotate the presenter and independent reviewer each milestone. At the final demo, the reviewer changes one workload condition. Predict the effect before seeing the numbers, then account for the difference.
