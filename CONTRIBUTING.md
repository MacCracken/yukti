# Contributing to Yukti

Thanks for taking the time to dig in.

## Prerequisites

- The Cyrius toolchain `cyrius.cyml` pins (`cyrius = "..."`; `cyrius` on `$PATH`) —
  <https://github.com/MacCracken/cyrius>
- A Linux host for udev/mount behaviour to actually do anything useful

## Development Workflow

1. Fork and clone
2. `cyrius deps` — pull stdlib + sakshi + patra into `lib/`
3. Create a feature branch from `main`
4. Make your changes
5. Build + test + fuzz (see below)
6. Open a pull request

## Build / Test / Bench / Fuzz

```sh
cyrius build src/main.cyr build/yukti
cyrius test  tests/tcyr/yukti.tcyr
cyrius bench tests/bcyr/yukti.bcyr
for f in fuzz/*.fcyr; do
  n=$(basename "$f" .fcyr); cyrius build "$f" "build/$n" && "./build/$n"
done
cyrius distlib             # rebuild dist/yukti.cyr (full userland)
cyrius distlib core        # rebuild dist/yukti-core.cyr (kernel-safe)
cyrius build programs/core_smoke.cyr build/core_smoke && ./build/core_smoke
cyrius deps --verify       # supply-chain gate
```

There is no Makefile — the `cyrius` tool is the whole build system.
Never shell out to `cc5` directly; always go through `cyrius <subcommand>`.

## Adding a Module

1. Create `src/your_module.cyr` — zero transitive includes (stdlib
   includes live only in `src/lib.cyr`)
2. Add `include "src/your_module.cyr"` to `src/lib.cyr` in dependency order
3. Add it to `[lib] modules = [...]` in `cyrius.cyml`
4. If the module is kernel-safe (zero alloc, zero syscalls, zero stdlib
   calls) also add it to `[lib.core] modules` and extend
   `programs/core_smoke.cyr` with an assertion per exported symbol
5. Write tests in `tests/tcyr/yukti.tcyr` (assertion target: +30 per module)
6. Add benchmarks in `tests/bcyr/yukti.bcyr` for any hot path
7. Update `docs/architecture/overview.md` module table

## Code Style

- Enums for constants — zero gvar cost
- Manual struct layout — `alloc` + `store64/load64` with named offsets
- Accessor functions — `fn type_field(ptr) { return load64(ptr + F); }`
- `str_builder` for formatting, not temp allocations
- Kernel calls through stdlib wrappers (`sys_*`, `x*`) or a `_yk_*` bridge
  in `src/syscalls.cyr` — never raw `syscall()`; no libc, no external deps
- A path goes to the kernel through a `_yk_*` call in `src/syscalls.cyr`
  (`_yk_open`, `_yk_read_file`, `_yk_dir_list`, `_yk_stat`, ...), never
  `xopen` / `file_read_all` / `dir_list` directly: on Windows those calls
  answer `/proc`, `/sys`, `/run` and `/dev` as missing (CI checks it)
- `sakshi_*` for logging; no raw `println` in library code
- Type string parameters: `: Str` for a Str (a literal then converts at
  the call), `: cstring` for a cstr (a Str-typed value then warns). Neither
  checks an untyped variable. A predicate declares `: bool` (CI checks it)

### 0, empty and out-of-range values (2.5.0, audit I227)

- A **handle** a getter, setter or method works on (a DeviceInfo, a
  monitor, a manager) is the caller's to get right: a 0 handle into a pure
  accessor is a caller bug, not checked.
- A **constructor** refuses a field every reader dereferences (a
  DeviceInfo's id and dev_path, a share's host and path, a uevent's action,
  sys_path and subsystem) by returning 0. It does not store the 0 for a
  later call to crash on.
- A **0 yukti itself returns for "nothing"** (parse_uevent's 0,
  linux_dm_get's Ok(0), find_mount_point's 0, a detach's DeviceInfo) is
  accepted by the call a caller naturally passes it to next, which then
  does nothing and returns 0 or an Err.
- A **path, name, root or options** parameter gives 0 a meaning at the top
  of the fn, before any span or syscall: its documented default
  (`storage_mount(dev, 0)` mounts with `mount_options_new()`) or an Err.
- **Validators** (`validate_rule`, `validate_mount_point`) return Err for a
  0 field; they never crash.
- **Integers** are range-checked wherever a wrapped, negative or
  sibling-enum value names another valid object (ports, LBAs, an errno's
  sign, a Filesystem value where a name was expected).

## Testing

- 1521 assertions in `yukti.tcyr` and 54 in `yukti_alloc_reset.tcyr` are the
  current floors — do not regress (CI enforces them)
- A global that keeps an address across calls gets a row in
  `yukti_alloc_reset.tcyr`: after `alloc_reset()`, and after the reset of an
  `alloc_push` scope the first call ran in
- The count must not depend on the host. When what a test checks differs
  by machine (is `/tmp` a mount point, is the user root, does a vendor file
  exist), run the same assertions everywhere and expect that machine's
  answer (`assert_eq(refused, tmp_is_root, ...)`), never skip them
- Guard a block of assertions with an assertion of its condition first
  (`assert(x != 0, ...); if (x != 0) { ... }`), so a failure is reported,
  not skipped
- Hardware-dependent logic must be reachable from mock data (see
  `find_mount_in()` taking a string, not `/proc/mounts`)
- Parsers get a fuzz target (`fuzz/*.fcyr`) before merge

## Benchmarks

- Every optimization PR needs a benchmark showing the delta
- `./scripts/bench-history.sh` appends to `docs/benchmarks/history.csv`
  and regenerates `docs/benchmarks/results.md` with a 3-run trend

## Commits

- Conventional-ish messages, one logical change per commit
- The user (maintainer) handles all git push / tag / release — do NOT
  push tags from a PR branch

## License

By contributing, you agree that your contributions will be licensed under
GPL-3.0-only.
