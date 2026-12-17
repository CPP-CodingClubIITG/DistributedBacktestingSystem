# Distributed Backtesting System

How quickly can a research desk finish thousands of backtests while new requests keep arriving and computing resources stay fixed?

## A morning on the research desk

A backtest answers a question about the past. What trades would a strategy have made if it had seen the market unfold in real time?

At 9 a.m., a researcher submits 5,000 variations of a trading strategy. Each backtest covers an entire market session. The team needs the complete set of results before it can choose which experiments to run next.

While those runs are underway, a second team submits its own full-session experiments. A third researcher spots an unexpected trade and wants to inspect the ten seconds around it. Other requests cover different instruments, hours or days. Some take far more computing time than others.

The desk has a fixed budget for processing power, memory and storage. The researchers need timely answers throughout the day, and the teams running large experiments need to know that their batches will finish even as new work keeps arriving.

## Your challenge

Build a C++20 backtesting system that stores and replays historical market data, schedules competing requests and allocates the available resources across them. It must support both large batches and individual runs over any requested interval.

Every run must produce the same decisions, trades and final portfolio it would produce alone. Researchers must be able to retrieve the original market events behind a result, in the order they arrived, even when several events share a timestamp.

## What counts as success?

How soon does the last result in a large batch arrive? How long do individual researchers wait to start and finish, including during the busiest periods? Can every active strategy keep making progress as demand grows?

The goal is to complete as much correct work as possible within the budget, keep response times low across workloads and give every researcher a fair share of the system.
