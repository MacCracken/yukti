# Yukti — Claude Code Instructions

## Project Identity

**Yukti** (Sanskrit: device/instrument) — Device abstraction for AGNOS:
USB storage, optical drives, block devices, GPU, network filesystems,
udev hotplug, mount/eject.

- **Type**: Flat library (include-based) + multi-profile dist bundles
- **License**: GPL-3.0-only
- **Language**: Cyrius (sovereign systems language, compiled by cc5)
- **Version**: SemVer, version file at `VERSION`
- **Status**: 2.5.0 — shipping as `lib/yukti.cyr` in Cyrius stdlib since 3.4.12
- **Genesis repo**: [agnosticos](https://github.com/MacCracken/agnosticos)
- **Standards**: [First-Party Standards](https://github.com/MacCracken/agnosticos/blob/main/docs/development/applications/first-party-standards.md)
- **Shared crates**: [shared-crates.md](https://github.com/MacCracken/agnosticos/blob/main/docs/development/applications/shared-crates.md)

## Goal

Own device abstraction. One library answers "what hardware is on this
box, and what can I do with it?" across USB, optical, block, GPU, and
network devices. Kernel-safe subset (`core.cyr` + `pci.cyr`) compiles
without alloc or syscalls so AGNOS itself can identify PCI devices
using the same tables userland uses.

## Scaffolding

Ported from Rust (April 2026). Structure follows first-party AGNOS
conventions: `src/lib.cyr` include chain, `tests/tcyr/`, `tests/bcyr/`,
`fuzz/`, `programs/`, `dist/`. Do not restructure manually — match
conventions so downstream projects can read this one without
re-learning the layout.

## Current State

- **Source**: 10,699 lines across 18 files in `src/` — 16 domain modules
  (10,656 lines, matching the `[lib]` module list in `cyrius.cyml`) plus
  the `lib.cyr` include chain and the `main.cyr` CLI entry point
- **Tests**: 1452 assertions (+15 in `yukti_raw_include.tcyr`), 3 fuzz harnesses, 46 benchmarks;
  green on x86_64, under `qemu-aarch64` and `qemu-x86_64` (both in CI), and on a real Cortex-A72 (Pi 4)
- **Binary**: ~145 KB x86_64 static ELF (148,032 bytes, `CYRIUS_DCE=1`;
  582,208 without DCE), zero external dependencies
- **Stable**: 2.5.0 — the surface release: the 2026-12-06 audit findings that change an API, a stored key or a contract. Enumeration merges udevd's database (I185) and the monitor reads udevd's group with SCM_CREDENTIALS checks (I198), which closes the audit's two open HIGH items; `LinuxDeviceManager` owns its cache and runs its own hotplug path (I092 / I096); device_db binds every value and indexes its lookups (I069 / I074: `is_known` 1.8 ms to 26 µs at 1,000 devices), with `device_db_key` for serial-less devices (I075); audio keys re-anchored on idVendor / idProduct, the USB port, the ASoC PCI function and the SoC platform device (I052-I056, I232; the Pi 4's cards key as `platform:...` on hardware); udev rules allowlisted, literal-capable, atomic and vendor-safe (I202-I205); one errno mapping (I111); 26 public predicates `: bool`, 69 Str params `: Str` and 33 cstr params `: cstring`; named offsets for every yukti struct. The listener contract stays as 2.3.7 set it (jalwa keeps delivered DeviceInfos), and the roadmap's Landlock item was dropped (a landlocked thread cannot mount). 2.4.1 — the 2026-12-06 P(-1) repair release (`docs/audit/2026-12-06-audit.md`; 239 findings verified, 1 refuted). 2.4.0 could not classify a USB stick, optical drive or SD card (hotplug and enumeration both keyed on udevd properties the kernel uevent group and sysfs never carry), mount a pressed CD/DVD (no read-only retry), or mount any NFS share (no `addr=`); all three fixed, with the Pi 4's SD card now `sd-card` on real hardware. Also 42 MEDIUM fixes in four passes (option words and mount data, `errors=remount-ro`, `.` / trailing-`/` mount paths, JSON escaping, change events, netlink overrun, VBR-as-MBR, GPT entry errors, FIFO-safe partition open, patra re-init, preference loss, 2 s probe bound, render node, optical error kinds, recycle list under threads; then mounts matched by major:minor in a streamed `/proc/self/mountinfo` instead of the FUSE-forgeable source string, an eject that resolves the real disk and unmounts every partition before the delete, GPT checked like the kernel's efi.c with the backup header, 4Kn, EBR logical partitions, CD-Extra, and per-call retention cut from ~14.5 KB to 0; then a hotplug monitor that parses into a reusable arena and keeps 0 B per uevent nobody receives, where it kept ~2.3 KB) plus 128 LOW / INFO; and the three upstream bugs (sakshi exiting on CPUs without an invariant TSC, no stdlib STATFS_FRSIZE, no fd-based mount API) are worked around in yukti, each pointing at its upstream issue, instead of waiting for a fold. Every fix has a test that fails on the code before it. The 52 public Result-returning fns declare `: Result`, gated by `cyrius header`. The verify stage refuted 1 of 239, so a verdict is not proof — re-prove each finding before acting on it. 2.4.0 — cyrius 6.7.9 → 6.7.18 with the folds it ships (sakshi 2.5.8 → 2.5.10, patra 1.16.0 → 1.16.6, each byte-identical to its tag's `dist/` bundle), and **aarch64 Linux ships**: `scripts/retest-aarch64.sh pi` ran all six targets green on a Cortex-A72 Pi 4, with the suite at 845/845 on hardware (the step the 2026-04-19 portability issue waited on since 2.1.4; archived with the goonj `DH_SIZE` filing, which goonj 2.3.2's `DHVANI_IR_*` rename closed with no yukti change). 6.7.18's cyrlint caught the CLI writing its `====` rule with length 27 for a 26-byte literal, so every run printed a stray NUL; now 26. The DCE binary is 179,032 → 119,408 B, all of it `.bss`: sakshi 2.5.10 declares its four top-level arrays in bytes (`u8[N]`), where a bare top-level `var x[N]` is N×8, so its two 4 KiB rings had reserved 32 KiB each. No source change in the 16 modules; `dist/yukti.cyr`'s body is byte-identical to 2.3.18's. 2.3.18 — `dist/yukti.cyr` compiles when included alone: sakshi and patra moved from `[deps.*]` git deps to `[deps].stdlib` folds, so the requires block names all 16 leaves; `yukti_raw_include.tcyr` runs under `--no-deps` and CI fails on any `undefined function`. 2.3.17 — no raw syscall: cyrius 6.7.9's `sys_ppoll` replaced `_yk_ppoll` and `sys_ioctl` replaced `_yk_ioctl`; the raw-syscall gate allows no site. 2.3.16 — the SMB mount data can no longer be rewritten by a credential: `,` `=` NUL refused in the username and `,` NUL in the password (a username `bob,uid=0` mounted with uid=0; not `,,`-escaped, because SELinux splits the data on single commas before cifs reads `,,`), refused before `mkdir` / `mount(2)`. `network_mount` gets `storage_mount`'s symlink / non-directory guard (one shared `_mount_target_check`), and `storage_unmount` rmdirs only a traversal-free path under `/run/media/` (`_unmount_rmdir_allowed`). `map_errno_to_err`'s EPERM / EACCES detail is a Str (it was the caller's cstr). The private mount-safety predicates are `: bool`, so the bundle needs cyrius 6.7.3+. cyrius 6.6.18 → 6.7.5, sakshi 2.5.6 → 2.5.8, patra 1.15.1 → 1.16.0 (the W2 tags, ahead of the 6.7.5 fold: patra's shadow warning is expected, and `lib/sakshi.cyr` is the fold's 2.5.7 — see `cyrius.cyml`). 2.3.15 — cyrius 6.6.7 → 6.6.18, sakshi 2.5.5 → 2.5.6, patra 1.15.0 → 1.15.1; `dist/` regenerated by the 6.6.18 distlib: `dist/yukti.deps` 18 → 3 leaves (`fs hashmap process`; the named deps bring the rest) and the bundle opens with a compile-verified `# Requires` block, pinned by `tests/tcyr/yukti_raw_include.tcyr`. 2.3.14 — `_yk_ppoll` declines on macOS with Darwin's -ENOSYS (-78): Darwin has no ppoll and neither Mach-O backend routes 271 / 1073, so every Mach-O build warned and a reached call was a SIGSYS (Intel) or, before cyrius 6.6.8, a silent re-run of the previous syscall (Apple Silicon). cyrius 6.6.6 → 6.6.7, sakshi 2.5.2 → 2.5.5, patra 1.14.3 → 1.15.0. 2.3.13 — yukti's private constants no longer take stdlib names. Every enum member and top-level `var` is a program-wide global where the last definition wins, so `enum EjectConst`'s `O_RDONLY = 0` / `O_NONBLOCK = 2048` redefined the stdlib peers' names for every consumer (on Darwin 2048 is `O_EXCL`; on Windows and agnos yukti supplied an `O_NONBLOCK` the peer never declared). Now `_YK_O_RDONLY` / `_YK_O_NONBLOCK` (Darwin 4, else 2048) in src/syscalls.cyr, `_YK_MS_*` (MountFlag) and `_YK_*` (NetlinkConst, whose `SOL_SOCKET = 1` overrode net.cyr's Darwin 0xFFFF). Private constants take a `_YK_` prefix. 2.3.12 — cyrius 6.6.2 → 6.6.6, sakshi 2.5.1 → 2.5.2, patra 1.14.1 → 1.14.3. The dep tags track what the pinned cyrius BUNDLES, never a newer local tag, which gets folded into the NEXT cyrius release. Pinning ahead makes `cyrius build` warn that ./lib/ shadows the pinned lib, or (sakshi, a stdlib leaf in patra's sidecar) lets `cyrius deps` silently swap the bundled copy in under a lock that records the newer commit. No raw syscalls: all 19 `syscall(SYS_*, …)` sites in `src/` go through stdlib wrappers via `_yk_*` bridges in `src/syscalls.cyr`. On agnos the bridges call the real statfs #103 / lstat #102 and fail closed with -ENOSYS for socket/bind/connect/setsockopt/recvfrom/ioctl/ppoll. `_yk_ppoll` is the ONE allowed raw call (no stdlib ppoll wrapper), and CI requires it exactly once. The local aarch64 `SYS_STATFS = 43` was aarch64's native number, but ESYSXLAT renumbers syscall numbers as x86 ones (`accept 43 → 202`), so `filesystem_usage` ran accept(2) on every ARM host from cyrius 6.2.10. That was the 'EFAULT on aarch64' held since 2.3.2 as a suspected qemu artefact. The aarch64 suite is now 797/797 under qemu; it was 789/791, with 6 assertions silently skipped behind `if (is_ok(...))`. `_yk_mkdir` → stdlib `xmkdir`; all `sys_open` → `xopen`/`file_open` with `O_*` flags. 2.3.11 — toolchain 6.6.0 → 6.6.2, no source change. 2.3.10 — 19 error-propagation sites did `return res;` (payload only) after the value-form migration, so an `Err` read as SUCCESS; now `return Err(res);`, and 6.6.0 warns on the mixed shape. 2.3.9 — cyrius 6.6.0 `Result` value form (tag in rax, payload in rdx, no box; `payload()` gone). 2.3.8 — untrusted input. `str_from` does NOT copy (str_from_a stores the caller's pointer), and `patra_result_get_str` returns a pointer INTO the result row — so `device_db_get_preference` returned Strs pointing at memory `patra_result_free` had already released, plus an unbounded strlen over a 256-byte column with no guaranteed NUL; fixed via `_db_own_str` using patra's bounded `..._get_str_len` + `str_clone`. `_gpt_type_guid_to_str` returned a cstr LITERAL for 4 known GUIDs and a Str for everything else — a return type that depended on the branch — so every other GPT partition type rendered as ONE garbage byte (`x` instead of `abababab-...`); the existing tests used `streq` and only covered the literal branches. GPT LBAs were used with no range check: `entry_start_lba * 512` overflowed, `end < start` gave a NEGATIVE sector count, u64 > 2^63 read as negative — now bounded by `GPT_MAX_LBA` with 6 hostile fuzz fixtures. `filesystem_usage` overflowed above ~839 TiB and trusted statfs, which a FUSE mount supplies itself. `_audio_load_drivers` took an unbounded card index as a vec fill count (O(n^2)); capped at ALSA's SNDRV_CARDS=32. 2.3.7 — memory retention. `device_info_free` was `return 0;` — a documented free that freed nothing, so 168 B/device were retained forever even when callers called it (measured 2,560,536 B over 1,000 refreshes of 10 devices). The constructor's comment blamed a ~30% fl_alloc regression; re-measured, that figure was the never-freed case (133 ns) — WITH matching frees the freelist is 17 ns vs bump's 22. Routing to fl_alloc was tried and regressed `device_info/create` 129→243 ns (enumerate creates without freeing), so what shipped is a yukti-owned LIFO recycle list: 272→88 B/device retained, 138 ns create. The residual 88 B are BORROWED Strs — setters store caller pointers without copying, so free can't touch them; needs the 2.6.0 pool API. `udev_monitor_run` leaked a freelist block per hotplug event (uevent never freed on any path, dev_event on both discard paths, plus the attached DeviceInfo — that one was invisible until DeviceInfo stopped being bump-allocated); per-event body extracted as `_udev_handle_event` precisely so it could be gated, since the loop needs a real AF_NETLINK fd. `device_db_open` orphaned a handle per reopen — measured 8 leaked fds over 8 reopens, 0 after. 2.3.6 — gate audit: 5 of 16 CI gates were broken and could never fail (version gate accepted a 4-release rollback; vet scanned 1 dep instead of 33 and exited 0 on findings; the aarch64 arch check grepped `file` output that contains the filename, which is `*-aarch64` by construction). 2.3.5 — repair release, no new public surface. `str_starts_with` takes a **Str** prefix and the stdlib has NO cstr peer for it, so all 6 yukti call sites passed a cstr and got UNDEFINED behaviour (measured: 0 for every input against a rodata literal, 1 for every input against `str_cstr()` output) — `list_devices` parsed nothing, no SMB share was ever detected, the `/run/media/` rmdir guard never fired, optical eject took the sysfs path; fixed with `_yk_starts_with_cstr` in src/syscalls.cyr. Partitions were NEVER enumerated on any machine: the partition loop's `continue` aborted it at the first non-matching sysfs entry (measured 1 of 5 iterations in situ) — trigger NOT isolated, six synthetic repros all behave correctly, so the other 27 `continue` sites were left alone rather than rewritten on a hypothesis. Also: every data track was classified as audio (cdte_ctrl is the HIGH nibble, so the mask is 0x40 not 0x04); `list_devices` read 8 KB of a 344,721-byte udev DB; `mount_count` never incremented; `network_probe_host` turned any hostname into 0.0.0.0 = localhost; `ppoll` rejected the conventional -1 timeout. The 8 mock-sysfs tests deferred since April found the two headline bugs — their "blocker" had been stale the whole time. 2.3.4 — P(-1) audit/refactor/hardening/security sweep (ten adversarially-verified dimensions; full write-up in `docs/audit/2026-08-19-audit.md`). No finding survived at HIGH. Fixed: sakshi spans leaked on 18 error paths — the 16-slot stack behind a never-reset global means 16 leaks permanently kill ALL structured logging, measured 0→4 across four error paths and 0→0 after; every `struct stat` offset in `src/` was an x86_64 literal, so `query_permissions` read st_uid as the mode on aarch64 (second instance of the storage.cyr TOCTOU-guard bug — `src/` had ZERO named `STAT_*`), now per-target constants with agnos failing closed since its stat has no uid/gid at all; `network_list_mounted` had re-introduced the 8 KB `/proc/mounts` truncation audit MED-3 fixed, because that fix was inline rather than shared — now a common `read_procfs_text` that reports truncation; udev rule names and rule content were both injectable (path traversal into `O_CREAT|O_TRUNC`, and `RUN+=` runs as root). The span leak was found by a manual deferral review, NOT by the sweep — see 'What the sweep did not catch'. 2.3.3 — toolchain + dependency refresh plus the one regression it carried: cyrius 6.5.3 → 6.5.29, sakshi 2.4.6 → 2.4.10, patra 1.12.12 → 1.13.8 (6.5.29 bundles exactly the latter two, clearing both the shadow-lib and toolchain-drift warnings). patra ≥1.13.6 REJECTS a >255-byte STR (`PATRA_ERR_ROWSZ`) where ≤1.12.12 truncated it silently, and yukti discarded all 12 `patra_exec` returns — so any device with a >255-byte identifier stopped being recorded at all, silently. Reachable: `_read_sysfs_attr` reads into a `var attr_buf[256]`, one byte over the cap, and audio's USB `hw_id` concatenates two such reads. Fixed by clamping in `_sql_escape_str` (the single funnel both stored values and WHERE literals pass through, so they still match — this also repairs `is_known`, broken under 1.12.12 too) and by routing the 8 mutating writes through a new `_db_exec` that warns on non-`PATRA_OK`. New boundary tests at 254/255/256/300 bytes, verified to produce 7 failures when the clamp is disabled. The bump broke CI's format gate — 6.5.29's `cyrius fmt <file>` no longer prints to stdout, it rewrites in place, so the gate's `diff <(cyrius fmt $f) $f` compared empty-vs-file and failed all 24 gated sources on a correctly-formatted tree; moved to `cyrius fmt $f --check`. 8 files reformatted to the current canonical continuation indent, proven whitespace-only (`git diff -w` empty) and semantically inert (byte-identical DCE binary). patra's public function set and error constants are unchanged 1.12.12 → 1.13.8; the deltas are behavioural (WHERE type mismatches now error, over-long STR now errors, WAL v3 → v4 with a database identity). 2.3.2 — raw syscall cleanup: 40 numeric `syscall(N, …)` sites outside `src/` migrated to stdlib wrappers. 20 raw `syscall(87)` unlinks were `timerfd_gettime` on aarch64, writing 32 bytes through an uninitialised register and corrupting the test counters — the aarch64 suite reported `182 passed, 0 failed` instead of 658, masking 2 real failures. CI now rejects raw numeric syscalls. 2.3.1 — completed the 2.3.0 agnos ABI sweep: `_yk_mkdir` (agnos
  `sys_mkdir` is `(path, pathlen)`, POSIX is `(path, mode)` — same arity, so no
  compiler diagnostic) and `_yk_umount2` (`sys_umount2` does not exist on agnos;
  fails closed rather than routing to the 0-arity `sys_umount` stub that returns
  success). Toolchain pin 6.5.2 → 6.5.3 with `cyrius.lock` regenerated — it had
  been frozen at 6.4.67-era stdlib, which was masking an undefined `xrmdir`.
  2.3.0 — six agnos syscall ABI mismatches, one of them (`sys_mount`) fabricating
  success. 2.2.1 — audio domain follow-on: `SUBSYSTEM=sound` events with `pcmC*D*` DEVPATH filter classify as `DC_AUDIO`; new `audio_devices` table + `device_db_record_audio_seen`/`_audio_known`/`_audio_last_seen`/`_audio_count` API key persistence by `hw_id` so re-plugging carries history forward. 2.2.0 — audio device discovery via new `src/audio.cyr` (enumerates ALSA PCM devices over `/dev/snd/` + `/proc/asound/` with PCI-BDF / USB-VID:PID anchored hw_ids; surfaces the typed descriptor adapter API for vani 0.3.x's `vani_open_yukti(desc, direction)`). `DC_AUDIO = 9` appended to DeviceClass. Fixed long-standing `_parse_uevent_key` bug in gpu.cyr (was returning whole uevent text instead of value). 2.1.4 — aarch64 *runtime* correct (33 raw-number `syscall(N, …)` sites migrated to stdlib wrappers / `SYS_*` constants; new `src/syscalls.cyr` adds arch-conditional definitions for socket-family + statfs / newfstatat / clock_gettime / ppoll where stdlib has gaps; `udev_monitor_poll` switched poll→ppoll for arch portability). 2.1.3 — aarch64 cross-build clean (30 SYS_OPEN/SYS_CLOSE/SYS_UNLINK sites migrated to stdlib wrappers; patra dep bumped 1.1.1 → 1.9.2 with the matching migration). Kernel-safe subset, multi-profile dist, P(-1) security audit closed (all HIGH/MED/LOW fixed), dual-layer / dual-sided disc support, audio CD ripping API, fuzzed parsers (uevent, mount table, partition table).
- **Toolchain**: Cyrius 6.7.18 (`cyrius.cyml: cyrius = "6.7.18"`)
- **Integration**: consumed by jalwa (hardware: USB, optical) and vani
  (the `yukti_audio_*` descriptor API); aethersafha, argonaut, the AGNOS
  file manager and the AGNOS kernel (kernel-safe subset) are planned
  consumers that do not include yukti yet (2.4.0's downstream check)

## Consumers

| Project      | Usage                                              |
|--------------|----------------------------------------------------|
| jalwa        | Auto-import on USB attach, optical handling        |
| vani         | `yukti_audio_*` descriptor API (`vani_open_yukti`)  |
| file manager | Planned: device sidebar (USB, optical, block, net) |
| aethersafha  | Planned: mount/unmount notifications               |
| argonaut     | Planned: automount of removable media              |
| AGNOS kernel | Planned: `dist/yukti-core.cyr` PCI tables (the kernel-safe subset is designed for it, not consumed yet) |

## Dependencies

- **Cyrius stdlib** — `syscalls`, `string`, `alloc`, `str`, `fmt`, `vec`,
  `hashmap`, `io`, `fs`, `result`, `process`, `fnptr`, `chrono`,
  `freelist`, `atomic`, `sync`, `thread_local`, `sakshi`,
  `patra` (ships with Cyrius 6.7.18). `atomic`, `sync` and
  `thread_local` are patra's transitive requirements — cyrius 6.4.x+
  requires them named explicitly in `[deps].stdlib`. Since 2.3.18
  `dist/yukti.deps` lists the 16 leaves the bundle calls into, and the
  bundle opens with the matching compile-verified `# Requires` block.
- **sakshi** 2.5.10 — structured logging (first-party stdlib fold)
- **patra** 1.16.6 — persistent device history (first-party stdlib fold)

sakshi and patra are cyrius stdlib folds, named in `[deps].stdlib` since
2.3.18: the versions are whatever the pinned cyrius bundles, byte-identical
to those tags' `dist/` bundles, and a newer tag reaches yukti only through
the cyrius release that folds it. Never pin ahead of the fold.

No external deps. No FFI. No libc. All first-party, pinned in
`cyrius.cyml` and SHA-locked in `cyrius.lock`.

## Quick Start

See [`docs/development/cyrius-usage.md`](docs/development/cyrius-usage.md)
for the full command reference: build, test, bench, fuzz, distlib
(multi-profile), deps lock/verify, and release.

At a glance:

```bash
cyrius deps                              # resolve deps into lib/
cyrius build src/main.cyr build/yukti    # build CLI
cyrius test tests/tcyr/yukti.tcyr        # 1452 assertions
cyrius distlib                           # → dist/yukti.cyr (full)
cyrius distlib core                      # → dist/yukti-core.cyr (kernel-safe)
```

## Architecture

```
src/
  lib.cyr          — include chain (deps + domain modules, in order)
  main.cyr         — CLI entry point (device enumeration)
  syscalls.cyr     — _yk_* bridges over the stdlib syscall wrappers
                     (agnos ABI splits + fail-closed arms); no raw
                     syscall since 2.3.17
  error.cyr        — 16 error kinds, heap-allocated error structs
  core.cyr         — kernel-safe enums, struct layouts, accessors
  pci.cyr          — kernel-safe PCI class/vendor tables + predicates
  device.cyr       — userland constructors, serializers, sysfs queries
  event.cyr        — DeviceEvent, EventCollector, listener dispatch
  storage.cyr      — Filesystem enum, mount/unmount/eject, /proc/mounts
  optical.cyr      — DiscType, tray control, TOC reading via ioctls
  udev.cyr         — UdevEvent, sysfs enumeration, netlink monitor
  linux.cyr        — LinuxDeviceManager (ties modules together)
  udev_rules.cyr   — rule rendering, validation, udevadm wrappers
  partition.cyr    — MBR + GPT table reading
  device_db.cyr    — persistent device history via patra
  network.cyr      — SMB/NFS mount helpers
  gpu.cyr          — GPU probe via sysfs
  audio.cyr        — ALSA PCM enumeration + vani descriptor adapter
programs/
  core_smoke.cyr   — kernel-safe invariant check (core + pci only)
dist/
  yukti.cyr        — full userland bundle (`cyrius distlib`)
  yukti-core.cyr   — kernel-safe bundle (`cyrius distlib core`)
tests/tcyr/        — 1452 assertions across all modules
tests/bcyr/        — benchmarks with batch timing
fuzz/              — 3 fuzz targets (uevent, mount table, partition table)
docs/benchmarks/   — auto-generated results.md + history.csv
cyrius.cyml        — package manifest (toolchain pin, [deps], [lib.*] profiles)
cyrius.lock        — SHA256 lockfile for every lib/*.cyr dep
```

**Include order matters.** `src/lib.cyr` declares the full chain: stdlib
first, first-party deps, then domain modules in dependency order.
Stdlib includes live **only** in `lib.cyr` — never in individual
domain modules. Domain modules are flat: zero transitive includes,
which is what makes `cyrius distlib` (strip-include concatenation)
produce a compile-clean bundle.

## Key Constraints

- **Kernel-safe subset is sacred** — `core.cyr` + `pci.cyr` must have
  zero alloc, zero syscalls, zero stdlib dependencies. The
  `programs/core_smoke.cyr` smoke test is the tripwire.
- **All values are i64 or fixed-size strings** — matches Cyrius type system.
- **No floating point** — integer math only.
- **Manual struct layout** — `alloc()` + `load64`/`store64` with named
  offset constants (`DI_LABEL`, `DH_TEMP`, ...). No anonymous offsets.
- **Enums for constants** — zero `gvar_toks` cost vs. `var` globals.
- **str_builder for formatting** — avoid temporary allocations.
- **Bump allocator for long-lived data**; freelist for data with
  individual lifetimes (e.g. event collectors).
- **sakshi logging on all device operations** — structured observability
  across attach/detach/mount/eject.
- **No raw syscalls** — every kernel call goes through a stdlib wrapper
  (`sys_*`, or the portable `x*` family in `lib/io.cyr`) or a `_yk_*`
  bridge in `src/syscalls.cyr` where agnos lacks the wrapper. Never
  `syscall(N, …)` or `syscall(SYS_*, …)` — a named number hard-codes one
  target's ABI just like a literal. There is no exception: `_yk_ppoll`
  was the last one until 2.3.17 (`sys_ppoll`), and CI allows no site. No local `SYS_*`
  or `O_*` declarations — they shadow the stdlib's per-target values
  program-wide. No libc wrappers.

## Development Process

### P(-1): Scaffold Hardening (before any new features)

0. Read roadmap, CHANGELOG, open issues — know what was intended
1. Cleanliness: `cyrius build` (0 warnings), `cyrius lint` (0 warnings),
   `cyrius fmt --check` diff-clean, `cyrius vet src/lib.cyr` clean (vet
   does not recurse: `src/main.cyr` reaches one dep, the 2.3.6 gate audit)
2. Test sweep: 1452+ assertions pass, fuzz harnesses pass
3. Benchmark baseline: `cyrius bench tests/bcyr/yukti.bcyr`, save CSV
4. Internal deep review — gaps, optimizations, correctness, docs
5. External research — udev / sysfs / block-layer changes since last pass
6. Security audit (see below) — file findings in `docs/audit/YYYY-MM-DD-audit.md`
7. Additional tests / benchmarks from findings
8. Post-review benchmarks — prove the wins
9. Documentation audit — CLAUDE.md, roadmap, CHANGELOG, cyrius-usage.md
10. Repeat if heavy

### Work Loop (continuous)

1. Work phase — new features, roadmap items, bug fixes
2. Build check: `cyrius build src/main.cyr build/yukti` — 0 warnings
3. Test + benchmark additions for new code
4. Internal review — performance, memory, correctness
5. **If `core.cyr` or `pci.cyr` changed**: rebuild and run `core_smoke`
6. Security check — any new syscall usage, user input handling, buffer
   allocation reviewed for safety
7. Documentation — CHANGELOG, roadmap, docs
8. Version check — `VERSION`, `cyrius.cyml`, CHANGELOG header in sync
9. Return to step 1

### Security Hardening (before release)

1. **Input validation** — every function accepting external data
   (`/proc/mounts`, uevent strings, partition tables, sysfs) validates
   bounds, types, ranges before use
2. **Buffer safety** — every `var buf[N]` and `alloc(N)` verified:
   N in bytes, max offset < N, no adjacent-variable overflow
3. **Syscall review** — every `syscall()` / `sys_*()` reviewed: args
   validated, return values checked, error paths handled
4. **Pointer validation** — no raw deref of untrusted input without
   bounds check
5. **No command injection** — no `sys_system()` / `exec_cmd()` with
   unsanitized input. Use `exec_vec()` with explicit argv
6. **No path traversal** — mount-point paths validated against allowed
   directories; no `../` escape
7. **Known CVE check** — review against current udev / kernel block-layer
   CVEs
8. **File findings** — `docs/audit/YYYY-MM-DD-audit.md` with severity,
   file, line, fix

Severity levels: **CRITICAL** (exploitable immediately) / **HIGH**
(moderate effort) / **MEDIUM** (specific conditions) / **LOW**
(defense-in-depth).

### Closeout Pass (before every minor/major bump)

Ship as the last patch of the current minor (e.g. 1.2.5 before 1.3.0):

1. Full test suite — 1452+ pass, 0 failures
2. Benchmark baseline — `cyrius bench`, save CSV for comparison
3. Dead code audit — review `dead:` list from `cyrius build`, remove
   unreferenced source
4. Stale comment sweep — grep for old version refs, outdated TODOs,
   stale "pending Cyrius X.Y.Z" comments
5. Security re-scan — grep for new `sys_system`, unchecked writes,
   unsanitized input, buffer size mismatches
6. Downstream check — jalwa and vani build and pass their tests against
   the new version. They include `lib/yukti.cyr` from the pinned cyrius
   snapshot, so a changed bundle body reaches them only at the next fold:
   until then, grep them for the APIs whose behaviour changed
7. CHANGELOG / roadmap sync — docs reflect current state; version
   numbers consistent across `VERSION`, `cyrius.cyml`, CHANGELOG header,
   intended git tag
8. Kernel-safe invariant — `core_smoke` passes; `dist/yukti-core.cyr`
   contains zero `alloc` / `sys_*` / `syscall` references
9. Full build from clean — `rm -rf build lib && cyrius deps &&
   cyrius build` passes clean; both dist bundles regenerate clean

### Task Sizing

- **Low/Medium effort**: batch freely — multiple items per work loop cycle
- **Large effort**: small bites only — break into sub-tasks, verify each
- **If unsure**: treat it as large

### Refactoring Policy

- Refactor when the code tells you to — duplication, unclear
  boundaries, measured bottlenecks
- Never refactor speculatively. Wait for the third instance
- Every refactor passes the same test + fuzz + benchmark gates as new code
- 3 failed attempts = defer and document

## Key Principles

- **Correctness is the optimum sovereignty** — if it's wrong, you don't
  own it, the bugs own you
- **Never block on an upstream bug** — work around it in yukti (private
  `_yk_` / `_YK_` names), comment the workaround with the upstream issue's
  path, and remove it when the fix folds in. 2.4.1's three: sakshi's TSC
  exit, the missing `STATFS_FRSIZE`, the missing fd-based mount API
- **Numbers don't lie** — never claim a performance improvement without
  before/after benchmark numbers. The CSV history is the proof
- **Own the stack** — zero external dependencies; direct syscalls
- **No magic** — every operation measurable, auditable, traceable
- Test after EVERY change, not after the feature is done
- ONE change at a time — never bundle unrelated changes
- Fuzz every parser path — uevent, mount table, partition tables
- Programs must call `main()` at top level (`main();`, as
  `src/main.cyr` and `programs/core_smoke.cyr` do) — never a raw
  `syscall(60, …)` exit, which the raw-syscall gate rejects
- `cyrius build` handles everything — NEVER use raw `cat file | cc5`
- Source files only need project includes — deps auto-resolve from
  `cyrius.cyml`
- Every buffer declaration is a contract: `var buf[N]` = N bytes

## Cyrius Conventions

The full list of Yukti-relevant Cyrius idioms (buffer semantics,
`str_split` byte separators, `run()` arity, flat namespace rules, etc.)
lives in [`docs/development/cyrius-usage.md`](docs/development/cyrius-usage.md).
Read it before writing a module — avoiding the common traps
(`var buf[N]` is N BYTES; inside a function it is per-call stack storage
since cyrius 6.3.15, and only an array past the ~120 KiB frame budget falls
back to one static buffer, with a compiler warning; no closures over
locals; a top-level `var x = f();` runs at program start) saves a lot of
debug time. The 2.3.5 "`continue` acts as `break`" caveat was cyrius's
nested-`continue` patch-index bug, fixed in 6.6.3 (and its for-in-while
variant in 6.6.20); `break` has been reliable since 3.4.6.

## CI / Release

- **Toolchain pin**: `cyrius = "6.7.18"` in `cyrius.cyml`. Release and CI
  both read from the manifest; no hardcoded versions in YAML
- **Dead code elimination**: `cyrius build` already strips unreachable
  functions; the `dead:` report is informational
- **Tag filter**: release workflow triggers on `tags: ['[0-9]*']` — semver only
- **Version-verify gate**: release asserts `VERSION == cyrius.cyml version ==
  git tag` before building
- **Lint gate**: CI runs `cyrius lint` per source; treat warnings as errors
- **Format gate**: CI runs `cyrius fmt <file> --check` per source. Must be
  `--check` — the no-flag `cyrius fmt <file>` rewrites in place and prints
  nothing on 6.5.29, so diffing its stdout fails every file and mutates the
  checkout (fixed at 2.3.3)
- **Lock gate**: CI runs `cyrius deps --verify` against committed
  `cyrius.lock`; mismatch fails the build
- **Dist gate**: CI regenerates `dist/yukti.cyr` and `dist/yukti-core.cyr`
  via `cyrius distlib` and `cyrius distlib core`; both must compile-check
  clean
- **Kernel-safe gate**: CI builds and runs `programs/core_smoke.cyr` —
  non-zero exit fails the build
- **Raw-syscall gate** (security job, 2.3.12): any `syscall(` in `src/`,
  `programs/`, `tests/` or `fuzz/` fails. The check strips comments
  first. There is no allowed site since 2.3.17 (`_yk_ppoll`'s line was
  the last exception), and a file-count floor keeps the scan from passing
  vacuously. Numeric flags passed to `xopen` / `file_open` / `sys_open`
  fail as well.
- **Stdlib-name gate** (build job, 2.3.13): no enum member (valued or
  bare), top-level `var` or top-level `fn` in `src/` may take a name the
  installed stdlib declares (every
  platform peer and every fold). Globals are program-wide and the last
  definition wins, so a redeclaration changes the value for every
  consumer. Private constants take a `_YK_` prefix. No name is
  allowed: `PCI_VENDOR_AMD`'s allowance went at 2.4.1 (no stdlib file
  declares it since mabda renamed its copy), and `SYS_PPOLL`'s with
  `_yk_ppoll` at 2.3.17.
- **Warning gate** (2.4.1): every target (x86_64, aarch64, agnos,
  Windows, both Mach-O, the suite, the bench) builds with zero compiler
  warnings; one fails the build.
- **qemu gate** (2.4.1): the suite runs under qemu-aarch64 and under
  qemu-x86_64, plus the CLI under qemu-x86_64. qemu-x86_64's CPU has no
  invariant TSC, so this is the gate for the sakshi clock workaround in
  `src/syscalls.cyr`.
- **Poison gate** (2.4.1): the suite also runs with `CYRIUS_POISON=1`; a
  double free or use after free in yukti's paths stops it (exit 86).
- **Assertion floor** (2.4.1): the Test step fails below 1452 passed
  assertions. Raise it with the count, never lower it. The count must not
  depend on the host: a test whose subject differs by machine (is `/tmp` a
  mount point, is the user root) runs the same assertions everywhere and
  expects that machine's answer.
- **Predicate gate** (2.5.0): every public fn named like a predicate
  (`is_*`, `has_*`, `*_is_*`, `*_has_*`) declares `: bool`.
- **Concurrency**: CI uses `cancel-in-progress: true` keyed on workflow + ref

## Key References

- [`docs/development/cyrius-usage.md`](docs/development/cyrius-usage.md)
  — toolchain commands, distlib profiles, lint/fmt gates
- [`docs/architecture/overview.md`](docs/architecture/overview.md)
  — module map, data flow, struct layouts
- [`docs/development/roadmap.md`](docs/development/roadmap.md)
  — milestones, backlog, future
- [`docs/development/threat-model.md`](docs/development/threat-model.md)
  — attack surface, mitigations
- [`docs/benchmarks/results.md`](docs/benchmarks/results.md)
  — latest numbers
- [`docs/benchmarks/history.csv`](docs/benchmarks/history.csv)
  — regression baseline
- `CHANGELOG.md` — source of truth for all changes

## DO NOT

- **Do not commit or push** — the user handles all git operations
- **NEVER use `gh` CLI** — use `curl` to GitHub API only
- Do not add external dependencies — first-party only
- Do not skip benchmarks before claiming performance improvements
- Do not skip fuzz verification before claiming a parser works
- Do not use `mod` directives (causes namespace prefixing issues)
- Do not add Cyrius stdlib includes in individual `src/*.cyr` files —
  `src/lib.cyr` owns the whole include chain
- Do not use `sys_system()` with unsanitized input — command injection risk
- Do not add alloc / syscall usage to `core.cyr` or `pci.cyr` — breaks
  the kernel-safe invariant
- Do not re-vendor stdlib or first-party deps into `src/` — `cyrius
  deps` manages `lib/`
- Do not hardcode toolchain versions in CI YAML — read `cyrius.cyml`
- Do not shell out to `cc5` directly — always go through `cyrius <subcommand>`
