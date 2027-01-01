# Cyrius Toolchain Usage — Yukti

How to build, test, bundle, and release Yukti with the Cyrius toolchain.
This page is the single source of truth for commands; `CLAUDE.md` links
here instead of duplicating examples.

**Toolchain pin**: 6.8.8 (`cyrius = "6.8.8"` in `cyrius.cyml`).
`cyrius` drives the compiler internally (`cycc`, named `cc5` before
Cyrius 6.0) — never shell out to it directly.

Upgrade notes — **historical record** (5.5.11 → 5.7.48, a full major
behind the current 6.8.8 pin; retained for the two language gotchas,
not as current guidance): that arc was mostly stdlib expansion
(json pretty-print/streaming/pointer in 5.7.40-5.7.42, sandhi
HTTP/TLS folded into stdlib at 5.7.0, Landlock + getrandom syscall
wrappers in 5.7.35) and aarch64 backend hardening (f64 basic ops
in v5.7.30, EB() codebuf cap raised in v5.7.34). Two latent
language gotchas surfaced during the bump — neither required a
yukti code change but both still hold:

- `var buf[N]` is N **bytes**. Inside a function body it was static
  data when this note was first written (5.7.x), shared by every call.
  Since cyrius 6.3.15 it is **per-call, per-thread stack** storage up to
  the per-fn frame budget (~120 KiB: at 6.7.18 a 122,856-byte array is
  stack and a 122,864-byte one is static). A larger array falls back to
  ONE static buffer shared by all calls and threads, and the compiler
  warns: "large static data (N bytes)", which yukti's warning-free build
  gate fails on. For a buffer that size, use `fl_alloc` / `fl_free` (the
  freelist's mmap path), as `_mount_stream` does. A `Str` or pointer that
  aliases a stack buffer still dies with the call, so anything that
  escapes goes through `str_from_buf` (`alloc + memcpy`) first.
- 5.x stdlib lookup helpers (`toml_get`, `args_get`, etc.) take
  cstr keys, not `Str` — passing `str_from("…")` silently returns
  0 because `str_eq_cstr` calls `strlen` on a NUL-less Str. Yukti
  uses `map_*` (cstr-keyed via `map_new()`) with bare-cstr literals
  or `str_cstr(s)` everywhere; no consumers of the affected helpers.

sandhi (HTTP/TLS service-boundary stdlib) is now available via
`lib/sandhi.cyr`; not pulled into yukti's `[deps] stdlib` because
yukti has no HTTP surface. Notable additions yukti doesn't
currently exercise but worth flagging:
`cyrius smoke` / `cyrius soak` subcommands (v5.7.38) — natural
fit for `programs/core_smoke.cyr`; `cyrius api-surface`
(v5.7.33) — public-API diff gate for downstream consumers;
`lib/security.cyr` Landlock + `lib/random.cyr` getrandom
(v5.7.35) — useful for path-traversal hardening.

aarch64 portability — 2.1.3 migrated 30
`SYS_OPEN`/`SYS_CLOSE`/`SYS_UNLINK` callers to stdlib wrappers;
2.1.4 finished the job with another 33 sites covering the
arch-divergent `read`/`write`/`stat`/`exit`/`mkdir`/`rmdir`/
`mount`/`umount2`/`lseek`/`socket`/`connect`/`statfs`/`newfstatat`/
`clock_gettime`/`ppoll` syscalls, and switched
`udev_monitor_poll` from poll(2) to ppoll(2) (aarch64 has no
SYS_POLL). 2.1.4 left the numbers the stdlib did not yet name
in arch-conditional `enum YkSyscalls` blocks in `src/syscalls.cyr`.

2.3.12 (cyrius 6.6.6) retired them:
- Every kernel call now goes through a stdlib wrapper (`sys_*`,
  or the portable `x*` family in `lib/io.cyr`).
- One of those local numbers was wrong. The aarch64
  `SYS_STATFS = 43` was renumbered by ESYSXLAT into accept(2),
  so `filesystem_usage` had never worked on ARM.
- `src/syscalls.cyr` was left holding only the `_yk_*` bridges
  and one x86_64 number, ppoll's 271. The bridges covered the
  agnos ABI splits: mount, umount2, statfs, lstat, the socket
  family and ioctl.
- `_yk_ppoll` was the single raw `syscall()` in the tree, because
  no stdlib peer wrapped ppoll.

2.3.17 (cyrius 6.7.9) retired the last two stopgaps. The udev
monitor calls the stdlib's `sys_ppoll`, which carries the
per-target number and declines on macOS (-78), Windows and agnos
(-38), and the optical / eject paths call `sys_ioctl` directly
(the agnos peer declines it with -38, what `_yk_ioctl` returned).
yukti issues no raw `syscall()` and declares no `SYS_*` number.

(The yukti-local `sys_stat` shim was dropped at the 6.0.1 bump;
the stdlib ships `sys_stat` on x86_64 too now.) aarch64 Linux
ships since 2.4.0. The cross-build is clean, and the tcyr suite
passes in full under `qemu-aarch64` and on a real Cortex-A72
(Raspberry Pi 4, `scripts/retest-aarch64.sh pi`; see
`docs/development/issues/archive/2026-04-19-aarch64-syscall-portability.md`).

## Dependencies

Resolved by `cyrius deps` into `lib/` (gitignored; copies of the
pinned toolchain's snapshot, `~/.cyrius/versions/<pin>/lib`, which is
also where includes resolve from). Do **not** re-vendor them by hand.

- **Stdlib modules** (ship with Cyrius 6.8.8), all in `[deps].stdlib`:
  `syscalls`, `string`, `alloc`, `str`, `fmt`, `vec`, `hashmap`, `io`,
  `fs`, `result`, `process`, `fnptr`, `sakshi`, `chrono`,
  `freelist`, `patra`, `atomic`, `sync`, `thread_local` (2.5.0: `result`
  replaced `tagged`, of which yukti used only the `result.cyr` it
  includes, and `args`, never called, went; audit I090)
- **First-party stdlib folds** among them:
  - `sakshi` 2.7.4 — structured logging
  - `patra` 1.17.9 — persistent device history (device_db only)

  sakshi and patra are cyrius's own stdlib: cyrius 6.8.8 ships sakshi
  2.7.4 and patra 1.17.9 in its `lib/`, byte-identical to those tags'
  `dist/` bundles, so
  yukti names them in `[deps].stdlib` like any stdlib module. Until
  2.3.18 they were `[deps.*]` git deps, and `cyrius distlib` never writes
  a named dep into `dist/yukti.deps` or the bundle's `# Requires` block,
  so `include "lib/yukti.cyr"` alone did not compile. A newer sakshi or
  patra tag reaches yukti through the cyrius release that folds it.

```sh
cyrius deps              # resolve [deps] into lib/
cyrius deps --lock       # write cyrius.lock (SHA256 of every lib/*.cyr)
cyrius deps --verify     # CI gate: fail on hash mismatch
```

## Build

```sh
cyrius build src/main.cyr build/yukti            # userland CLI: 88,800 bytes, static ELF
cyrius build --release src/main.cyr build/yukti  # the optimized build: 64,224 bytes
```

Zero warnings is the gate. `cyrius build` leaves out what the program never
calls (since cyrius 6.8.6 without `CYRIUS_DCE=1`) and prints how much that was;
`CYRIUS_DCE=0` keeps it, 452,808 bytes.

**The optimized build** (cyrius 6.8.8; x86_64 Linux, Intel macOS and agnos) is
the program's own switch: `--release`, or `CYRIUS_RELEASE=1` for `cyrius test`,
`bench` and the other verbs. yukti sets it nowhere in `cyrius.cyml`, so a plain
command tests the plain build. CI runs the tests and the fuzz harnesses in
both, and the released x86_64 CLI is an optimized one. What it gives:
[`docs/benchmarks/optimized-build.md`](../benchmarks/optimized-build.md).

**aarch64 cross-build** (`cyrius build --aarch64 …`) compiles
cleanly to an aarch64 ELF, and aarch64 Linux **ships** since 2.4.0.
`scripts/retest-aarch64.sh pi` cross-builds all six targets (the
CLI, `core_smoke`, the tcyr suite and the three fuzz harnesses),
runs them on a real aarch64 host and fails on any non-zero exit.
At 2.4.0 and again at 2.4.1 (cyrius 6.7.18) every target was green on a
Cortex-A72 Raspberry Pi 4. Run it before each
release as the hardware regression guard. The backend binary was
renamed `cc5_aarch64` → `cycc_aarch64` in Cyrius 6.0, and the
script accepts either name. History:
`docs/development/issues/archive/2026-04-19-aarch64-syscall-portability.md`
and `docs/development/issues/archive/2026-04-19-cc5-aarch64-repro.md`.
The CI aarch64 gate is required, not optional — it hard-fails when
neither `cycc_aarch64` nor `cc5_aarch64` is present in the
toolchain install.

## Test / Bench / Fuzz

```sh
cyrius test  tests/tcyr/yukti.tcyr        # 1521 assertions, must be 0 failures
cyrius test  tests/tcyr/yukti_alloc_reset.tcyr    # 57: what yukti keeps across alloc_reset()
cyrius test  tests/tcyr/yukti_system_paths.tcyr   # its Windows rows need --win and wine (CI)
CYRIUS_RELEASE=1 cyrius test tests/tcyr/yukti.tcyr   # the same rows in the optimized build
mkdir -p build
cyrius test --no-deps tests/tcyr/yukti_raw_include.tcyr 2>&1 | tee build/raw.log
! grep 'undefined function' build/raw.log       # dist/yukti.cyr alone: no undefined fn
cyrius bench tests/bcyr/yukti.bcyr        # 46 benchmarks (batch timing)
cyrius build fuzz/fuzz_parse_uevent.fcyr    build/fuzz_parse_uevent
    ./build/fuzz_parse_uevent
cyrius build fuzz/fuzz_mount_table.fcyr     build/fuzz_mount_table
    ./build/fuzz_mount_table
cyrius build fuzz/fuzz_partition_table.fcyr build/fuzz_partition_table
    ./build/fuzz_partition_table
```

`yukti_raw_include.tcyr` includes `dist/yukti.cyr` and nothing else, so
it proves the bundle's `# Requires` block. Run it with `--no-deps`: a
plain `cyrius test` prepends every `[deps]` stdlib module, and the file
then passes whatever the block names (that hid the 2.3.18 defect). Then
check its output for `undefined function`. An undefined function is only
a compile warning, and the file passes unless one of its rows calls it.
The rows reach process, freelist, patra and sakshi, but nothing in fs or
hashmap, so CI fails the step on any `undefined function` line.

Never claim a performance improvement without before/after benchmark
numbers. The CSV history in `docs/benchmarks/` is the proof.

## Dist Bundles (multi-profile, Cyrius 5.4.6+, current pin 6.8.8)

`cyrius distlib` concatenates `[lib] modules` (or `[lib.PROFILE]`) into
a single self-contained `.cyr` file, stripping `include` directives so
downstream consumers don't need Yukti's include chain.

```sh
cyrius distlib            # → dist/yukti.cyr       (full userland, ~10.9k lines)
cyrius distlib core       # → dist/yukti-core.cyr  (kernel-safe, ~500 lines)
```

Profiles are declared in `cyrius.cyml`:

```cyml
[lib]                      # default profile — full userland
modules = [ "src/syscalls.cyr", "src/error.cyr", ... ]

[lib.core]                 # kernel-safe subset
modules = [ "src/core.cyr", "src/pci.cyr" ]
```

**Kernel-safe invariant**: `dist/yukti-core.cyr` must contain zero
`alloc`, `sys_*`, or `syscall` references and must link with no stdlib.
The invariant is enforced by `programs/core_smoke.cyr` — compile and
run it whenever `core.cyr` or `pci.cyr` changes:

```sh
cyrius build programs/core_smoke.cyr build/core_smoke && ./build/core_smoke
```

## Quality Gates

```sh
cyrius fmt <file> --check            # drift check: diagnostic + exit 1, non-destructive
cyrius fmt <file> --dry              # same, plus a "WOULD reformat" summary line
cyrius fmt <file>                    # REWRITES THE FILE IN PLACE
cyrius lint <file>                   # static checks; treat warnings as errors
cyrius vet src/lib.cyr               # audit include deps (lib.cyr, not main.cyr: vet does not recurse)
cyrius audit                         # project sweep: fmt/lint/docs/tests/bench
```

⚠ **`cyrius fmt <file>` with no flag rewrites the file in place and prints
nothing.** It did once print the formatted source to stdout; since 6.5.29
it does not (re-verified on 6.6.6). Anything that captures its stdout gets an empty string.

Use `--check` for gates. It prints the offending file and its first
differing line, exits 1, and leaves the file untouched; on a clean file it
is silent and exits 0. Verified both directions during the 2.3.3 bump
(6.5.29) and again at 2.3.12 (6.6.6). `--dry` is `--check` plus a trailing summary line.

This corrects the pre-2.3.3 guidance here and in CI, which said
`--check` was "exit-code-only" and told you to diff the no-flag form's
stdout instead:

```sh
diff -q <(cyrius fmt src/main.cyr) src/main.cyr   # ⚠ BROKEN on 6.5.29
```

That compares empty output against the file, so it reports drift on every
file no matter how clean the tree is — and, because the no-flag form
*writes*, it silently reformats the checkout as a side effect. The
canonical continuation indent it enforces is **2 spaces per open paren**
(4 also accepted).

## Release

```sh
cyrius publish            # tag + distlib + deps --lock + prints gh release command
```

`cyrius publish` is hands-off for git — it prints the `gh release
create` command but does not execute it. Push the tag and cut the
release yourself.

## Cyrius Language Conventions (Yukti-relevant subset)

- `var buf[N]` — N is **bytes**, not elements.
- `str_split(s, byte)` — separator is a byte value (10 for `\n`,
  32 for space).
- `str_contains_cstr(s, "needle")` — Str + cstr comparison.
- `str_index_of(s, byte)` — single-byte search (64 for `@`, 61 for `=`).
- `file_read_all(path, &buf, maxlen)` — 3 args; returns bytes read.
- `run(cmd, arg1, arg2)` — 3 args; returns `Result`.
- `dir_list(str_obj)` / `is_dir(str_obj)` — take `Str`, not cstr.
- No `mod` directives — flat namespace across the whole project.
- No closures capturing variables — benchmark callbacks are named
  `fn _b_*()` globals.
- All struct fields are 8 bytes (i64); access via `load64`/`store64`
  with named offset constants (`DH_TEMP`, `DI_LABEL`, ...).
- Enums for constants — zero `gvar_toks` cost.
- `str_builder` for formatting — avoid temporary allocations.
- Bump allocator (`alloc`) for long-lived heap data; freelist for
  data with individual lifetimes.
- A global never keeps `alloc()` memory across calls (2.5.3). It is the
  program's again after its `alloc_reset()`, or after the reset of the
  `alloc_push` scope the call ran in. Keep it in static storage
  (`var t: i64[N]`) or in a freelist block, or do not keep it. The
  DeviceInfo recycle list is the one exception: each of its blocks carries
  an owner word that is checked before the block is used.
- Kernel calls go through stdlib wrappers (`sys_read`, `sys_ioctl`,
  `sys_statfs`, …), the portable `x*` helpers (`xopen`, `xmkdir`,
  `xlseek`, …), or a `_yk_*` bridge in `src/syscalls.cyr`. Never
  raw `syscall()`, whether the number is a literal or a `SYS_*`
  name: both hard-code one target's ABI. CI enforces it with no
  exception (2.3.12; the one exception, `_yk_ppoll`, moved onto
  `sys_ppoll` at 2.3.17). Open flags are spelled
  as `O_*`, never numbers. Arity mismatches are hard errors since
  cyrius 6.5.1.

## Never

- Shell out to `cycc` (`cc5` pre-6.0) — always go through
  `cyrius <subcommand>`.
- Re-vendor stdlib or first-party deps into `src/` — let `cyrius deps`
  manage `lib/`.
- Add stdlib includes inside individual domain modules — `src/lib.cyr`
  owns the include chain.
- Claim a performance win without before/after benchmark numbers.
- Skip the `core_smoke` run after touching `core.cyr` / `pci.cyr` —
  the kernel-safe invariant is the whole point of the split.
