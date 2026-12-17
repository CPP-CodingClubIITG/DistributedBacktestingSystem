# Coding agent instructions

Read `README.md`, `CONTRIBUTING.md` and the relevant issue before editing. Work within the
requested change. The milestones describe outcomes and do not authorize implementing future work.

- Keep this repository focused on the backtesting system. Never create a sibling repository,
  vendor a primitive or add a speculative interface. Import approved releases through CMake.
- Use C++20, explicit target sources and target-scoped build settings. Preserve portability.
  Keep machine-specific optimizations out of default builds.
- Add a focused regression test with behavior changes. Check boundary conditions and document
  ownership or concurrency assumptions affected by the patch.
- Configure and build with `cmake --preset debug` and `cmake --build --preset debug --parallel`.
  Run `ctest --preset debug` once C++ files exist. Use the relevant sanitizer preset for
  memory or concurrency work and release for performance measurements.
- Keep credentials, licensed recordings and raw profiles out of commits and prompts.
- Report changed files, commands run, observed results and unverified assumptions. Never
  infer performance from a code change or describe an empty suite as passing.
