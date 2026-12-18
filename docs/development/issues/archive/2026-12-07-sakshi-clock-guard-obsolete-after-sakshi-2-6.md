# `_yk_sakshi_clock_guard` works around a sakshi exit fixed in sakshi 2.6.0, on two sakshi privates

**Status:** ✅ **RESOLVED in 2.5.1** (2026-12-18): cyrius 6.7.21 folds sakshi 2.7.1. See [Resolution](#resolution-251). Archived.
**Placement:** the first yukti release on a cyrius pin whose `lib/sakshi.cyr` is ≥ 2.6.0.
**Discovered:** 2026-12-07, sakshi 2.6.2's roadmap pass (the private names sakshi's consumers call).
**Severity:** Low. The guard is correct today and stays correct on sakshi 2.6.x. sakshi 3.0 makes the names it uses
file-private, and this build then fails.
**Affects:** yukti 2.5.0, `src/syscalls.cyr` (`_yk_sakshi_clock_guard` and its top-level initializer).

## Resolution (2.5.1)

`_yk_sakshi_clock_guard`, `_yk_sakshi_clock_guarded` and their comment are
deleted. The CLI under `qemu-x86_64`, whose CPU has no invariant TSC:

| stdlib | with the guard | without it |
|---|---|---|
| cyrius 6.7.18 (sakshi 2.5.10) | exit 0 | exit 1, `sakshi: clock_init: invariant TSC absent` |
| cyrius 6.7.21 (sakshi 2.7.1) | exit 0 | exit 0 |

The CI step stays and now tests sakshi's own fallback. The optional
`sakshi_clock_init()` call was not added: nothing needs it.

## Summary

`_yk_sakshi_clock_guard` (audit 2026-12-06, I091) runs at program start. On an x86 CPU with no invariant TSC it sets
sakshi's `_sk_clock_init_done` to 1, after a check with `_sk_cpuid_invariant_tsc()`. sakshi then never runs its
calibration, and reads `clock_gettime` instead of the exit sakshi ≤ 2.5.10 took there. The upstream issue it names,
sakshi `2026-12-06-first-event-exits-without-invariant-tsc`, is resolved in sakshi 2.6.0, and archived there.

- **Redundant on sakshi ≥ 2.6.0.** sakshi itself falls back to the reference clock on such a CPU, so the guard
  changes nothing.
- **Still correct on sakshi 2.6.1.** 2.6.1 claims the lazy setup with `atomic_cas(&_sk_clock_init_done, 0, 1)`.
  A guard that stored 1 first reads as "setup claimed": sakshi skips the setup and reads the reference clock. That is
  the result sakshi's own fallback gives. Checked against sakshi 2.6.1's `src/clock.cyr` (`_sk_clock_init`,
  `_sk_now_ns`).
- **Due to break at 3.0.** `_sk_clock_init_done` and `_sk_cpuid_invariant_tsc` are on sakshi's list of names it keeps
  stable only until 3.0.

The guard's comment already plans this: "A sakshi fold that fixes the bug makes it a no-op … which is the cue to
delete it." The audit says the same ("drops it when the fix folds in"). This issue tracks doing it, since the
roadmap's 2.4.x list does not.

## Proposed fix

Once yukti builds against sakshi ≥ 2.6.0:
- Delete `_yk_sakshi_clock_guard`, `_yk_sakshi_clock_guarded`, and the comment block above them.
- Optionally call `sakshi_clock_init()` (public since 2.6.0) at the CLI's start. The calibration, 10-80 ms on x86,
  then runs there, not inside the first logged call. It returns `SK_CLOCK_REFERENCE` (1) on a CPU without an
  invariant TSC.
- Keep the CI step that runs the CLI and the suite under `qemu-x86_64`. It then tests sakshi's own fallback.

## Blocked on

A cyrius release whose stdlib carries sakshi ≥ 2.6.0. yukti takes sakshi from `[deps].stdlib`, and cyrius 6.7.18's
`lib/sakshi.cyr` is 2.5.10.
