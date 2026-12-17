# Distributed Backtesting System

**Build a backtesting engine that shares the cost of reading market data while giving each strategy a fair turn on the CPU.** A researcher submits 5,000 full-session parameter variants. While they run, a colleague asks for ten seconds around one trade. Can the engine deliver that answer promptly, keep the sweep moving, and produce the exact trades each run would make in isolation?

The central archive makes both goals possible and puts them in tension. Running jobs that need the same compressed block together can save a decode. Waiting for more of those jobs can delay a strategy that needs a different block. The engineering decision is how long to wait and when to switch. Start on one host with a fixed thread pool so that the costs of reading, decoding and scheduling can be measured separately.

| Part | What to build | What to measure |
| --- | --- | --- |
| 1. Archive and replay | Compress a session once, preserve feed order, and decompress on demand. | Compression ratio, build throughput, replay throughput, and time to seek. |
| 2. Backtest one strategy | Stream a chosen time window into a simple, deterministic simulator. | End-to-end runtime and events processed per second, with identical fills and P&L across repeats. |
| 3. Schedule thousands of runs | Schedule new and resumed jobs on a fixed worker pool. Batch work that needs the same archive data. | Repeated reads and decodes, throughput, queue delay, and per-strategy progress. |

[Problem statement (PDF)](../output/pdf/market-data-storage-problem-statement.pdf) · [Learning path](LEARNING_PATH.md)

## Part 1. Build the archive and reader

Start with a small synthetic fixture and a native Databento MBP-1 recording containing trades and changes to the best bid and offer. Keep the source identifier, schema version, symbol mapping, and record count alongside the archive. These let a client interpret an instrument ID and let a developer trace a discrepancy back to its source.

Expose four operations through a command-line tool. **Build** ingests the recording. **Replay** streams complete events to a client. **Seek** returns the records in a time window. **Verify** checks the stored session against the recording. For example, selecting a trade received at 13:30:05 UTC requests records from 13:30:00 inclusive to 13:30:10 exclusive, even if two trades share the selected timestamp.

