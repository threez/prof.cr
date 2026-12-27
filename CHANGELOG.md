# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.6] - 2026-12-27

### Fixed

- On macOS (Apple Silicon) the interrupted function was missing from every stack and
  its time was attributed to its caller. The fix in 0.2.4 only worked on Linux.

## [0.2.5] - 2026-12-27

### Fixed

- An `interval` of one second or more collected no samples, because the kernel
  rejected the timer value.

## [0.2.4] - 2026-12-23

### Fixed

- Profiling on FreeBSD 15.2 (x86_64) returned no samples because the system
  unwinder can no longer step through the kernel's signal trampoline. Stacks are
  now unwound directly from the interrupted context.
- Crash and corrupted stacks when `SIGPROF` was delivered to several threads at
  once (e.g. Boehm GC marker threads). Overlapping samples are now dropped.
- `Prof.stop` could terminate the process with "Profiling timer expired" when a
  last `SIGPROF` arrived after the default signal action had been restored.
- On Linux and macOS the interrupted function itself was missing from every stack, so its
  time was attributed to its caller.
- Generic method names on FreeBSD kept their address and offset, which split one
  function into many entries in reports.

## [0.2.1] - 2026-10-11

### Changed

- Bumped the `ameba` development dependency from `~> 1.6.0` to `~> 1.7.0` and
  fixed the lint violations it introduced (redundant `nil` in control
  expressions, a multiline curly block, and a method exceeding the
  cyclomatic complexity threshold).
- Restructured CI into a `lint` job (format check, ameba, compile check on
  Linux) followed by a `test` job that runs the spec suite on a
  Linux/macOS matrix.

## [0.1.1]

- See git history for changes prior to this changelog.
