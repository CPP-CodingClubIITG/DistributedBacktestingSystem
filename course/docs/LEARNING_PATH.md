# Distributed Backtesting System learning path

Start with a user action. Someone selects a trade from yesterday and asks to replay the five seconds on either side. To support that action, learn to decode trades and quotes, preserve their order in an archive, and retrieve the right records. Then use that archive for a single backtest and for competing strategies whose windows may overlap. The exercises below can use a tiny synthetic fixture on a laptop. [Project guide](PROJECT_GUIDE.md) · [Problem statement (PDF)](../output/pdf/market-data-storage-problem-statement.pdf)

## Part 1. Follow a trade through the archive

Pick one trade in your fixture. Record its symbol, exact price, receive timestamp, and position in the feed. Decode the fixture, write an archive, and replay it. Locate that same trade in the output and check its neighbors. Then use its receive time to select the ten-second window. You can use the expected records from this exercise when implementing a reader or connecting a viewer.

### Market data, precision, and order

Learn the best bid and offer, a trade versus a quote update, and the purpose of price, size, and order count. Inspect `ts_event` (exchange event time), `ts_recv` (capture receive time), `sequence`, and the flags. Capture time chooses window membership. The source ordinal chooses replay order. Understand why some fields can be raw sentinel values and why integer prices and timestamps matter. [Databento MBP-1 schema](https://databento.com/docs/schemas/mbp-1) · [Databento field conventions](https://databento.com/docs/conventions/common-fields-enums-types)

**Exercise.** Make a table of five invented events with two symbols, a tie in `ts_recv`, a backward `ts_event`, and a price of `123.450000001` stored as `123450000001`. Mark their input ordinals. Predict the replay and window result by hand. Try passing adjacent integer nanosecond timestamps near `1_700_000_000_000_000_000` through a `float64` and explain what information is lost.

### Ingest a real trade and quote sample

Learn to read a feed specification alongside a sample. Check field widths, decimal scale, missing values, and the timestamp convention. Stream gzip input a row at a time and record the source filename and input ordinal with a failing row. [NYSE TAQ sample directory](https://ftp.nyse.com/Historical%20Data%20Samples/TAQ%20NYSE%20BBO/) · [NYSE technical documents](https://www.nyse.com/market-data/technical-documents)

**Exercise.** Decode the first 100 data rows of each NYSE sample in the guide, preserving every logical field. Count trades and quotes and show how you would reconstruct any row. Explain which values can be parsed with integer arithmetic and which fields would need special treatment before a DBN mapping could be reversible.

### Binary records, C++, and Zstandard

Learn signed and unsigned integer widths, little-endian bytes, record boundaries, and buffered streams. In C++20, use fixed-width integers for fields, RAII for buffer ownership, and `std::span` for views whose lifetime ends before the buffer is reused. Use the DBN library to read the metadata and record loop. Learn that a Zstandard frame is independently decompressible given its required dictionary, and that changing how often frames reset changes compression and seek cost. [C++ Core Guidelines](https://isocpp.github.io/CppCoreGuidelines/CppCoreGuidelines) · [Databento C++ library](https://github.com/databento/databento-cpp) · [Zstandard frame format](https://github.com/meta/zstd/blob/dev/doc/zstd_compression_format.md)

**Exercise.** Inspect the upstream MBP-1 fixture with the DBN CLI or a few lines using the library. Print a count and a handful of raw fields. Use the same decoder on a fixture you write yourself. Compare every replayed record with its input, including duplicates and undefined values.

### Range indexes and correctness tests

Learn half-open intervals, candidate pruning, binary search under a monotonicity invariant, and differential testing against a simple reference implementation. A block's min/max range establishes whether the whole block can be skipped. The record predicate decides which events actually match.

**Exercise.** Use the miniature archive below. Times are seconds relative to a common origin. For `[108, 118)`, write the returned ordinals and identify the first match. Then design a truncated-block or missing-index test that can distinguish a read error from an empty window.

| Block | Source ordinals | Receive times |
| --- | --- | --- |
| A | 0, 1 | 90, 121 |
| B | 2, 3, 4 | 117, 109, 108 |
| C | 5, 6, 7 | 118, 110, 110 |
| D | 8, 9 | undefined, 150 |

Check your result against ordinals **2, 3, 4, 6, 7**. Ordinal **2** is first. Block A overlaps the window in its statistics and produces zero hits after decoding. Block D can be skipped because its only defined timestamp is 150. An index that scans the records in order must still find ordinal 6 after seeing 118 at ordinal 5.

## What we’re trying to compare

Once replay and lookup agree with the source, try the same workload on a single DBN stream, indexed DBN shards, and Parquet row groups. Keep Zstandard and the input records common to all three. Predict which layout will read fewer bytes for a late-session lookup, then test whether those savings also help when replaying the whole session.

### Arrow and Parquet

Learn how Arrow stores typed columns in memory and how Parquet organizes them on disk into row groups, column chunks, and pages. Distinguish encodings such as dictionary or delta coding from the Zstandard codec. Learn how min/max statistics and page indexes help skip data. Read a Parquet schema and confirm that the reader restores unsigned integers and full-width timestamps. [Arrow columnar format](https://arrow.apache.org/docs/format/Columnar.html) · [Parquet file format](https://parquet.apache.org/docs/file-format/) · [Parquet encodings](https://parquet.apache.org/docs/file-format/data-pages/encodings/) · [Parquet page indexes](https://parquet.apache.org/docs/file-format/pageindex/)

**Exercise.** Write the same fixture with two different row-group sizes. Inspect the footer to find group counts, column types, and `ts_recv` bounds. Check which groups may contain a chosen window. Rebuild complete rows from the selected groups and compare them with the oracle in source order.

### Disk I/O, CPU, and profiling

Learn the OS page cache, sequential versus random reads, batching, and how decompression and row assembly compete for CPU time. Practice measuring wall time with a monotonic clock and making a result observable with a shared sink. On the benchmark machine, learn to pin a worker to a CPU and inspect available counters such as cycles, instructions, and cache misses. [C++ steady clock](https://eel.is/c++draft/time.clock.steady) · [Linux page cache controls](https://docs.kernel.org/admin-guide/sysctl/vm.html#drop-caches) · [Linux `perf stat`](https://github.com/torvalds/linux/blob/master/tools/perf/Documentation/perf-stat.txt)

**Exercise.** Time a full replay and a lookup in a late window. Repeat with warm encoded pages and compare with a verified cold-file run on the benchmark host. Record the bytes read and wall time. Change only the chunk size, predict the result, and investigate a surprise by profiling the reader.

### Interpreting measurements

Learn why a median describes a typical run and a high percentile describes the slow end of a distribution. For nearest-rank p95, sort `n` observed latencies and take the `ceil(0.95 × n)`th value, counting from one. A 20-sample p95 is the 19th value. Larger, stratified samples and repeated trials help show whether a latency difference persists across workload conditions. Use held-out data to test a choice made during tuning. [KX file compression case study](https://code.kx.com/q/kb/compression/fsicasestudy/) · [KX NYSE TAQ benchmark suite](https://github.com/KxSystems/NYSETAQBenchmarks)

**Exercise.** Calculate bytes/event and events/s/core for a 120,000,000-byte archive with 10,000,000 events replayed in 4 seconds on one core. Then identify which configurations in the table offer a trade-off between size, replay speed, and lookup latency.

| Configuration | Bytes/event | Million events/s/core | Seek p95 |
| --- | ---: | ---: | ---: |
| A | 12.0 | 2.5 | 280 µs |
| B | 12.4 | 3.1 | 230 µs |
| C | 12.8 | 2.3 | 320 µs |

The calculated values are **12 bytes/event** and **2.5 million events/s/core**. A and B each improve on C across all three measures. A stores fewer bytes and B replays and seeks faster. A simulator and a researcher can use those measurements to choose different configurations.

## Part 2. Backtest one strategy

Work through the four-quote example in the project guide on paper. Track event ordinal, pending order, fill, position and cash after each quote. Implement it over the archive reader and compare the ledger with your paper result. End the window before the fourth quote and check that the sell expires. Then keep the full window and yield after the third quote. On resumption the pending sell must fill exactly once. Try an empty window as well. Measure a full-session run with the same fill rules.

## Part 3. Schedule competing backtests

1. Draw queue entries for a new job and a job that yielded halfway through a block with an open position and a pending sell. List what a different worker needs to resume it. Start with a bounded queue protected by `std::mutex` and `std::condition_variable`. Interleave submissions and resumptions on that queue. Compare both ledgers with uninterrupted runs.
2. Draw three adjacent archive blocks A, B and C. One job needs A and B, a second resumes inside B and continues into C, and a third starts near the end of B. Predict the distinct blocks needed and the number of block decodes with independent readers. Try batching, count actual reads and decodes, and verify the event ordinals each job receives.
3. Keep submitting jobs that need B while a short job waits for C. Compare its time to first service, its completion time and the longest wait between turns under different policies. Repeat with an expensive callback and with many parameter variants of one strategy.
4. Scale to thousands of runs. Compare identical, partially overlapping and disjoint windows on the same arrival trace and worker budget. Toggle shared decoding and report throughput, elapsed time, per-strategy CPU share and p95 queue delay alongside the read and decode counts.

### When should a worker switch blocks?

Try this on paper before writing a scheduler. Three jobs are ready at time zero. A1 and A2 belong to one strategy and read block X. B belongs to a second strategy and reads block Y. One worker can retain one decoded block. Loading and decoding a block takes 3 time units, each job takes 1 unit of callback work, and the cache starts empty. Start with A1.

| Dispatch order | Block loads | B finishes at | All jobs finish at |
| --- | ---: | ---: | ---: |
| A1, B, A2 | 3 | 8 | 12 |
| A1, A2, B | 2 | 9 | 9 |

Sketch the timeline to explain why both rows are plausible choices. Now give the cache room for both blocks and work out which costs change. Implement the example with deterministic counters before timing it on real hardware. Use the same two questions in the full benchmark. How much work did sharing save, and who waited longer?

### Explain one measured result

Run the contention benchmark in the [project guide](PROJECT_GUIDE.md). Pick two points on the latency-throughput plot. Reproduce the isolated ledger for a late short job and show where it waited on the worker timeline. State your prediction, show the observed change in decode count or CPU time, and explain whether that accounts for the performance difference. This gives a reviewer a correctness check, a design decision and a measurement they can repeat.

## Stretch features to explore

| Feature | Exercise |
| --- | --- |
| Interactive playback | Connect the fixture reader to a chart and trade list. Pause on a trade, advance one event, then select the original trade and retrieve its ten-second window. |
| Trade review | Add a simulated fill marker to the chart. Link it to the decision event and the fill event. Step between them to inspect what changed in the market. |
| Concurrent playback | Start two readers at different positions in the fixture. Seek or pause one and check that the other still emits its expected next event. |

## Git and reproducible patches

Learn branches, commits, diffs, pull requests, and review. Practice writing an issue with a small input, a command, and an expected result. A clear reproduction lets someone else confirm the behavior from a clean checkout. [GitHub guide to contributing to a project](https://docs.github.com/en/get-started/exploring-projects-on-github/contributing-to-a-project) · [Pro Git](https://git-scm.com/book/en/v2)

**Exercise.** Open a practice issue for a fixture with two records sharing a timestamp. Write the expected replay order and one seek result, then submit a patch that adds the fixture or test. Ask a reviewer to run it and describe what a regression would look like.