The following commands illustrate the proposed interface. Use C++20 with Databento’s C++ library for the first reader. A sequential archive and a linear window scan are enough to exercise the whole path. Stream the input in bounded chunks and check replay and lookup against a hand-worked fixture. [Databento C++ library](https://github.com/databento/databento-cpp)

```bash
tickstore build --input data/session.dbn.zst --format dbn --layout sharded --output archives/dbn
tickstore replay --archive archives/dbn --output replay.dbn
tickstore seek --archive archives/dbn --center 2024-06-11T13:30:05Z
tickstore verify --input data/session.dbn.zst --archive archives/dbn
```

## Data contract

### What counts as an event

One event is one decoded MBP-1 record, including its header fields and its one bid/ask level. Use the field mapping below in the first implementation. Pin the input DBN version and check the header and record layout up front. A source with an additional record field or extension requires an explicit update to the mapping and both readers before those records can be archived.

| Fields | Logical type in both readers |
| --- | --- |
| `rtype`, `depth`, `flags`, `action`, `side` | `std::uint8_t`. Keep action and side as their original byte values and preserve all flag bits. |
| `publisher_id` | `std::uint16_t` |
| `instrument_id`, `size`, `sequence`, `bid_sz_00`, `ask_sz_00`, `bid_ct_00`, `ask_ct_00` | `std::uint32_t` |
| `ts_event`, `ts_recv` | `std::uint64_t` Unix nanoseconds |
| `ts_in_delta` | `std::int32_t` nanoseconds |
| `price`, `bid_px_00`, `ask_px_00` | `std::int64_t` in units of `10^-9` |

Retain raw sentinel values for undefined timestamps and prices. Preserve the original DBN metadata and symbol mappings needed to interpret the records. DBN’s structural record length follows from the validated schema and version. [MBP-1 field definitions](https://databento.com/docs/schemas/mbp-1) · [Databento field conventions](https://databento.com/docs/conventions/common-fields-enums-types)

### Replay order and seek behavior

- **Replay** emits every record in decoded source order. Assign a zero-based ordinal at the input boundary. Row position can represent the ordinal when the archive preserves input order. If storage rearranges the rows, retain the information needed to reconstruct that order.
- **Seek** takes a UTC center timestamp `T` and returns full records with `T - 5 s <= ts_recv < T + 5 s`, in source order. The first match is the qualifying event with the smallest source ordinal. `UNDEF_TIMESTAMP` remains in replay and is excluded from time-window matches. An empty window completes successfully with zero events.
- **Verify** compares each archive with an independent reference decode of the frozen source. Stream an ordered SHA-256 digest over a documented field sequence and fixed-width little-endian values. Compare event counts and source metadata too. On a mismatch, report the first differing ordinal and field by streaming both inputs side by side. On small fixtures, compare every event directly as well as the digest. For seeks, use a simple linear filter on the original input to derive the expected ordered records, including the first match and any misses.

Add fixtures with exact duplicates, equal timestamps across blocks, backward timestamps, a negative `ts_in_delta`, high-bit unsigned values, undefined values, and records exactly on both window boundaries. Include empty input, an empty result, a partial final block, and truncated or malformed input. Check that an archive reader reports invalid or missing data and that `verify` detects mismatches when records differ.

## What we’re trying to compare

How much storage does a session need, how fast can a reader replay it, and how long does a user wait after selecting a trade? Use a **sequential DBN + Zstandard stream** as the reference. Compare it with **indexed DBN shards** and **Parquet + Zstandard row groups**. Smaller groups can save reads during a lookup and also add metadata to the archive. Measure all three effects on the same records.

Implement the second adapter with the Apache Arrow C++ Parquet reader and writer. Give both adapters the same event interface and have the benchmark call their ordinary replay and seek paths. The single-core run fixes the CPU budget for this comparison. A playback service can run independent readers on multiple cores. [Apache Arrow C++ Parquet guide](https://arrow.apache.org/docs/cpp/parquet.html)

```bash
tickstore build --input data/session.dbn.zst --format parquet --rows-per-chunk 65536 --zstd-level 3 --output archives/parquet
tickstore verify --input data/session.dbn.zst --archive archives/parquet
tickstore bench --archive archives/parquet --queries bench/queries.jsonl --output results/parquet.jsonl
```

### Inputs for the comparison

| Dataset | Use | How to get started |
| --- | --- | --- |
| Synthetic MBP-1 fixtures | CI, boundary cases, and laptop development | Generate a tiny, hand-checkable archive and a seeded larger stream. Check in the generator and expected outputs. Use the upstream compressed MBP-1 fixture as an independent decoder check. |
| Native Databento `XNAS.ITCH`, schema `mbp-1` | Storage comparison | Use June 11, 2024 for tuning and June 12, 2024 for held-out confirmation. Begin with `AAPL,MSFT,NVDA,SPY`. Run the same test with `ALL_SYMBOLS` for the all-market result when access and disk space permit. |
| NYSE TAQ trades and best bid/offer samples | Real-data ingestion exercise | Start with `EQY_US_TAQ_NYSE_4_TRADES_20260701.gz` and `EQY_US_TAQ_NYSE_4_BBO_20260701.gz`. Use the matching specification and verify every column and each file's delivered order. |

MBP-1 covers trades and changes at the best bid and offer (BBO), with top-level sizes and order counts. Use one native DBN source stream per session and symbol scope. Request the full Day Session on both dates, **04:00 inclusive to 20:00 exclusive in `America/New_York`**, by receive time. For June 11 that is `2024-06-11T08:00:00Z` through `2024-06-12T00:00:00Z`. Use no record limit. Record the exact request, delivery date, DBN version, schema, symbol scope, file SHA-256, and source record count in a manifest. If Databento supplies multiple parts for a session, establish the provider's stream order from its manifest before using them. [MBP-1 schema](https://databento.com/docs/schemas/mbp-1) · [XNAS.ITCH dataset](https://databento.com/docs/datasets/xnas-itch) · [Historical range API](https://databento.com/docs/api-historical/timeseries/timeseries-get-range) · [Nasdaq system hours](https://www.nasdaq.com/nasdaq-system-hours-of-operation)

Estimate the Databento request cost and disk needs before downloading. Keep vendor inputs and generated archives local unless their terms allow sharing. Publish synthetic fixtures, acquisition instructions, source identifiers and checksums, and aggregate benchmark results in the repository. Confirm a reversible mapping for every TAQ field and a documented source ordering rule before extending the DBN comparison to TAQ. The two NYSE sample files are a starting point for testing separate trade and quote parsers. [Databento pricing and data licensing](https://databento.com/pricing) · [Upstream MBP-1 fixture](https://github.com/databento/dbn/blob/main/tests/data/test_data.mbp-1.v3.dbn.zst) · [NYSE TAQ sample directory](https://ftp.nyse.com/Historical%20Data%20Samples/TAQ%20NYSE%20BBO/) · [NYSE technical documents](https://www.nyse.com/market-data/technical-documents)

#### Acquire the first session

With the Databento Python client installed and `DATABENTO_API_KEY` set, use the following request to estimate the first session's cost. [Databento Historical API](https://databento.com/docs/api-historical) · [Databento Python client](https://github.com/databento/databento-python)

```python
import databento as db

client = db.Historical()
request = {
    "dataset": "XNAS.ITCH",
    "schema": "mbp-1",
    "symbols": ["AAPL", "MSFT", "NVDA", "SPY"],
    "start": "2024-06-11T08:00:00Z",
    "end": "2024-06-12T00:00:00Z",
}
print(client.metadata.get_cost(**request))
```

Use the same `request` with `client.timeseries.get_range(**request, path="data/session.dbn.zst")` once ready to fetch. Create the `data/` directory first. Shift both UTC timestamps forward one day for June 12. For a large `ALL_SYMBOLS` request, use a batch job with DBN encoding and Zstandard compression. [Databento batch submission](https://databento.com/docs/api-historical/batch/batch-submit-job)

### DBN + Zstandard

1. **Whole-day baseline.** Encode one ordinary DBN stream with the reference writer and Zstandard level 3. Replay sequentially. Use a linear scan and the exact seek predicate as its lookup baseline. Include this result so the value of an index can be measured against a simple implementation.
2. **Indexed baseline.** Write consecutive chunks as individually decodable `.dbn.zst` shards. Keep a small ordered index with each shard's path, first ordinal, record count, and minimum/maximum defined `ts_recv`. Keep the metadata in the shard files and count those bytes. Open candidate shards in source order and apply the record predicate after decoding.
3. **Potential improvement.** Try a single file with one DBN metadata header followed by independently compressed Zstandard frames ending on record boundaries. Index the frame offsets and compressed lengths alongside the ordinals, counts, and timestamp ranges. Use a version-aware record decoder for seeks and test that the whole file still decodes with the upstream reader. This can reduce repeated headers and file opens. [DBN decoder source](https://github.com/databento/databento-cpp) · [Zstandard frame specification](https://github.com/meta/zstd/blob/dev/doc/zstd_compression_format.md)

### Parquet + Zstandard

Use non-null integer columns with the appropriate logical widths and unsigned annotations. Embed the source metadata or include a companion file and count its size with the archive. [Parquet logical types](https://parquet.apache.org/docs/file-format/types/logicaltypes/)

Write the same input rows in order, one column per logical field, with Zstandard on the pages. Start with level 3, a maximum of 65,536 rows per row group, and enabled `ts_recv` row-group statistics. Use the footer to prune row groups and give the replay reader all columns. Assemble complete events in row order inside the timed reader. Keep the mapping for unsigned fields explicit and verify that statistics, filters, and readers agree on unsigned ordering. [Parquet file format](https://parquet.apache.org/docs/file-format/) · [Parquet integer logical types](https://parquet.apache.org/docs/file-format/types/logicaltypes/)

Next try smaller row groups, dictionary encoding on low-cardinality columns, and delta encodings on suitable integer columns. Test page indexes with a reader that actually uses them, then measure pages and bytes read. Settings that write an index alone may add bytes without reducing I/O. The row-group baseline remains a useful reference point. [Parquet encodings](https://parquet.apache.org/docs/file-format/data-pages/encodings/) · [Parquet page index](https://parquet.apache.org/docs/file-format/pageindex/) · [Parquet C++ reader](https://arrow.apache.org/docs/cpp/parquet.html)

### Correct pruning in both formats

For `[start, end)`, a block with trusted bounds can be skipped if `max < start` or `min >= end`. A missing bound makes the block a candidate unless it is known to contain no defined timestamps. Visit candidates in source order and apply the exact predicate. With out-of-order timestamps, a record at or above `end` can be followed by a match. Use binary search over block bounds only when construction verifies the required monotonicity across the archive. An index for overlapping ranges must return candidates by source ordinal.

For example, take consecutive blocks with receive times `[90, 121]`, `[117, 109]`, and `[110, 150]`. The first block is a candidate because its min/max spans `[108, 118)`. It yields zero events after filtering. The next two blocks yield `117, 109, 110` in source order. The first hit is `117`.

### Running the comparison

Every timed configuration must pass verification. For a comparison, use the same source hash and event count, query list, common sink, CPU core, and cache condition. Keep acquisition, encoding, fixture preparation, full verification, and result serialization outside the read timers.

| Metric | Measurement |
| --- | --- |
| **Compression ratio and build rate** | Divide the byte length of the same uncompressed source DBN stream by the complete archive size, including its index. Report input events per elapsed second for the build separately. On a corpus larger than memory, record its size and peak resident memory during build and replay. |
| **Bytes per event** | Divide the sum of logical archive file lengths by source event count. Include the payload, embedded indexes, footer, and any sidecar, mapping, dictionary, or manifest the reader needs. Count shared serving metadata once per standalone archive. Exclude input files and experiment logs from the sum. Record index bytes as a breakdown when measurable. |
| **Replay events/s/core** | Time from just before opening the archive to the final event being consumed and end-of-stream confirmed. A single active worker on one CPU core reads every record and hands all fields to the same lightweight, observable sink. Divide the verified record count by elapsed wall seconds. Use the median of seven trials. |
| **Seek time to first matching event** | Time from submitting the window to the reader until the first complete matching event reaches the sink. Include index or footer lookup, input reads, decompression, filtering, and materialization performed after submission. The headline figure is warm-session **p95** in microseconds. Also report p50, p99, empty-window completion, and time to consume the full window. |

Use a monotonic clock and time inside the CLI. For replay, consume every field in the same lightweight checksum so the compiler cannot discard work and both paths pay the same sink cost. Print or store the sink result after timing. Measure the sink on already decoded records as a diagnostic if it dominates. Use the slower, full ordered digest for verification. For seek, record the first-hit timestamp at the consumer, then let the same query finish to measure full-window completion. Verify its output against the oracle outside the timing run.

### Sample and run the workloads

1. **Build a fixed query list for each source.** Use seeded sampling from real events' defined `ts_recv` values, 250 per band in Eastern time. Use `09:30–10:00` for open, `11:30–13:00` for midday, `15:30–16:05` for close, and `04:00–09:30` plus `16:05–20:00` for extended hours. Treat each band as half-open. Record the sampler, seed, source checksum, and query-list checksum. Use 100 verified empty windows for misses. For example, choose quiet gaps or windows wholly outside the input session. Label runs with fewer available samples.
2. **Create a reference set.** Use the oracle to record expected counts, first ordinals, and ordered-result digests. For large inputs, batch this into one source pass. Sort the query starts and use them to find the fixed-width windows that may contain each incoming record, then apply the exact predicate and update each matching query in source order. Check the batched oracle against the simple linear filter on fixtures and selected real windows. Generate query files and answers locally where required by the dataset terms.
3. **Run on one benchmark machine.** Use a release build, local SSD, one pinned CPU core with the sibling idle if applicable, and one active worker for both readers. Disable parallel decoding, prefetch workers, and other library workers for the headline runs. Log CPU model, RAM, OS/kernel, filesystem, SSD, CPU policy, compiler, and package and codec versions. A laptop can run the same protocol for development.
4. **Control cache state.** For warm replay, pre-read the complete encoded archive into the OS page cache and start with a fresh reader. For warm-session seek, open the reader, load serving metadata, and warm the encoded files. Keep metadata resident and discard prior decoded events and query results. Also measure fresh-reader seek, starting the clock before open, with a warm OS cache. For cold replay and fresh-reader seek, evict the archive files on a dedicated benchmark host and check residency or disk-read counters. Start each cold operation with its own reset. Use the same fixed subset for all cold seeks if resetting per query is expensive. Label the regime used and report verified warm figures only when the compared files fit in cache. [Linux page cache controls](https://docs.kernel.org/admin-guide/sysctl/vm.html#drop-caches)
5. **Repeat and retain raw samples.** Alternate configuration order and use the same seeded query order within paired trials. Run one unreported warm-up and seven measured replays per configuration, then five measured warm seek trials per configuration. Pool the equal-size hit trials for nearest-rank percentiles and publish the range of the individual trial p95 values. Report miss and cold sample counts with their results. Save the raw elapsed times and reader settings so others can recompute the statistics.

Record peak memory, build time, and bytes read when available. They help explain a result. For example, a smaller row group might reduce I/O per seek while duplicating metadata and hurting compression. For a replay that appears CPU-bound, compare decoder samples and counters to see whether the time goes into decompression, copying, or constructing full rows.

### Experiments with the archive layouts

Start the indexed formats at 65,536 rows per shard or row group and Zstandard level 3. Sweep `{8,192, 65,536, 262,144}` rows and levels `{1, 3, 9}` on the tuning day. Include a Parquet reader using its native row-group statistics and a whole-day DBN archive as the sequential reference. For a large session, a repeated linear seek from the start of the DBN archive can be expensive. A fixed subset of 10 hits per band and 10 misses is enough for a diagnostic comparison. Run that subset on the indexed readers too and report those timings alongside the main experiment with the sample count. Compare configurations on the full query list when drawing conclusions about all three metrics.

Use the same Zstandard version where practical and record the versions actually used. Let each format use native lossless encodings and reader optimizations. Change one factor at a time when diagnosing an effect. Once the baseline grid is reproducible, test the following hypotheses.

| Experiment | Evidence to look for |
| --- | --- |
| Replace DBN shards with independent frames in one file | Count fewer file opens and repeated header bytes. Confirm ordinary sequential DBN readers still read the resulting stream. |
| Cap group or frame size using both rows and time span | Check whether small early reads help during bursts. Compare index overhead and compression across the whole session. |
| Enable Parquet page pruning or tune the size of reader batches | Count compressed pages and bytes accessed before the first match. Compare the effect on full-row replay. |
| Reuse input and output buffers | Profile allocations and copying. Check whether the replay rate improves at the same archive size. |

Store one result per configuration and session with the following information. Plot bytes/event versus replay events/s/core, and show seek p95 beside each point or in a companion plot. Label points with the layout, compression level, and chunk size, and give the underlying results as CSV or JSONL.

| Result group | Fields to record |
| --- | --- |
| Run identity | Source checksum and event count, query-list checksum, commit, toolchain, machine, cache regime |
| Archive settings | Format and layout, Zstandard version and level, chunk and batch sizes, page and index settings |
| Main results | Total bytes, bytes/event, trial replay rates, seek hit count and p50/p95/p99, order and field verification status |
| Diagnostics | Miss and full-window latency, fresh-reader and cold latency when measured, peak memory, build time, bytes read |

Use the June 11 session to choose settings, then run those settings on June 12. Look for changes larger than the variation between repeated trials. Explain which layout suits continuous playback and which suits frequent jumps to a selected trade. The KX studies provide examples of compression and market-data workloads. [KX compression case study](https://code.kx.com/q/kb/compression/fsicasestudy/) · [KX NYSE TAQ benchmark](https://github.com/KxSystems/NYSETAQBenchmarks)

## Part 2. Backtest one strategy over a time window

A run specifies the archive revision, instrument, receive-time interval `[start, end)`, strategy version and parameters. Generalize Part 1's window reader to arbitrary endpoints and keep the ten-second seek as a convenience. Start each run flat with a stated cash balance and empty strategy state. Stream matching events in feed order. A strategy sees one event at a time and carries its state across archive blocks.

Start with a one-unit limit on position. When flat, submit a buy if the displayed offer is at or below a configured entry price. When long, submit a sell if the bid is at or above the exit price. Allow one pending order. For the first simulator, fill a pending buy at the next valid offer with at least one unit displayed, or a sell at the next valid bid with sufficient size, strictly after its decision ordinal and within the window. Process that fill before evaluating the current event. Use zero fees and slippage for the fixture. Expire pending orders at the end and mark an open long at the last valid bid observed in the window. Report an unavailable mark if the window supplies none.

For a hand check, start with 1,000 in cash and thresholds 100 and 102. Feed four successive bid/offer pairs of 98/99, 99/100, 102/103 and 101/102. The first event triggers a buy, the second fills it at 100, the third triggers a sell, and the fourth fills it at 101. The run ends flat with 1,001 in cash. End the window just before the fourth event and the sell expires with one unit still held. Compare decisions, fill ordinals, cash, position and P&L with this fixture before timing short and full-session runs. Time archive open through final result and report matched events per second.

## Part 3. Share compute across thousands of strategy runs

Multiple producers submit jobs to one bounded, multi-producer/multi-consumer work queue. Newly submitted jobs and unfinished jobs ready to resume compete for the same fixed pool of workers. Define the metadata each queue entry needs to identify the run and strategy, its parameters, archive revision, instrument and time window. For a resumed job, the entry must also identify the next unread event and the saved strategy and simulator state. A queue entry may reference that state. Each run has one active owner and must resume correctly even on a different worker.

**Batching objective.** Suppose 100 ready jobs need different slices of the same compressed block and one needs another block. Aim to read and decompress the shared block once for the jobs that can use it together. Skip archive regions that cannot contain matches. Each job still consumes its own matching events exactly once, in feed order. Jobs may start or finish inside a block or resume partway through it. The job on the other block must continue making progress even if new jobs keep arriving for the popular block. Choose what locality and waiting-time metadata to track, how to form a batch, and when to dispatch it.

**Scheduling objective.** Share a fixed CPU and memory budget across strategies, including when one producer submits many parameter variants or one callback costs more per event. Define how admission, yielding and resumption work when the queue is full. Use run-to-completion FIFO as a baseline. Per-strategy round robin and CPU-time-based scheduling are candidate comparisons. State how fairness is measured and how shared read and decode costs enter the accounting.

**Evaluation.** Use the same archive, worker count, memory budget, cache conditions and seeded arrival trace. Compare the proposed scheduler with FIFO, then run the proposed scheduler with and without shared reads and decoding to isolate the effect of batching.

| Workload | What to check |
| --- | --- |
| Identical windows | Count archive blocks read, bytes read and block decodes. Compare those counts with the distinct blocks needed and the independent-reader baseline. |
| Partially overlapping windows | Mix new jobs and jobs resuming inside a shared block. Compare each job’s ordered decisions, fills and final state with its isolated Part 2 run. |
| Disjoint windows | Measure batching overhead and how long a job waits for data that no other ready job needs. |
| Mixed arrivals under contention | Submit a short run on a different window during a burst of thousands of long runs. Include a large parameter sweep and both cheap and expensive callbacks. Measure whether the short job starts promptly and each runnable strategy keeps progressing. |

Report completed jobs/s, total elapsed time, peak memory, p95 time from submission to first service and to completion by job class, per-strategy CPU share, and longest wait between turns. Report read and decode counts separately so a warm file cache cannot hide repeated decompression. Explain where batching saves time and where waiting to form a batch costs more than it saves.

### A reproducible contention benchmark

Use this reference workload for the portfolio demonstration. A smaller run of the same generator is enough during development. Freeze two session inputs, an indexed layout and a job manifest containing the seed, job and strategy IDs, parameters, session, instrument, endpoints, and scheduled arrival offset. The full demonstration can run on seeded synthetic sessions. Report measurements on native recordings separately.

| Stage | Reference workload |
| --- | --- |
| Configure | Start with four workers, two producers, and fixed queue and decoded-cache capacities. Count readers and decoder threads in the CPU budget. Record the machine and configured limits. |
| Offer work | At time zero, producer A offers 5,000 full-window variants of one strategy on session A. Producer B offers 100 ten-second jobs of a second strategy at fixed offsets. Alternate between a window in A and a window in session B, whose blocks the sweep cannot reuse. Each short job's input should contain events. |
| Set the arrival times | Use a separate FIFO pilot to choose the interval during which all workers are busy and the sweep is unfinished. Space the 100 arrivals evenly in that interval, save the offsets once, then replay them unchanged for every policy. Record the outstanding work at each arrival so a change in saturation is visible. |
| Vary the workload | Repeat with the same long jobs spread over thousands of distinct strategy IDs. Run identical, partially overlapping and disjoint window cases. Add a deterministic expensive callback to a fixed subset and verify its own isolated result. |

Use **FIFO with independent reads**, **per-strategy turns with independent reads**, then **the same turns with shared decoded blocks**. Keep slice and admission settings fixed in the last two cases. To measure locality-aware dispatch itself, add a fourth run allowing bounded reordering for locality with the same shared cache. Sweep one knob at a time, such as slice size or maximum wait to form a batch. Treat a parameter sweep as one strategy for CPU accounting.

For each job, record scheduled arrival, admission, first service and completion on a monotonic clock. Count blocking before admission in user-visible wait. Give resumptions a path to make progress even at full capacity. Drain the trace, reconcile offered and terminal job counts, and report rejects or retries. Compare performance on the same completed work. For each repeat, sort the 100 short-job completion latencies measured from scheduled arrival and report the 95th value. Report long-job throughput as completed long jobs divided by elapsed time from the first scheduled arrival until the last long job finishes. Also report block-decode count and peak resident memory. Report total drain time and the longest gap without service for each continuously ready strategy, including its initial wait. Split callback CPU by strategy and report shared decoding CPU separately.

Pick settings on a tuning trace. Freeze them, rerun on a held-out session or independent synthetic seed, and show variation across at least five paired repeats. Plot **short-job p95 completion versus long jobs per second** with policy, slice size and memory budget labeled. Decide which measured configuration you would operate and describe a workload where you would choose differently.

### What a reviewer can reproduce

The first demonstration can run entirely on a laptop. Archive the four-quote fixture, run the strategy alone, pause it with a pending sell, and finish it on another worker. Show matching ledgers. Then replay a small contention trace with a worker timeline showing which strategy ran and which block it needed. Include a command that regenerates both the timeline and the comparison from a clean checkout.

For the full result, publish the generator, trace, configuration, raw timings and one plot with a short explanation of the bottleneck. Tie a résumé claim to a measured comparison. A suitable sentence after measurement is “Built a C++ backtester that ran [N] jobs over [data volume] on [cores]. Sharing decoded blocks changed decodes from [A] to [B] and short-job p95 from [C] to [D] at [long jobs/s].” Use the actual direction of change and link the reproducible run.

## Stretch features

- **Interactive playback.** Connect a chart and trade list to the reader. Give a selected trade its source ordinal so the viewer can identify it among trades with identical timestamps. Pause, step one event, or change playback speed using the same ordered stream.
- **Trade review.** Overlay simulated fills on the market chart. Keep the decision and fill ordinals so selecting a fill can show the surrounding window and the market information available when the strategy acted.
- **Concurrent playback.** Give each client its own cursor over a shared immutable archive. Test two clients by pausing or seeking in one while the other continues its session.

## Contributing

### Starter issues

Each row can be opened as an issue. Members can pair on the first patch or take an issue from a different track to review it.

| Suggested issue title | Entry point | Example check |
| --- | --- | --- |
| Generate a hand-checkable MBP-1 fixture | First issue | Include tied and backward timestamps, a duplicate, an undefined value, and expected queries across a chunk boundary. |
| Document provenance and record fields | First issue | Check the field table against upstream and write a sample source manifest with the scope, exact request, version, count, and checksum. |
| Implement the linear window oracle | First issue | Return the correct ordinals and full rows for a hit, a miss, and both interval endpoints. |
| Add fixture tests to CI | First issue | Format, lint, and test on a clean checkout using only checked-in or generated fixtures. |
| Write and replay the whole-day DBN archive | C++ | Produce a reference-readable archive and match source metadata, count, and digest. |
| Write and replay Parquet with all MBP-1 fields | C++ | Provide all typed columns and match original metadata, count, and digest in source order. |
| Add DBN shard seeks | Indexing | Match the oracle on ties, misses, and overlapping timestamp ranges. Show that a noncandidate shard is skipped. |
| Prune Parquet row groups | Indexing | Match the oracle and show the footer statistics actually prevent noncandidate reads. |
| Time replay and seek with a common sink | Benchmarking | Produce per-trial results and demonstrate that both backends follow the same timer boundaries. |
| Plot the baseline frontier | Analysis | Recompute bytes/event, replay rate, and p95 from raw samples. Identify dominated points and explain one trade-off. |
| Parse NYSE TAQ trades and quotes | Data ingestion | Document the format version, keep every field, and prove exact per-file row preservation on a reproducible sample. |
| Backtest a selected time window | Simulation | Match the four-event fill ledger and verify that moving the end boundary expires the pending sell. |
| Resume a backtest after a slice | Scheduling | Yield between every pair of events. Match the uninterrupted ledger and final state. |
| Measure archive reuse across backtests | Batching | Compare independent and batched reads on identical, partially overlapping and disjoint windows. Match every run to its standalone ledger. |
| Compare scheduling policies under load | Benchmarking | Submit a late short run during a parameter sweep. Measure its wait and each active strategy’s CPU share on the same worker budget. |

### From issue to pull request

1. Pick an issue, agree on its acceptance check in the thread, and create a branch or fork. Include a tiny reproducible example for bugs. Discuss changes to the schema or benchmark contract in the issue before implementing them.
2. Make the smallest patch that completes the issue. Check changed C++ files with clang-format and clang-tidy. Run `cmake -S . -B build -DCMAKE_BUILD_TYPE=Release`, `cmake --build build`, and `ctest --test-dir build --output-on-failure` once the repository setup is in place. Include a focused regression check for a behavior change.
3. Link the issue in the pull request. Include what changed, verification commands, and the observed outcome. For a performance change, attach the before/after configurations, machine, corpus hash, cache state, raw results, and any trade-offs. CI runs correctness fixtures and a benchmark smoke run. Headline speed comparisons use the designated benchmark machine.
4. Ask a member from another track to review the invariants and reproducibility. Merge after the issue's acceptance check passes and the reviewer can follow the evidence. [GitHub guide to contributing to a project](https://docs.github.com/en/get-started/exploring-projects-on-github/contributing-to-a-project)
