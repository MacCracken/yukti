# Roadmap

Forward-looking only. `CHANGELOG.md` is the authoritative record of
completed work — don't duplicate it here.

## Cyrius 6.7.18 pin (2.4.0) — open items

The pin is `cyrius = "6.7.18"`, with the stdlib folds it ships (sakshi 2.5.10,
patra 1.16.6), named in `[deps].stdlib` since 2.3.18.

- [ ] **The stdlib-name gate does not read `const`.** CI's "No stdlib
      names redeclared" step collects enum members, top-level `var`s and
      `fn`s only. The stdlib declares top-level `const`s (33 of its
      modules at 6.7.18, 22 at 6.7.9; among them the folded sakshi's
      private `_SK_SYS_*`, math, process and the TLS stack), and a `const`
      beside a same-name `var` is a hard compile error. Add `const` to the
      declaration pattern on both sides.
- [ ] **The gate covers stdlib folds, not other first-party bundles.**
      goonj's `DH_SIZE = 88` collided with yukti's `DH_SIZE = 24` in
      dhvani's unit and corrupted goonj's heap (fixed in goonj 2.3.2; the
      archived filing is
      `docs/development/issues/archive/2026-11-08-dh-size-collides-with-goonj.md`).
      goonj is not a cyrius fold, so the stdlib-name gate could not see
      it. A cross-bundle scan over the first-party bundles that are
      included beside yukti (vani, jalwa's tree) would catch the next one
      before a consumer does.

What is left needs a macOS host or an agnos kernel (real aarch64 Linux
shipped in 2.4.0: 845/845 on a Cortex-A72 Pi 4):

- [ ] **Run the suite on ecb (macOS-arm64).** The raw 8/16/24/32 offsets that
      broke Darwin are gone, but no yukti build has ever run on macOS.
      Both Mach-O builds compile (`CYRIUS_MACHO_ARM=1 cyrius build
      --aarch64`, `CYRIUS_MACHO=1 cyrius build`) with no yukti warning:
      ppoll declines on macOS (`sys_ppoll`, -78, since 2.3.17; 2.3.14's
      `_yk_ppoll` before it), and 2.3.13 removed the `O_NONBLOCK`
      redefinition. 2.3.17's ppoll probe ran on ecb and ach (-78 on both);
      the suite itself has not.
- [ ] **agnos: run the statfs / lstat bridges on a real kernel.**
      Disassembly shows `_yk_statfs` reaching statfs #103 and `_yk_lstat`
      reaching lstat #102, and the 9001–9010 stub band is gone. The
      2026-12-06 audit (I229) reports both correct on agnos 1.57.19
      (QEMU + KVM + OVMF) and under mirshi 1.13.1. That is an audit
      agent's run, not yet repeated here; close this once a repeatable
      script (e.g. `scripts/agnos-runtime.sh`) has run it.

## Audit follow-through — 2.3.x residue

2.3.4 was the P(-1) audit / refactor / hardening / security sweep. The
findings it fixed are in `CHANGELOG.md`; the full write-up with severity,
file:line and refuted claims is
[`docs/audit/2026-08-19-audit.md`](../audit/2026-08-19-audit.md).

2.3.5 took the confidently-wrong-answer batch and the test-credibility
work; 2.3.6 audited every CI gate by deliberately breaking what each one
checks (5 of 16 were broken, and a 6th category had no gate at all);
2.3.7 closed the memory-retention theme; 2.3.8 took the
untrusted-input correctness batch. These are what remains. All were independently
re-verified; none is speculative. Everything here is a REPAIR: no item in
this list adds public surface, so it all belongs in patch releases (the 2.3.x line
then, 2.4.x now).

### Memory retention — residue after 2.3.7

2.3.7 fixed the three findings under this heading (`DeviceInfo` recycle
list, `udev_monitor_run` per-event leak, `device_db_open` fd leak). Two
ownership questions it deliberately did NOT settle:

- [ ] **`DeviceInfo`'s `Str` fields are still bump-allocated and never
      reclaimed** — 88 bytes per device (a 24-byte device id plus 16 bytes
      per Str). `device_info_new` and the `di_set_*` setters store
      caller-allocated pointers **without copying**, so `device_info_free`
      cannot free them without double-freeing memory the caller may still
      hold. This is what `enumerate_devices_into(pool)` (2.6.0) is really
      for: it is filed there as an ergonomics idea and is actually the
      ownership model this needs. Retention went 272 -> 88 B/device in
      2.3.7; closing the last 88 needs that API.
- [ ] **The `DeviceEvent` dispatched to a listener is never freed.**
      `_udev_handle_event` frees it only on the filter-reject path.
      `fncall1(listener_fn, dev_event)` hands the pointer downstream and
      nothing frees it today, so a listener that RETAINS the event is
      currently correct — freeing after dispatch would be a use-after-free
      for every existing consumer. Settling this means documenting whether
      a listener may retain, which is a contract decision for the
      consumers (jalwa, argonaut, aethersafha, file manager), not a
      unilateral repair.
- [ ] **The `DeviceInfo` recycle list has no double-free detection.**
      A plain LIFO threaded through `DI_ID`; freeing the same block twice
      makes it cyclic. The stdlib freelist has poison mode, but routing
      `DeviceInfo` through `fl_alloc` was measured to cost 129 -> 243 ns on
      `device_info/create` because that path creates without freeing. If
      double-frees become a real risk, a cheap generation tag in an unused
      field would catch them without the allocator cost.

### Correctness — residue after 2.3.8

- [ ] **`filesystem_usage`'s statfs guards are not gated.** The real syscall
      will not return hostile values on demand, so the rejection paths
      (non-positive/implausible `f_bsize`, negative `f_blocks`, byte-product
      overflow) have no test that fails when they are removed. The test
      asserts a real mount reports sanely and checks the replacement scaling
      arithmetic directly, which is not the same thing. Gating this properly
      needs a seam — either a `_statfs_usage_from(buf)` split from the syscall
      (the shape used for `_udev_handle_event` and `_audio_parse_cards_text`),
      or a mock FUSE mount.
- [ ] **The GPT `entry_start_lba` guard is not gated.** Removing it still
      passes the fuzzer: a wild seek reads nothing, the loop breaks, and the
      observable outcome is identical to a rejected header. It is
      defense-in-depth against handing a wrapped negative offset to a seek.
      Gating it means observing the seek offset itself.

### Hardening (defence-in-depth)

- [ ] **ANSI escape injection to the terminal.** `src/main.cyr:49` writes
      device-controlled sysfs/uevent strings verbatim.
- [ ] **`validate_mount_point` is a denylist, not an allowlist**
      (`_is_forbidden_mount`, `src/storage.cyr`), and `/mnt-evil` passes a
      `/mnt` prefix test. An allowlist decides WHERE consumers may mount
      (argonaut's automount, jalwa's import, the file manager), so it is a
      consumer contract to settle with them, not a unilateral repair.
      (`storage_unmount`'s `rmdir` gate, filed beside this item, was fixed
      in 2.3.16.)
- [x] **`lib/fs.cyr`'s `dir_list` / `is_dir` scratch reentrancy** —
      closed by the 2026-12-06 audit (I023). This item assumed a fn-local
      `var buf[N]` is static data. Since cyrius 6.3.15 it is per-call,
      per-thread stack storage up to the ~120 KiB frame budget (measured: a
      recursive fn keeps its own 16-byte array at each depth), so the
      stdlib's "per-call and therefore per-THREAD" comment is right and
      the 4 KiB scratch is reentrant.
### Structural / test quality

- [ ] **Adopt `defer { sakshi_span_exit(); }`.** Verified to run on every
      early-return path in cyrius 6.5.29, including from inside a loop, and
      recommended by sakshi's own header comment. Makes the 2.3.4 span-leak
      class structurally impossible instead of relying on 18 sites staying
      correct. Deferred because it also changes **which work falls inside
      the measured span** — `storage_unmount` and `network_mount` exit their
      span partway through and then do more work.
- [ ] **`core_smoke` asserts no struct-layout offset.**
      `programs/core_smoke.cyr:62`. It checks the exported constants but not
      the `DI_*` / `DH_*` offsets the AGNOS kernel actually depends on, so
      that ABI could shift without the tripwire firing.
- [ ] **The two `remove_rule` assertions added in 2.3.4 still pass either
      way** — with validation disabled `remove_rule` proceeds to `xunlink`
      a nonexistent path and still errors, so the assertion cannot tell
      "rejected by validation" from "unlink failed". The name gate itself
      is covered by the four `validate_rule` assertions. (The other
      cannot-fail assertions were replaced in 2.3.5.)
- [ ] **`pci_device_name` silently ignores `device_id`.** `src/pci.cyr`.
      The deferral is now cross-referenced and CI gates on that (2.3.6), but
      the API still takes an argument it discards — a caller cannot tell.
- [ ] **`storage_eject` duplicates `optical.cyr`'s eject path** with its own
      ioctl constant (`src/storage.cyr:695`); the nvme and mmcblk branches
      at `:708` are byte-identical.
- [x] **`LDM_MONITOR_THREAD` is written once and never read.**
      `src/linux.cyr:22`. Removed in 2.5.0 (audit I096): the manager's
      monitor runs on the caller's thread through `linux_dm_run_monitor`.
- [ ] **`continue`-as-`break` sweep.** 2.3.5 measured `enumerate_devices`'
      partition loop running 1 of 5 iterations because `continue` aborted
      it, and fixed that loop by restructuring to nested `if`. **The
      trigger was never isolated** — six synthetic reproductions (var after
      the continue, nested loops, var loop bounds, allocation in the body,
      allocation in the guard, two guards) all behave correctly, so the
      minimal case is unknown. 27 other `continue` sites remain in `src/`;
      most have test or benchmark coverage demonstrating they iterate
      fully, and none was rewritten on a hypothesis. Verify each
      empirically — a counter in the real function, as 2.3.5 did — rather
      than by inspection. Worth an upstream cyrius report once a minimal
      repro exists.

      **Lead:** cyrius 6.6.3 fixed a `continue` that bound one loop too far
      out (CHANGELOG [6.6.3]).
      - A nested loop reset the shared continue-patch index, so an inner
        `continue` could be patched to the OUTER loop's latch.
      - A `while` nested in a `for` sent its `continue` to the `for`'s step.

      Either would end an inner loop after one iteration, which matches the
      2.3.5 symptom. Rebuild the pre-2.3.5 partition loop under the current
      pin and check it iterates 5 of 5 before sweeping the other 27 sites.

### Upstream

- [x] **The agnos socket bridges could call through.** Done in 2.5.0 (audit
      I176): the five bridges are gone; `network_probe_host` still stops at
      `fd_set_nonblocking` (-38) on agnos. cyrius 6.7.9's
      agnos peer defines `sys_ioctl` / `sys_fstatat` (-38), so 2.3.17
      dropped `_yk_ioctl`; `_yk_lstat` stays (its agnos arm is the real
      lstat #102). The agnos peer has had real TCP `sys_socket` /
      `sys_bind` / `sys_connect` since cyrius 6.6.17, but the `_yk_socket`
      family still returns -ENOSYS there, so `network_probe_host` fails on
      agnos although agnos could connect.

## Resolved in 2.3.4

- [x] **`st_mode` read at the x86_64 offset on every architecture.** The
      2.3.3 filing named only `src/storage.cyr:575` (the TOCTOU symlink
      guard, which on aarch64 compared a **uid** against `S_IFLNK` and so
      could never fire). The 2.3.4 sweep found a **second instance** —
      `src/device.cyr:157` `query_permissions`, flagged independently by
      three dimensions, reading st_uid as the mode and st_gid as the uid on
      aarch64 — and that a *third* fact made it a pattern rather than a
      slip: `src/` contained **zero** named `STAT_*` constants. Every stat
      offset in the tree is now the stdlib's per-target constant. The agnos
      build then caught what tests could not: agnos's `struct stat` has no
      uid/gid field at all, so `query_permissions` fails closed there
      rather than fabricating 0/0.

## Next patches — 2.4.x: the 2026-12-06 audit residue

Most of the audit's MEDIUM residue landed in 2.4.1's second and third passes.
That covers mount lookup by device number, eject, GPT integrity, 4Kn, logical
partitions, CD-Extra, per-call retention, and the monitor's per-event scratch
arena. A fourth pass worked around the three upstream bugs: sakshi's TSC exit,
`STATFS_FRSIZE`, and the fd-based mount API, via the `/proc/self/fd` pin.
Still open (`docs/audit/2026-12-06-audit.md`):

- [ ] **The 58 LOW / INFO findings** in the audit's appendix (33 marked 2.5.0, 24 later, 1 upstream): stale
      comments and docs, gate gaps, and defence-in-depth items. 2.5.0 took
      the 2.5.0 ones except I126 (needs the 2.6.0 allocator API), I167
      (`defer`, a refactor) and the cross-bundle half of I144; the 24
      "later" ones remain (see the audit's "Update: 2.5.0").

## 2.5.0: security hardening + prepared statements (code-complete, untagged)

(Planned as 2.4.0 until 2.4.0 became the cyrius 6.7.18 / native aarch64
minor.)

Second pass on the 2026-04-19 P(-1) audit. Pulls in cyrius
`lib/security.cyr` Landlock + `lib/random.cyr` getrandom
surfaces (flagged at 2.1.4 ship time as the next defense-in-depth
opportunity).

- [ ] **`open_tree(2)` + `move_mount(2)` mount path** — 2.4.1 closed the
      TOCTOU window (audit MED-2 / I163) with the `/proc/self/fd` pin, the
      workaround for cyrius 6.7.18 wrapping none of fsopen / fsconfig /
      fsmount / move_mount / open_tree (filed as cyrius
      `2026-12-06-stdlib-wraps-none-of-the-fd-based-mount-api.md`). Move to
      the fd-based API once the stdlib wraps it, then drop the pin's
      `/proc` dependency.
- [x] ~~**Landlock filesystem-access rules on mount points**~~ Dropped in
      2.5.0: a library cannot apply Landlock (irreversible for the host
      process), and the kernel denies a landlocked thread mount(2) at all.
      Was:
      restricts the mount syscall's filesystem write surface
      using `lib/security.cyr` (Cyrius 5.7.35). Layered on top
      of the existing path validation.
- [x] **`device_db` SQL layer → patra prepared statements** — Done in 2.5.0
      (audit I069): every value bound, prepared once per handle, with the
      lookup indexes (I074).
      replaces the string-escape defense from 2.0.0 audit
      HIGH-1. **Unblocked** — this said "depends on patra growing
      a `patra_bind_*` API; track upstream", and tracking upstream
      during the 2.3.3 dep bump found the API had already shipped.
      `patra_prepare` / `patra_bind_int` / `patra_bind_text` /
      `patra_finalize` are present in 1.13.8 at `lib/patra.cyr:6244,
      6467, 6482, 6277` — and were equally present in the *previously
      pinned* 1.12.12 (`5549, 5772, 5787`), so the item was never
      actually blocked at the pin it was written against.
      `patra_exec_prepared` / `patra_query_prepared` round out the
      surface. No upstream dependency remains; this is schedulable
      work whenever 2.5.0 opens.

- [x] **Public predicates → `: bool`.** Done in 2.5.0 (26 fns, gated in CI). 2.3.16 made the private
      mount-safety predicates `: bool`; the public ones
      (`filesystem_is_writable`, `disc_type_has_audio`, `pci_is_storage`,
      `device_info_is_mounted`, … — the predicate-shaped `pub fn`s) change
      their declared return type, which is a surface change, so they wait
      for this minor. The values read the same (0 / 1).
- [x] **Bind the udev group (2) — audit I198.** The kernel-facts
      classifier (2.4.1) gives bus and class from the kernel group.
      udevd's properties (filesystem label and type, model strings) need
      group 2. That means `SO_PASSCRED` plus an `SCM_CREDENTIALS` uid-0
      check in place of `nl_pid == 0`, and a libudev header parse (prefix
      `libudev\0`, magic `0xfeedcafe` big-endian at +8, properties offset
      and length at +16 / +20). The threat-model row moves with it. Keep
      group 1 as an explicit opt-in.
- [x] **Enumeration reads the udev database — audit I185.** Merge
      `/run/udev/data/b<MAJ>:<MIN>` (E: lines) into the synthetic event
      before `device_info_from_udev`, after the kernel-facts class. A SAT
      USB enclosure's record says `ID_BUS=ata`. Done: sysfs keys first,
      kernel keys never from a record, a record for another `diskseq`
      refused, `/run/udev/data` only for the real `/sys`.
- [x] **Preference keys for serial-less devices — audit I075.** Done:
      `device_db_key(info)`; a 0 or empty key is refused. The
      serial-keyed API cannot reach `_device_key`'s vendor:model rows, and
      every serial-less device shares one preference.
- [x] **`LinuxDeviceManager` ownership — audit I092.** The manager caches
      the DeviceInfo pointers `linux_dm_enumerate` returns, so a caller
      that frees them (the 2.3.7 contract) leaves `linux_dm_get` dangling.
- [x] ~~**Listener contract: copy what you keep.**~~ Decided against in
      2.5.0. The monitor's scratch arena (2.4.1) drops undelivered uevents for
      free, and a delivered one is copied to the heap (~1.5 KB) because 2.3.7
      lets a listener keep it. jalwa's handler does keep the delivered
      DeviceInfo (`jlw_hw_dev_insert`), so "the listener copies what it
      keeps" would make that path a use-after-free. Delivered events are the
      rare ones.
- [x] **`mount_options_set_options` setter — audit I160.** 2.4.1 honours
      the options string at offset 16 (VFS words to `MS_*`, the rest as
      mount data), but the only way to set it is a raw store. Done, with
      `: Str` setters, `mount_options_set_fs_type` and `MO_*` offsets (I151).

## Future minor — 2.6.0: device-shape extensions

- [ ] Container-aware enumeration (host vs container devices)
- [ ] M.2 / NVMe namespace reporting beyond the single-namespace
      default
- [ ] Bulk DeviceInfo pool with `enumerate_devices_into(pool)` —
      needs caller lifecycle cooperation; investigate alongside
      jalwa / argonaut integration to understand realistic
      consumer patterns.

## Toolchain integration opportunities

Small infrastructure wins. All three were re-verified present
under the 6.7.18 pin (2026-12-06, during the 2.4.0 bump: `cyrius
smoke --help`, `cyrius api-surface --help`, `fn test_each` in
`lib/test.cyr`). They are available now, not pending an upgrade,
and could land in any patch slot:

- [ ] **`cyrius smoke`** — replaces the manual build-then-run
      dance for `programs/core_smoke.cyr` with the upstream test
      harness.
- [ ] **`cyrius api-surface`** — public-API diff gate (names and
      arity; return types are already gated by the `cyrius header` step
      since 2.4.1). Formalises
      yukti's stable surface for AGNOS kernel / jalwa / argonaut /
      aethersafha / vani consumers and catches accidental breaking
      changes at PR time. Present but undocumented in `--help`;
      needs a `docs/api-surface.snapshot` seeded via
      `cyrius api-surface --update`.
- [ ] **`lib/test.cyr` `test_each`** — table-driven dispatch could
      compress homogeneous blocks of `tests/tcyr/yukti.tcyr`
      (e.g. `test_audio_parse_pcm_rejects_invalid`'s 12-case
      sweep, the disc-type predicates, the filesystem
      string-roundtrip tests).

## Ecosystem integration tracking

Downstream consumer status — yukti-side API is in place; these
track the consumer-side work and which yukti release unblocked
each:

| Consumer    | Integration                                        | Status                                |
|-------------|----------------------------------------------------|---------------------------------------|
| jalwa       | Hotplug → detect → mount → import pipeline         | yukti API ready (block/optical)       |
| argonaut    | Policy-driven automount on boot                    | yukti API ready                       |
| aethersafha | Notifications for mount/unmount events             | yukti API ready                       |
| vani        | Audio device discovery → descriptor → open         | unblocked by 2.2.0 — vani 0.3.x ready |
| AGNOS kernel| `dist/yukti-core.cyr` PCI tables + DeviceClass     | designed for since 2.0.0; not consumed yet (2.4.0 downstream check) |

## Future / unscheduled

Ideas we're not committing to yet — park here if interesting
but not scheduled.

- [ ] Optional compression of mount history records in patra
