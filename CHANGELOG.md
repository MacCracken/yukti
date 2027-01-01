# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.5.5] - 2027-01-01

A patch release on cyrius 6.8.8, whose compiler can make an optimized build.
yukti's code is 2.5.4's: the bundle differs in its version line and in one
comment, so nothing a program does with yukti changes. It runs faster: over the
46 benchmarks (geometric mean) it takes 32 % fewer instructions than 2.5.4 on
its pin, and 57 % fewer as an optimized build.

Verification:

- **Tests:** 1521/1521 in `yukti.tcyr`, 57/57 in `yukti_alloc_reset.tcyr`,
  10/10 in `yukti_system_paths.tcyr` and 15/15 in `yukti_raw_include.tcyr` on
  x86_64, as a plain and as an optimized build; 1510/1510 and 54/54 under the
  poison allocator, both builds. The first three also under `qemu-aarch64` and
  `qemu-riscv64`, and the first two under `qemu-x86_64` in both builds. Both
  builds write the same log but for its times.
- 2.6 million random inputs (uevents, mount tables, partition tables, rules,
  udevadm and ALSA texts) give the same answers in 2.5.4, 2.5.5 and 2.5.5
  optimized. 262,500 more give the same ones on aarch64 and riscv64 too.
- No hardware run was made for this release, and the optimized code for Intel
  macOS and agnos was compiled and not run.

### Changed

- **A program can have yukti optimized** (x86_64 Linux, Intel macOS and agnos;
  cyrius 6.8.8). The switch is the program's own: `cyrius build --release`, or
  `release = true` under `[build]` in its manifest. Nothing in yukti has to be
  set, and every answer is the same.
- **What it gives.** Instructions and nanoseconds of one call, for twelve of the
  46 rows of `tests/bcyr/yukti.bcyr`. All of them, and how they were measured,
  are in `docs/benchmarks/optimized-build.md`.

  | | 2.5.4, cyrius 6.8.6 | 2.5.5 | 2.5.5, optimized |
  |---|---:|---:|---:|
  | `create`, a `DeviceInfo` | 1,436 · 62 | 907 · 46 | 616 · 39 |
  | `push_100`, 100 events into a collector | 12,680 · 848 | 8,809 · 603 | 6,613 · 548 |
  | `filesystem_parse`, `"ext4"` to its number | 508 · 14.7 | 330 · 10.1 | 207 · 8.0 |
  | `validate_mount_ok`, a mount point checked | 5,090 · 172 | 3,140 · 93 | 2,013 · 64 |
  | `find_mount_in`, a device in a mount table of six lines | 8,326 · 328 | 5,532 · 250 | 3,095 · 196 |
  | `default_mount_point`, a mount point made from a label | 2,152 · 104 | 1,461 · 79 | 925 · 55 |
  | `detect_disc_type_dvd`, a disc type from its name | 1,351 · 49 | 860 · 29 | 566 · 21 |
  | `parse_uevent`, the header of a uevent | 6,090 · 259 | 3,780 · 190 | 2,147 · 141 |
  | `classify_usb` \*, the class of a USB stick | 3,930 · 160 | 2,680 · 121 | 1,510 · 73 |
  | `device_info_from_udev` \*, a USB event to a `DeviceInfo` | 18,630 · 804 | 12,810 · 588 | 6,940 · 368 |
  | `device_info_json`, a `DeviceInfo` as JSON | 14,521 · 638 | 9,828 · 442 | 5,650 · 314 |
  | `query_permissions`, one `stat` | 235 · 174 | 161 · 170 | 102 · 161 |

  The three builds ran in turns, pinned to one Zen 5 core, on a machine that did
  other work too, so a small difference in time says nothing. The rows with a \*
  look names up in maps, whose seed changes with every process: they are means
  over 402 processes.
- One listing of the CLI on a machine with six block devices takes 1.76 million
  instructions, and 1.02 million optimized. It was 2.74 million.
- **Smaller:** the CLI is 88,800 bytes on x86_64 Linux, and 64,224 as an
  optimized build. It was 109,280. With the dead code kept (`CYRIUS_DCE=0`)
  518,344 → 452,808.
- **The x86_64 CLI that a release ships is an optimized build** from this one
  on. aarch64 has none in cyrius 6.8.8, so that one is a plain build.
- **Toolchain pin 6.8.6 → 6.8.8**, with sakshi 2.7.3 → 2.7.4 and patra
  1.17.8 → 1.17.9. Neither has a code change. `cyrius.lock` has the same 45
  files, 15 of them with new hashes, and the bundle needs the same 16 stdlib
  leaves. What cyrius 6.8.7 and 6.8.8 change for a program (`?` on an `Option`,
  a literal stored in a `Str`, a function that ends without a `return`,
  `CYRIUS_IR`) meets nothing in yukti's source or tests.

### Tests

- CI runs the four test files, the fuzz harnesses and the CLI in the optimized
  build too, and wants as many assertions as in the plain run. The step is red
  when the switch changes nothing, as with cyrius 6.8.6.
- The warning gate builds the CLI optimized for x86_64 Linux, agnos and Intel
  macOS as well: 15 builds.

### Considered and not taken

- **`str_starts_with(s, "...")` in place of yukti's own prefix test.** cyrius
  makes the `Str` for a literal now, so the answer is right, but that is an
  `alloc()` of 16 bytes at every call, up to twice for each line of udevadm's
  database. The comment beside yukti's function said that the call is wrong, and
  says this instead.

## [2.5.4] - 2026-12-29

A patch release on cyrius 6.8.6. yukti's own code is 2.5.3's: both bundles
differ from it in their version line only. The new pin repairs one thing for a
program that uses `device_db`, and the tests got three repairs. No public name
or signature changes.

Verification:

- **Tests:** 1521/1521 in `yukti.tcyr` and 57/57 in `yukti_alloc_reset.tcyr`
  (3 new assertions) on x86_64, and under `qemu-aarch64` and `qemu-riscv64`;
  1510/1510 and 54/54 under the poison allocator. The suite did not run on
  other machines or systems at this version: 2.5.3, whose code this is, did.
- **Size:** Linux x86_64 109,280 bytes, as before, and now without
  `CYRIUS_DCE=1` too. With the dead code kept (`CYRIUS_DCE=0`) 505,848 →
  518,344, all of it cyrius's and its libraries'.
- **Benchmarks:** not run, and no speed is claimed.

### Changed

- **Toolchain pin 6.8.0 → 6.8.6**, with sakshi 2.7.1 → 2.7.3 and patra
  1.17.3 → 1.17.8. `cyrius.lock` gains `lib/overflow.cyr`,
  `lib/syscalls_riscv64_linux.cyr` and `lib/utf16.cyr`. The bundle needs the
  same 16 stdlib leaves.
- The LICENSE file's notice says version 3 of the GPL only, as `cyrius.cyml`
  and the README do. It said "or any later version".

### Fixed

- **`device_db` works after the program's `alloc_reset()`.** yukti's half was
  repaired in 2.5.3; the other half was patra's, which kept its locks on the
  heap that the reset gives back. With cyrius 6.8.0 the first call after a
  reset answered wrong, and the next never returned. patra keeps its own
  state since 1.17.6.

### Tests

- ⚠ **`tests/tcyr/yukti.tcyr` of 2.5.3 and older must not run as a Windows
  program.** Its cleanup looked for links with a call that finds none on
  Windows, so it walked through a link to `/` that one of the tests makes, and
  removed what it could: under wine, the files of whoever ran it. It compiles
  for Windows since cyrius 6.8.1, and did not with yukti's old pin. The
  cleanup knows a link on every system now. It is a function of the test
  file: nothing in `src/` removes a tree.
- The suite passes under the poison allocator again. Since cyrius 6.8.5 a
  freed block waits there before its address is used again, and five rows
  counted on it at once.
- `yukti_alloc_reset.tcyr` asks the database after an `alloc_reset()`.
  Through 2.5.3 it left that out.

## [2.5.3] - 2026-12-23

A patch release about one defect: yukti kept memory that a program's
`alloc_reset()`, or the reset of an `alloc_push` scope, had given back to the
program. The pin stays cyrius 6.8.0. No public name or signature changes.

Verification:

- **Tests:** 1521/1521 in `yukti.tcyr` (8 new assertions) on x86_64, under
  `qemu-aarch64` and `qemu-x86_64`, and on a Raspberry Pi 4 beside the other
  six aarch64 targets; 1510/1510 under the poison allocator; 1503/1503 on
  macOS, on an arm64 and an Intel Mac. The new `yukti_alloc_reset.tcyr` is
  54/54 on all of those and on Windows 11, and 52/52 under the poison
  allocator. Each of its ten rows, run alone, fails on 2.5.2.
- **Size:** Linux x86_64 DCE 105,184 → 109,280 bytes; without DCE 501,752 →
  505,848.
- **Benchmarks:** not run. The box was shared, and no speed is claimed.

### Fixed

- **yukti no longer uses the program's memory after `alloc_reset()`.** Four
  globals kept the address of an `alloc()` block between calls. After the
  program reset its heap, or an allocator it had pushed around the first
  call, that memory was the program's own, and the next call wrote into it or
  read it as yukti's:
  - `list_devices` wrote udevadm's whole output over it: 314,624 bytes of the
    program's data on the box that filed it. It takes its 1 MiB buffer for
    the one call now and gives it back.
  - `device_info_new` wrote a 168-byte `DeviceInfo` over it, once
    `device_info_free` had been called before the reset. A freed block is
    taken again only while it is still yukti's.
  - `udev_monitor_run`, run a second time, called through function pointers
    it read from it. The monitor's scratch arena is one freelist block, which
    no reset reaches.
  - `device_db` took its prepared statements from it. The table is static.

  `device_db` also needs patra to keep its own state across a reset. The
  patra of cyrius 6.8.0 (1.17.3) does not, so with it a `device_db` call after
  `alloc_reset()` can still fail or hang inside patra. With the database
  opened outside a scope, `device_db` works after that scope's reset.

### Changed

- **A `DeviceInfo` made inside an open `alloc_push` scope belongs to the
  scope.** `device_info_free` marks it freed, and its memory comes back with
  the scope's reset. It used to join the list the next `device_info_new` takes
  from. Outside a scope nothing changes: a freed one is used again.
- A `DeviceInfo` block is 176 bytes on the heap, 8 more than `DI_SIZE`, which
  stays 168. `device_info_free` reads the 8, so only a block `device_info_new`
  returned may be passed to it; one a program built itself in `DI_SIZE` bytes
  is not recycled.
- `list_devices` keeps no buffer between calls: it had 1 MiB for the life of
  the process. The first `udev_monitor_run` maps 512 KiB, of which it touches
  what an event needs.
- The workflows use `actions/checkout` v7, `upload-artifact` v7,
  `download-artifact` v8 and `action-gh-release` v3, which run on Node 24.
- CI runs the new tests natively, under `qemu-aarch64` and under the poison
  allocator, and builds them for Windows and agnos. Its assertion floors are
  1521 and 54. `scripts/retest-aarch64.sh` runs them on aarch64 hardware.

## [2.5.2] - 2026-12-22

A patch release on cyrius 6.8.0. It fixes seven defects a review of the source
found, takes out the workarounds whose upstream fix has shipped, and runs the
suite on macOS for the first time. No public name or signature changes.

Verification:

- **Tests:** 1513/1513 in `yukti.tcyr` (46 new assertions) on x86_64, under
  `qemu-aarch64` and `qemu-x86_64`, and on a Raspberry Pi 4 beside the other
  five aarch64 targets; 1502/1502 under the poison allocator. 1495/1495 on
  macOS, on an arm64 and an Intel Mac. `yukti_raw_include.tcyr` 15/15 under
  `--no-deps`; `yukti_system_paths.tcyr` 10/10 on Linux, 8/8 on macOS and
  40/40 as a Windows build under wine. Every fix has a row that fails without
  it.
- **Size:** Linux x86_64 DCE 101,008 → 105,184 bytes; without DCE 485,136 →
  501,752. All but 48 and 128 bytes of that is cyrius 6.8.0: 2.5.1's source
  built on that pin is 105,136 and 501,624.
- **Benchmarks:** not run. The box was shared, and no speed is claimed.

### Fixed

- **A mounted disc's eject button no longer loses its mount.**
  `linux_dm_handle_event` cached the event's DeviceInfo as it came, and no
  uevent says where a device is mounted. After a media change or an eject
  request `linux_dm_get` showed the disc as not mounted, and
  `linux_dm_unmount` answered "device is not mounted". The manager now reads
  the mount from `/proc/self/mountinfo` by a block device's number, and
  keeps what it had where there is no table to read. The event a listener
  gets is unchanged.
- **btrfs on LUKS or LVM is found mounted.** The kernel lists such a mount
  under `/dev/mapper/<name>`, and only `/dev/dm-N` was looked for, so
  `find_mount_point`, `is_mounted` and enumeration answered "not mounted" and
  `storage_mount`'s already-mounted check passed.
- **Mount options `exec`, `suid`, `dev`, `atime`, `diratime`, `symfollow`,
  `norelatime` and `nostrictatime` work.** They went to the filesystem as
  mount data, and the mount failed with errno 22. They set no flag, as in
  mount(8). Beside its opposite the flag stands: `noexec,exec` is noexec.
- **A FAT, exFAT or NTFS volume on a whole device is not a partition table.**
  `mkfs.fat`, `mkfs.exfat` and `mkntfs` leave the four partition slots zero,
  and `read_partition_table` answered `PT_MBR` with no entries. It answers
  `PT_NONE`. An empty MBR is still `PT_MBR`.
- **Two extended partitions number their logicals in one run.** The second
  one's started at index 4 again, so two entries were both `sda5`. They
  count on, as the kernel's do.
- **An NFS share from an IPv6 server lists its host.**
  `network_list_mounted` split `[2001:db8::1]:/export` inside the address.
  The host is `[2001:db8::1]`, with its brackets, and the path `/export`.
- **A device whose name has a `/` enumerates under its real node.** sysfs
  writes the `/` as `!`, so AoE's `etherd/e0.0` was listed as
  `/dev/etherd!e0.0`, which does not exist, and its detach left it in the
  manager's cache. It is `/dev/etherd/e0.0`, id `block:e0.0`, as the uevent
  names it.

### Changed

- **Toolchain pin 6.7.21 → 6.8.0**, with patra 1.17.2 → 1.17.3 (sakshi stays
  2.7.1). `cyrius.lock` gains `lib/fatal.cyr`. The bundle needs the same 16
  stdlib leaves. `src/` needed no change for the pin.
- **patra itself creates the history database 0600 and close-on-exec.** yukti
  set both after the open, on Linux only (audit I073). The file is 0600 from
  its first moment now, and on macOS too. An existing file keeps its mode.
- `filesystem_usage` reads its counting unit through the stdlib's
  `statfs_frsize`, and `_yk_rmdirat` uses its `AT_REMOVEDIR`. Both had
  private copies.
- **The suite runs on macOS**, and in a container that does not map root.
  `core_smoke` pins every `DeviceInfo` and `DeviceHealth` offset. CI's
  assertion floor is 1513.

Closed on evidence, with no change here: the roadmap's `const` box for the
stdlib-name gate, its `continue` sweep (cyrius's bug, fixed in 6.6.3), and
audit I084 (`clock_epoch_secs` reads the coarse clock). The stdlib wraps the
fd-based mount API now; moving `storage_mount` to it is a behaviour change and
stays on the roadmap.

## [2.5.1] - 2026-12-18

A patch release with the two open filings, on cyrius 6.7.21. A Windows build
no longer reads another user's files as the system's, and the sakshi clock
workaround is gone. No public API changes, and no other target changes
behaviour.

Verification:

- **Tests:** 1467/1467 in `yukti.tcyr` (15 new assertions) on x86_64, under
  `qemu-aarch64` and under `qemu-x86_64`; 1456/1456 under the poison
  allocator; 15/15 in `yukti_raw_include.tcyr` under `--no-deps`. The new
  `yukti_system_paths.tcyr` is 10/10 on Linux and 40/40 as a Windows build,
  under wine 11 and Ubuntu 24.04's wine 9.0 and on real Windows 11.
- **Size:** Linux x86_64 DCE 148,032 → 101,008 bytes; without DCE 582,208 →
  485,136. All of it is cyrius 6.7.21: 2.5.0's source built on that pin gives
  the same two sizes.

### Fixed

- **A Windows build opens no Linux system path.** On Windows a `/`-rooted
  path is rooted on the current drive, so `/proc/self/mountinfo` is
  `C:\proc\self\mountinfo`, and any local user may create `C:\proc`. The PE
  build read it: with two files planted on Windows 11,
  `find_mount_point("/dev/sda1")` returned `/planted-by-another-user`.
  - The filing names the mount, network and udev readers. The GPU, audio,
    health, partition-table and optical ones had the same shape, and
    `storage_mount` could create `C:\run\media`.
  - `reload_rules`, `trigger_device`, `query_device` and `list_devices` also
    started `/usr/bin/udevadm`: a program planted at `C:\usr\bin\udevadm` ran
    as the caller. They never start it on Windows now, and answer as on a
    Linux host without udevadm.
  - Every path now goes through one set of calls in `src/syscalls.cyr`
    (`_yk_open`, `_yk_read_file`, `_yk_dir_list`, `_yk_stat`, ...). On
    Windows they answer a path in `/proc`, `/sys`, `/run` or `/dev` as Linux
    answers a missing file, and open nothing. A root the caller passes
    (`linux_dm_with_root`, `enumerate_gpus_sysfs`, a fixture) is read as
    before on every target.
  - Tests: with `/proc`, `/sys`, `/run`, `/dev` and `/usr` planted on
    Windows 11, 2.5.0 fails 22 of the 40 rows and 2.5.1 none. CI runs the
    same file under wine, where 2.5.0 fails with nothing planted, and fails
    on any `/`-rooted name in wine's file and process trace. The security
    job fails on a path call that bypasses `src/syscalls.cyr`.

### Removed

- **The sakshi clock workaround (audit I091).** `_yk_sakshi_clock_guard` kept
  sakshi from exiting the process on an x86 CPU with no invariant TSC. sakshi
  2.6.0 falls back to the reference clock itself, and cyrius 6.7.21 folds
  2.7.1. Under `qemu-x86_64` without the guard, the CLI exits 1 on 6.7.18's
  sakshi 2.5.10 and 0 on 6.7.21's. The qemu CI step stays, as the gate for
  sakshi's fallback.

### Changed

- **Toolchain pin 6.7.18 → 6.7.21**, with the folds it ships: sakshi 2.5.10 →
  2.7.1 and patra 1.16.6 → 1.17.2. `cyrius.lock` gains `lib/alloc_scope.cyr`.
  patra 1.17.2 has a 3-argument `_pt_read`, so the suite's own helper of that
  name stopped compiling and is now `_ykt_pt_read`. `src/` needed no change
  for the pin.

Both filings are archived in `docs/development/issues/archive/`.

## [2.5.0] - 2026-12-07

**The surface release.** 2.5.0 takes the 2026-12-06 audit findings that 2.4.1
could not: the ones that change an API, a stored identifier or a contract
(`docs/audit/2026-12-06-audit.md`, disposition 2.5.0). The audit's two open
HIGH items close:
- enumeration merges udevd's database (I185);
- the hotplug monitor reads udevd's own events, checking who sent them
  (I198).

Also:
- `LinuxDeviceManager` owns its cache and runs a wired hotplug path;
- device_db binds every value and indexes its lookups;
- audio keys survive firmware updates, port moves and SoC boards;
- udev rules can be written safely from device strings.

Verification:

- **Tests:** 1452/1452 in `yukti.tcyr` (253 new assertions) and 15/15 in
  `yukti_raw_include.tcyr` under `--no-deps`. Also 1452/1452 with
  `CYRIUS_DCE=1`, under `qemu-aarch64`, under `qemu-x86_64` and on the Pi 4.
  Under the poison allocator: 1441/1441. The count is the same on every
  host. A first cut ran two assertions only where `/tmp` is a mount point,
  so it read 1444 on the build host and 1442 on the Pi and the CI runner,
  and the new floor failed CI. Such checks now run everywhere and expect
  each host's own answer. The three fuzz harnesses
  pass. Each fix's guards were disabled one at a time in a scratch copy of
  the tree, 70 mutations in all, and every one failed an assertion; the
  forged-uevent test also ran live under `unshare -rn`.
- **Hardware:** on the Pi 4 all six aarch64 targets ran green, and its
  three built-in sound cards key as `platform:bcm2835-audio:dev0:p`,
  `platform:fef00700.hdmi:dev0:p` and `platform:fef05700.hdmi:dev0:p`
  (2.4.1: `card0_dev0_p` ...).
- **Gates:** lint, fmt, vet, the stdlib-name scan (0 redeclared), the
  security scan and `core_smoke` pass. The header gate reports 54
  pair-returning prototypes and 0 refusals, and the new predicate gate 26
  predicates. All 16 artifacts build with 0 warnings.
- **Size:** Linux x86_64 DCE 137,720 → 148,032 bytes; without DCE 559,608
  → 582,208.
- **Benchmarks:** no 2.5.0 code path is slower. The full suite's 2.4.1 vs
  2.5.0 A/B on the x86_64 host is discarded: other jobs held it at load 20
  on 16 cores, and its per-run geomean swung from 0.96 to 1.36. On the idle
  Pi 4, the 17 benches that moved or are controls ran pinned to one core,
  10 interleaved pairs:
  - slower, with ranges that do not overlap (4): `mount_options_create`
    +36%, `classify_optical` +28%, `validate_mount_deep` +13% and
    `validate_mount_ok` +5%;
  - faster, the same way (5): `detect_disc_type_cd` −20%,
    `device_info/create` −4.5%, `find_mount_in` −3.4%, `device_id/eq` −1.6%
    and `parse_uevent` −0.7%;
  - overlapping (8).

  Run alone in a fresh process, `classify_optical` overlapped (+7%). The
  other three slower ones and `detect_disc_type_cd` held, and none of their
  code changed meaningfully. `mount_options_new` disassembles to the same
  instructions in both builds, calling `alloc` and `str_from` at the same
  addresses. The shifts come from where the string literals land. Moving
  only the literals (a 1-63 byte literal ahead of yukti's, code unchanged)
  swings `mount_options_create` from 558 to 699 ns, `validate_mount_deep`
  from 7,325 to 7,924 ns and `detect_disc_type_cd` between 244 and 314 ns.
  The cause: the stdlib `strlen` walks bytes to an 8-byte boundary, and
  cycc packs literals unaligned. That is the open cyrius
  issue `2026-11-04-unaligned-literals-make-strlen-cost-layout-dependent.md`.
  Moving the code by 88-376 bytes, or the heap by 0-56 bytes, changed none of
  them.
- **Downstream:** jalwa compares `device_info_is_mounted(...) == 1`, which a
  bool still satisfies. It passes untyped values to `detect_disc_type`, so
  the new `: cstring` raises no warning there. Its constructor and setter
  calls hit the parameters left unannotated. vani only prints
  `yukti_audio_hw_id`.

### Fixed

- **Enumeration reads the udev database (audit I185, the rest of the 2.4.1
  HIGH).** `enumerate_devices` built its events from sysfs alone, so no
  enumerated device had a filesystem label, type or UUID, an ATA or USB
  serial, or a partition table type: those come from udevd. It now merges
  udevd's record, `/run/udev/data/b<MAJ>:<MIN>` (the `E:` lines), into each
  device's properties:
  - a key sysfs set keeps its value, and a key the kernel's own uevent carries
    (`MAJOR`, `DEVNAME`, ...) is never taken from a record. A SAT USB
    enclosure's record says `ID_BUS=ata`; its class still comes from the
    `usb<N>` path;
  - a record for another `diskseq` is refused. Its `disk/by-diskseq/` link
    names the device that held this major:minor before, whose remove udevd
    has not processed yet. A record with no such link (systemd < 250) is used;
  - an empty value is no value, and a record of 16 KiB or more is refused;
  - only the real `/sys` reads `/run/udev/data`. Under any other root the
    host's record for the same major:minor would describe another device.

  On the build host the CLI lists `AGNOSBOOT`, `agnos-fs`, `fstest` and
  `zram0` where 2.4.1 listed `/dev/nvme0n1p1` ... `/dev/zram0`. Tests: a mock
  tree with records; each guard was disabled in turn and its assertion
  failed (no merge: 4; no diskseq check, `MAJOR` taken, record over sysfs,
  empty value, mock root merging: 1 or 2 each).
- **Unknown ownership is -1 (I062).** `DeviceInfo` reported uid 0, gid 0,
  mode 0 (a root-owned node with mode 0000) whenever ownership was unknown,
  which is every hotplug-attached DeviceInfo: that path never stats the
  node. uid, gid and mode are now -1 until enumeration stats the node, as the
  USB ids already were.
- **`UdevDeviceInfo.syspath` is an owned `/sys` path (I211).** `list_devices`
  stored udevadm's `P:` line, the devpath without `/sys`, which
  `trigger_device` and `query_device` both refuse; `query_device` stored the
  caller's own spelling (a class symlink). Both now store `"/sys"` +
  DEVPATH. On the build host `query_device` accepts 8 of the 8 block devices
  `list_devices` returns; 2.4.1 refused all 8.
- **MountOptions (I151).** The setters stored an untyped argument, so
  `mount_options_set_fs(opts, "vfat")` stored the cstr and `storage_mount`
  read its bytes as a Str header, and `set_fs(opts, FS_VFAT)` stored the enum
  as a pointer. The Str setters declare `: Str`, so a literal converts at the
  call. `storage_mount` refuses a field that cannot be a Str (1..4095) before
  reading it, and treats 0 options as the defaults (both were a SIGSEGV).
- **The hotplug monitor reads udevd's events and checks who sent them (audit
  I198, the 2.4.1 HIGH left open).** `udev_monitor_new` /
  `udev_monitor_with_filter` bound the kernel's uevent group (1), so a
  hotplug DeviceInfo had no label, filesystem type or serial, and the event
  could arrive before udevd had created the node. They now bind udevd's group
  (2), as libudev's monitors do. Every message must pass the checks
  sd-device's monitor makes. Through 2.4.1 the only check was the kernel
  group's `nl_pid == 0`:
  - it came whole (no `MSG_TRUNC` / `MSG_CTRUNC`);
  - it came to the multicast group the monitor bound, not as unicast to its
    port;
  - its `SCM_CREDENTIALS` say uid 0 (the socket sets `SO_PASSCRED`;
    `recvmsg` replaces `recvfrom`). A message with no credentials is refused;
  - kernel group: `nl_pid` is 0. udev group: the libudev header, with the
    `libudev\0` prefix, the `0xfeedcafe` magic in network order, and a
    properties offset and length that lie inside the message.

  `udev_monitor_with_source(filter, UDEV_MONITOR_KERNEL)` keeps the kernel
  group for a system with no udevd. Tests: the credential walk, the sender
  checks and the header byte for byte, and a whole udevd message through to
  a DeviceInfo with udevd's label. A live test forges a uevent to each
  monitor's own port. Without `CAP_NET_ADMIN` the kernel refuses the send
  (EPERM: the uevent family has no `NL_CFG_F_NONROOT_SEND`). Under
  `unshare -rn` the send goes through and both monitors drop it.
- **`LinuxDeviceManager` owns its cache (audit I092, MEDIUM).** The cache
  held the very DeviceInfos `linux_dm_enumerate` returned. A caller that
  freed them, as the 2.3.7 contract asks, left `linux_dm_get` returning a
  block the next `device_info_new` handed to another device. The manager
  now caches its own copies and releases the previous generation on each
  enumerate. `linux_dm_refresh` returns the manager's copy and releases the
  DeviceInfos of the enumerate it ran, which it had dropped unreleased. Test:
  free the enumerate result, create new DeviceInfos, and `linux_dm_get` still
  answers `/dev/sdz`, where it answered `/dev/clobber`.
- **The manager's hotplug path is wired (audit I096).**
  `linux_dm_start_monitor` opened a socket and ran nothing, nothing fed the
  listeners, hotplug never touched the cache, and `EK_MOUNTED` /
  `EK_UNMOUNTED` were never sent. See Added.
- **device_db binds every value (audit I069; the roadmap's prepared-statement
  item, and audit 2026-04-19 HIGH-1).** Each value was escaped into the SQL
  text (`_sql_escape_str`). Every statement is now prepared once per open
  database and its values bound (`patra_bind_text` / `patra_bind_int`), so
  no byte of a value is ever parsed as SQL. `_db_norm` keeps the stored form
  2.4.1 wrote: the first 255 bytes, with NUL and LF dropped, and quotes as
  they are. So every key already stored still matches. With a thread
  running, each call prepares and finalizes its own statement, because a
  statement's bind slots are shared. Tests: the 2026-04-19 injection payload
  and a quoted mount point round-trip; a serial with a NUL matches itself
  again.
- **Lookups use an index (audit I074).** `device_db_open` now indexes
  `devices.serial`, `preferences.serial` and `audio_devices.hw_id`. The
  indexes are built once, when the new `yukti_schema` marker table is
  created (a new database, or one from before 2.5.0), because re-issuing
  CREATE INDEX rebuilds the tree. Measured with 1,000 devices in a tmpfs
  database, interleaved A/B against 2.4.1, 3 rounds per host. The Pi 4 was
  idle and its rounds agree within 1%; the x86_64 host carried other jobs.

  | Call | x86_64 2.4.1 | x86_64 2.5.0 | Pi 4 2.4.1 | Pi 4 2.5.0 |
  |---|---:|---:|---:|---:|
  | `device_db_is_known` | 1.79–1.85 ms | 26 µs | 23.1–23.2 ms | 160 µs |
  | `device_db_record_seen`, new device | 947–955 µs | 50–51 µs | 11.9 ms | 298 µs |
  | `device_db_set_preference` | 127–129 µs | 115–117 µs | 893–907 µs | 643–651 µs |
- **Preference keys (audit I075, MEDIUM).** The preference, mount-count and
  is-known calls take a serial, but `device_db` stores a serial-less device
  under `vendor:model`, which no caller could compute, and a 0 serial matched
  the `""` row every such call shared. `device_db_key(info)` returns the key
  a device is stored under. A 0 or empty key is refused: `set_preference`
  returns `PATRA_ERR_PARAM`, and the reads return 0.
- **Audio `hw_id`s re-keyed (audit I052 / I053 / I054 / I055 / I056 / I232).**
  - USB: the key took the interface's `PRODUCT` (`vid/pid/bcdDevice`), so a
    firmware update changed it (I052); two serial-less units of one model got
    one key (I053); the raw serial carried control bytes into the key and
    device_db (I054); and a long serial pushed the playback / capture letter
    past device_db's 255-byte cut, merging the two rows (I055). Now
    `usb:{idVendor}:{idProduct}:dev{M}:{p|c}:sn={serial}`. The serial is
    `%XX`-escaped outside `[A-Za-z0-9._-]` and cut at 128 bytes. A
    serial-less device gets `:port={host controller}-usb-0:{chain}`, as
    udev's path_id spells it.
  - ASoC / SOF cards (a platform device on a PCI function) fell to the
    transient `card{N}_dev{M}_{p|c}`. Now `pci:{BDF}/{device}:dev{M}:{p|c}`
    (I056). On the build host the ACP microphone moves from `card2_dev0_c`
    to `pci:0000:04:00.5/acp_pdm_mach.0:dev0:c`.
  - SoC audio (every built-in card on a Raspberry Pi 4) is
    `platform:{device}:dev{M}:{p|c}`, an auto-assigned `.N.auto` instance
    dropped (I232).
  - PCI keys do not change.
- **A USB device cannot rewrite another card's driver (audit I054).**
  `/proc/asound/cards` prints a USB device's own name unfiltered, so a
  crafted name could add a line that read as another card's header. A
  header is now taken only in the kernel's exact layout from column 0, with
  a printable driver, and an index seen on two header lines (the kernel
  prints each card once) reports no driver.
- **udev rules are written whole or not at all (audit I205).** `write_rule`
  opened `<name>.rules` with `O_WRONLY | O_CREAT | O_TRUNC`, so a failed
  write destroyed the previous rule and left a cut one, and a symlink at the
  target was followed and its file truncated. It now writes through
  `file_write_atomic`: an exclusive `O_NOFOLLOW` temp whose name does not
  end in `.rules`, fsynced and renamed over the target. Test: a symlink at
  the target is replaced, and the file it named is untouched (2.4.1 wrote
  through it).
- **udev rules udev would not load are refused (audit I204).** Keys were
  checked only for unsafe bytes, so an empty key, an unknown key or `==` on an
  assignment-only key passed, and `write_rule` reported Ok for a file udev
  refuses. Keys are now allowlisted per udev(7): match keys (ACTION, KERNEL,
  SUBSYSTEM, ATTR{}, ENV{}, ...) and assignment keys (NAME, SYMLINK, OWNER,
  MODE, RUN, ENV{}, IMPORT{}, ...), the latter with an optional `+` / `-` /
  `:` operator.
- **A device string can be a literal rule value (audit I203).** A match
  value is a udev pattern (`*` `?` `[` `|`), and an action value is
  substituted (`$...` `%...`), so a serial or label in a rule widened the
  match or substituted. `pair_new_literal_match` escapes `* ? [` as
  `\* \? \[` and refuses `|` `$` `%`; `pair_new_literal_action` doubles `$`
  and `%` and refuses whitespace and `'`. A match value may now hold a
  backslash right before `* ? [`, udev's literal form, and nowhere else.
- **A rule cannot mask a vendor rules file (audit I202).**
  `write_rule("60-persistent-storage", "/etc/udev/rules.d")` replaced the
  distribution's persistent-storage rules. A name that
  `/usr/lib/udev/rules.d` or `/lib/udev/rules.d` already holds is refused.
- **One errno mapping (audit I111).** Each site mapped errno by hand, so one
  EACCES gave four kinds, and eject and statfs failures dropped the errno: a
  caller without permission, or with the tray locked, saw only "failed".
  `_yk_errno_common` maps EPERM / EACCES to PERMISSION_DENIED, EBUSY to
  DEVICE_BUSY and ENOMEDIUM to NO_MEDIA everywhere: mount, unmount, eject,
  statfs, optical, partition reads. Every other errno keeps the site's own
  kind, with "op: errno N" as the detail.
- **Mount-point collisions (audit I158).** Labels that sanitise to one name
  (`NO NAME`, `NO_NAME`) got one `default_mount_point`, and the second mount
  silently covered the first. `storage_mount` and `network_mount` now refuse
  a target that is already a mount point (`STATX_ATTR_MOUNT_ROOT`, read from
  the pinned fd, so a bind mount counts). An empty label falls back to the
  device id (it gave `/run/media/` itself), and `validate_mount_point`
  refuses the `/run/media` base.
- **Constructors refuse a missing required field (audit I235).**
  `device_info_new` (0 id or dev_path), `network_share_new` (0 host or path)
  and `udev_event_new` (0 action, sys_path or subsystem) return 0. They
  stored the 0, and a reader crashed later in an unrelated call.
  `device_info_from_udev(0)` is an Err and `udev_event_to_device_event(0)`
  is 0 (audit I227: parse_uevent's 0 is the natural next argument).
  `validate_rule` and `validate_mount_point` return Err for a 0 rule, name,
  match or action list, or path, where they crashed. CONTRIBUTING.md now
  states the policy.
- **agnos reports an audio output only when the kernel has one (audit I233).**
  The endpoint was reported on every agnos host, under a PCI address taken
  from a development machine. Its presence is now checked with
  `snd_open` / `snd_close`, and its id is `agnos:hda0:dev0:p`.

### Added

- `mount_options_set_options` (I160): the options string, which
  `storage_mount` honours since 2.4.1, had no setter.
- `mount_options_set_fs_type(opts, fs)` takes the Filesystem enum
  (`FS_HFSPLUS` is mount's `hfsplus`; `FS_UNKNOWN` is auto-detect), and
  `mount_options_point` / `_read_only` / `_options` / `_fs` read the fields.
- Named struct offsets: `MO_*` (MountOptions), `UDI_*` (UdevDeviceInfo),
  `UM_*` (UdevMonitor).
- `PCI_SUB_MM_VIDEO` / `_AUDIO` / `_TELEPHONY` / `_HDA`, and
  `PCI_VENDOR_ASPEED`, `_MATROX`, `_REDHAT_QEMU` (QXL), `_MICROSOFT`.
- `udev_monitor_with_source(filter, source)` with `UDEV_MONITOR_UDEV` /
  `UDEV_MONITOR_KERNEL`, and `udev_monitor_source(mon)` (I198).
- `linux_dm_handle_event(mgr, event)` updates the manager's cache from a
  DeviceEvent (an attach or media change caches a copy, a detach drops the
  device), then calls the listeners. `linux_dm_run_monitor(mgr)` runs the
  monitor `linux_dm_start_monitor` opened, feeding it every event: the
  manager reaches the loop as a context, so no global is needed.
  `linux_dm_mount` / `linux_dm_unmount` send `EK_MOUNTED` / `EK_UNMOUNTED`
  with the mount point (I096).
- `device_db_key(info)` (I075).
- `pair_new_literal_match` / `pair_new_literal_action` (I203); `UR_*` and
  `PAIR_*` offsets.
- Named offsets for every remaining yukti struct (audit I150): `YE_*`
  (error), `PERM_*`, `PREF_*`, `TE_*` / `TOC_*` (optical TOC), `CE_*`,
  `FSU_*`, `MR_*`, `PTB_*`, `GI_*`, plus the GPT entry's on-disk layout.
  `fsu_*` accessors for FilesystemUsage and `ce_class` / `ce_caps` for
  `classify_and_extract`, which had none.
- CI: "Every public predicate declares bool" fails on a public fn named like
  a predicate (`is_*`, `has_*`, `*_is_*`, `*_has_*`) without `: bool`.

### Changed

- `pci_class_to_device_type` maps PCI audio controllers (04/01) and HDA
  (04/03) to `DC_AUDIO` (I143). This is in the kernel-safe profile too.
- `gpu_vendor_name` names an id outside its four through `pci_vendor_name`
  (I085): VMware SVGA read `Unknown`. The suite pins the GPU ids to the PCI
  table's.
- The socket-family bridges (`_yk_socket`, `_yk_bind`, `_yk_connect`,
  `_yk_setsockopt`, `_yk_recvfrom`) are gone (I176). The agnos peer has
  declined netlink, setsockopt and recvfrom itself since cyrius 6.6.17, so
  yukti calls the stdlib wrappers, as 2.3.17 did for ioctl. `_yk_recvmsg`
  stays, because Windows has no `sys_recvmsg`. On agnos `network_probe_host`
  still returns 0 before connecting: `fd_set_nonblocking` declines there.
- **The 26 public predicates declare `: bool`** (the roadmap's item; 2.3.16
  did the private ones): `has_cap`, `device_info_is_mounted`, `pci_is_*`,
  `filesystem_is_*`, `disc_type_*`, `udev_event_is_*`, `is_mounted`,
  `device_db_is_known` and the rest. cyrius then refuses a return that is
  not a boolean expression. The values read the same to every caller:
  compared with 1, added, passed on.
- **Typed string parameters (audit I113 / I140 / I234, route (a)).** 69 Str
  parameters declare `: Str`, so a string literal passed to one converts at
  the call: `read_partition_table_by_name("sda")` read a Str header out of the
  literal's bytes. 33 cstr parameters declare `: cstring`, so a Str-typed
  value passed to one warns at compile time. Neither is a type check for an
  untyped variable, which still passes as it is. The `: Str` half is
  byte-identical in all 16 artifacts. The `: cstring` half changes code only
  in `map_errno_to_err` and `network.cyr`: three `return f(...)` tail jumps
  compile to a call and a return. Instruction streams otherwise match after
  address normalisation. Left out, per I234, are the 10 parameters that
  change what jalwa's literal-passing code stores: `device_id_new`,
  `device_event_new`'s dev_path, `de_set_extra`, and the 7 DeviceInfo Str
  setters. They wait for a jalwa change made with them.
- **Dependencies (audit I090).** `args` (never called) and `tagged` (only its
  `result.cyr` was used) left `src/lib.cyr` and `[deps].stdlib`; `result` is
  named instead. `cyrius.lock` drops `args`, `args_win`, `boxed` and
  `tagged` (40 locked). Every target builds as before.
- **Landlock on mount points: dropped.** The roadmap planned Landlock rules
  around the mount path. A library cannot apply Landlock: it is irreversible
  for the calling thread and its children, so it would sandbox the host
  process (jalwa, argonaut) for good. And the kernel denies a landlocked
  thread any change to the mount topology (`mount(2)`, `pivot_root(2)`), so
  every mount would fail.
- **Deferred.** I126 (`partition_table_free`): the table, entries and names
  are bump-allocated, so a real free needs the allocator-taking API the
  2.6.0 pool item adds. I167 (`defer` for span exits): a refactor of about
  50 exit sites, not a fix.
- **The listener contract stays as 2.3.7 set it.** The roadmap proposed "the
  listener copies what it keeps", so the loop could deliver from its scratch
  arena (a delivered event costs ~1.5 KB). jalwa's handler keeps the
  delivered DeviceInfo (`jlw_hw_dev_insert`), so that change would turn
  jalwa's hotplug path into a use-after-free. Delivered events are the
  rare ones (attach, detach, media change); the undelivered stream already
  costs 0.

### Consumer-visible

- Enumerated devices carry udevd's properties: label, filesystem type and
  UUID, serial, partition table type. A partition reports its disk's
  vendor, model and serial, as udev's own record for it does, so an
  unlabelled partition's display name is the disk's model where it was its
  device path.
- `di_uid` / `di_gid` / `di_mode` are -1 when not known.
- `udi_syspath` starts with `/sys`.
- `mount_options_set_point` / `_set_fs` take a Str (a literal converts).
  `storage_mount(dev, 0)` mounts with the defaults.
- `udev_monitor_new` / `udev_monitor_with_filter` deliver udevd's events:
  they arrive after udevd's rules ran and carry its properties. On a system
  with no udevd they deliver nothing; use `udev_monitor_with_source(filter,
  UDEV_MONITOR_KERNEL)` there. A message without uid-0 credentials is
  dropped. The UdevMonitor struct is 32 bytes.
- What `linux_dm_get` / `linux_dm_refresh` return is the manager's, valid
  until the next enumerate / refresh or a hotplug event for that device, and
  never to be freed. `linux_dm_enumerate`'s vec and DeviceInfos are the
  caller's. Mount, unmount and eject update the manager's copy, not a
  DeviceInfo from an enumerate result.
- `LDM_MONITOR_THREAD` is gone (nothing set or read it); `LDM_SIZE` is 32.
- **Migration: USB, ASoC and SoC audio keys change.** An `audio_devices` row
  stored under a 2.4.1 USB / ASoC / SoC key is not matched again; the device
  gets a new row at its next sighting, and the old row stays (it is counted
  by `device_db_audio_count`). PCI keys and the `devices` / `preferences` /
  `mount_history` keys do not change. No consumer reads audio history today
  (vani prints `yukti_audio_hw_id`).
- `device_db_set_preference` with a 0 or empty key returns `PATRA_ERR_PARAM`
  (it returned 0). Pass `device_db_key(info)` rather than `di_serial(info)`.
- `_sql_escape_str_pub` is gone: nothing is escaped any more.
- agnos: `yukti_audio_devices()` is empty when `snd_open` finds no
  controller, and the endpoint's dev_path / sys_path are 0.

## [2.4.1] - 2026-12-06

**The P(-1) repair release.** The 2026-12-06 audit (`docs/audit/2026-12-06-audit.md`)
found three things 2.4.0 could not do at all, and all three are fixed:

- classify a USB stick, an optical drive or an SD card, from hotplug or from
  enumeration;
- mount a pressed CD/DVD;
- mount any NFS share.

42 of the 45 MEDIUM findings are fixed, part of 1 more, and 128 LOW / INFO.
Three of them were upstream bugs, sakshi's and the stdlib's; they are worked
around here rather than left waiting for a fold.
Every fix has a regression test that fails on the 2.4.0 code. The fixes
include:
- mounts looked up by device number, not a source string any FUSE user can
  forge;
- an eject that resolves the real disk and unmounts all of it first;
- GPT checked the way the kernel's `efi.c` checks it;
- 4Kn disks, logical partitions and CD-Extra;
- a hotplug monitor that no longer keeps ~2.3 KB per uevent nobody receives.

Public functions that return a `Result` now declare it, and a CI gate keeps it
that way.

Verification:

- **Tests:** 1199/1199 in `yukti.tcyr` (354 new assertions), plus 15/15 in
  `yukti_raw_include.tcyr` under `--no-deps` with no `undefined function`.
  Also 1199/1199 with `CYRIUS_DCE=1`, under `qemu-aarch64`, under
  `qemu-x86_64` (no invariant TSC), and on the Pi 4. Under the poison
  allocator: 1188/1188, with the recycling assertions compiled out. The
  three fuzz harnesses assert invariants and known answers.
  Each fix's assertions were run against the source before it:
  - classification: 18 fail;
  - partition tables: 4 fail, and the FIFO case hangs;
  - GPT integrity / 4Kn / EBR: 7 fail, then the run crashes;
  - device_db: 3 fail;
  - JSON escaping: 3 fail.
- **aarch64 hardware:** `scripts/retest-aarch64.sh pi` ran all six targets
  green on the Pi 4. On that board the 2.4.0 CLI lists `/dev/mmcblk0` and both
  partitions as `block-internal`; the 2.4.1 CLI lists them as `sd-card`.
- **Gates:** lint, fmt, vet, the stdlib-name scan, the security scan, fuzz
  (all 3) and `core_smoke` pass. The new header gate reports 52
  pair-returning prototypes and 0 refusals. All 16 artifacts build with 0
  warnings: Linux x86_64 and aarch64, agnos, Windows, both Mach-O targets,
  the suite, the bench and the fuzz harnesses.
- **Size** in bytes, 2.4.0 → 2.4.1, from the new code:

  | Target | 2.4.0 | 2.4.1 |
  |---|---:|---:|
  | Linux x86_64, DCE | 119,408 | 137,720 |
  | Linux x86_64 | 516,720 | 559,608 |
  | Linux aarch64 | 618,912 | 686,376 |
  | agnos, DCE | 118,976 | 137,224 |
  | Windows | 631,296 | 681,984 |
- **Retention** per call (bump heap, measured in one binary):
  - `find_mount_in`, a miss over 28 lines: 14,552 → 0 B;
  - `network_list_mounted`: ~11.6 KB → 152 B;
  - the monitor, per uevent nobody receives: ~2,350 → 0 B;
  - the monitor, per delivered uevent: ~2,350 → 1,480 B;
  - `parse_uevent`: 1,832 → 1,064 B.

  End to end through a real netlink socket, with 360 kernel uevents in a
  private user + network namespace: 0–2 B per uevent, against ~728 B on the
  heap path.
- **Benchmarks:** 46 benchmarks, 6 interleaved runs per side against the 2.4.0
  binary, on the final code. The geometric-mean ratio, 2.4.1 / 2.4.0, is
  0.996. Absolute times in that run were ~2.5x slower on BOTH sides, so the
  machine was loaded. The ratios below hold in it and in the quiet run before
  the monitor change (geometric mean 0.986), and their ranges do not overlap:
  - Faster:
    - `storage/find_mount_in` 0.29x;
    - `storage/find_mount_in_miss` 0.22x (matched in place, nothing
      allocated per line);
    - `udev/parse_uevent` 0.79x (one copy of the message, not one per
      part).
  - Costs of the fixes:
    - `udev/classify_usb` 2.25x and `udev/classify_dm` 1.47x: the
      kernel-facts checks, ~0.3-0.6 us once per hotplug event;
    - `serialization/device_info_json` 1.31x: the RFC 8259 escaper;
    - `storage/validate_mount_deep` +9%: the `.` / trailing-`/` checks.
  - Not attributed: `device_id/eq` (1.16-1.40x slower) and
    `storage/mount_options_create` (0.80x faster). Neither function changed,
    so this is layout, as in 2.4.0.

### Fixed

- **Removable media classified as `block-internal` (audit I177 / I179 /
  I185, HIGH).** `classify_device` read only udevd's `ID_BUS`, `ID_CDROM`
  and `ID_DRIVE_FLASH_SD`, and neither of yukti's input paths carries them:
  the monitor binds the kernel uevent group, and enumeration reads sysfs. So
  every USB stick, optical drive and SD card had no removable, eject or tray
  caps, and a monitor filtered on `DC_USB_STORAGE` dropped every event.
  Classification now uses kernel facts first:
  - optical: MAJOR 11 or an `sr<N>` node;
  - SD: an `mmcblk` whose card type is `SD` (eMMC stays internal);
  - USB: a `usb<N>` hub in the device path, which enumeration resolves through
    `/sys/block/<dev>`.

  The udev properties remain the fallback.
- **Read-only media never mounted (I168, HIGH).** `storage_mount` retries
  with `MS_RDONLY` on EACCES / EROFS. Auto-detect rescans the whole type list
  read-only. `MountResult` reports the read-only state that actually mounted.
- **NFS never mounted, and SMB failed by hostname (I101, HIGH).** NFS data
  carries `addr=` and SMB carries `ip=`, both rendered from the parsed IPv4.
  A host name (yukti has no resolver) or an unknown fs type is refused with
  MOUNT_FAILED before the mount point is created.
- **Mount options (I160 / I169 / I170).** `ro` in the options string mounted
  read-write; now every VFS word maps to its `MS_*` bit, and filesystem
  options go to the kernel as mount data. ext2/3/4 get `errors=remount-ro`.
  Auto-detect stops on a real error and reports `UNSUPPORTED_FS` when no type
  matched. `ntfs3` maps to `FS_NTFS`.
- **Mount-point paths (I159 / I163 / I164).** `.` components and a trailing
  `/` are refused: `/./etc` passed the system-directory denylist, and a
  trailing slash made the symlink guard follow the target. `/run/media` is
  created before an auto mount point.
- **JSON injection (I067 / I068).** `device_info_to_json` escapes the label,
  vendor, model, mount point, id and path. Plain output is byte-identical.
- **udev (I189 / I196 / I199).**
  - An unreadable `/sys/block` is an error, not 0 devices.
  - Only `DISK_MEDIA_CHANGE=1` / `DISK_EJECT_REQUEST=1` change events become
    `EK_MEDIA_CHANGED`.
  - A netlink overrun (ENOBUFS) returns `Err(UDEV_SOCKET)`, not "no event".
- **Partition tables (I129 / I136 / I131 / I134).**
  - A filesystem boot sector is no longer read as an MBR with phantom
    partitions (the kernel's boot-indicator rule).
  - A bad or truncated GPT entry array is an error, not an empty table.
  - Only a block device or regular file is opened, with `O_NONBLOCK`: a FIFO
    hung the call, and the open closed an open CD tray.
- **device_db (I071 / I080).** A reopen no longer re-runs `patra_init()`
  over the host's patra state. `device_db_set_preference` updates in place
  and returns patra's code on failure; DELETE-then-INSERT could lose the row.
- **Network (I105 / I106 / I110).**
  - `network_list_mounted` unescapes `\040` and lists `smb3`.
  - `network_probe_host` gives up after 2 s; a SYN-dropping host held it about
    133 s.
- **GPU (I088).** The render node is read from `<card>/device/drm/`, not
  computed as `renderD(128 + digit)`.
- **Optical (I115).** An empty drive is NO_MEDIA and a missing node is
  DEVICE_NOT_FOUND, not TRAY_FAILED / IO; the errno stays in the detail.
- **Threads (I060).** The DeviceInfo recycle list is bypassed once a thread
  exists. It was an unlocked global.

- **Mounts by device number (I154 / I155 / I153 / I188).**
  `find_mount_point` matched the `/proc/mounts` source string, which any
  FUSE user sets with `-o fsname=/dev/sdb1`. A spoof became the stick's
  "mount", so storage_mount refused it and storage_eject unmounted the
  bait. Block devices are now matched by major:minor in
  `/proc/self/mountinfo`, streamed with no 1 MiB cap (a mount listed past the
  cap read as unmounted). btrfs is matched by its exact source.
  `find_mount_in` and `network_list_mounted` allocate only for a match.
- **Eject (I173 / I172).** The disk is resolved from the node, not the
  caller's string: a stick labelled `sda` ejected through
  `/dev/disk/by-label/sda` deleted `/dev/sda`. Before the delete:
  - every mount of the disk and its partitions is unmounted, binds included,
    last first;
  - a dm / LUKS / md holder or a system mount refuses with DEVICE_BUSY;
  - a disk with no `device/delete` is refused before anything is unmounted.
- **GPT integrity (I139).** Checked as in the kernel's `efi.c`: all 8
  signature bytes, HeaderSize, header and entry-array CRC32, MyLBA, and the
  usable range. The backup header is the fallback. A protective MBR is found
  in any slot.
- **4Kn disks (I124 / I137).** The sector size comes from BLKSSZGET, or for
  an image from where the GPT header is. LBAs are reported in 512-byte units
  and sizes are exact.
- **Logical partitions (I127).** EBR chains are followed and bounded; the
  logicals are reported from index 4 (sda5).
- **CD-Extra (I118).** The last audio track before a data session ends at
  the 11,400-sector session gap; it was ~152 s too long.
- **The monitor's per-event retention (I191 / I192 / I193 / I200).** Every
  uevent kept ~2.3 KB on the bump heap for good, delivered or not, and most
  are never delivered: other subsystems, no device node, the class filter.
  - The run loop now parses into one reusable arena, judges delivery without
    allocating, and resets the arena for an event nobody will receive.
  - A delivered event is copied to the heap first, so a listener may still
    keep it (2.3.7's contract).
  - `parse_uevent` copies the message once and cuts keys and values in place.
  - `classify_device` allocates nothing.
- **Uevent header rule (I194).** A header-less message whose first property
  had an `@` in its value was taken for the `ACTION@DEVPATH` header.
- **sakshi exited the process on x86 without an invariant TSC (I091).**
  Default QEMU / KVM CPU models and qemu-x86_64 are affected. The first log
  line or span called sakshi's `_sk_clock_panic` (`exit(1)`), so every yukti
  call that logs killed its host. The CLI died with "invariant TSC absent".
  - Workaround: a top-level initializer in `src/syscalls.cyr` selects sakshi's
    own `clock_gettime` fallback at startup on such a CPU.
  - The CLI and the suite now pass under qemu-x86_64, and CI runs both there.
  - Remove the workaround when sakshi's fix folds in.
- **Disk usage in f_frsize units (I148 / I149 / I147).** `filesystem_usage`
  multiplied the block counts by f_bsize. Linux counts them in f_frsize, and a
  FUSE filesystem can set the two apart.
  - Workaround: a private `_YK_STATFS_FRSIZE` (72 on x86_64 and aarch64
    Linux), until the stdlib names the field.
  - The block-size ceiling rises from 1 MiB to 1 GiB (hugetlbfs pages).
- **The mount target is pinned (I163).** A symlinked ancestor passed the path
  checks with no race at all, and the final-component swap won 265 of 3,000
  tries.
  - `storage_mount`, `network_mount` and `storage_unmount` open the parent and
    require its `/proc/self/fd` path plus the leaf to be the requested path.
  - They create and open the leaf `O_NOFOLLOW` through that fd, and mount on
    `/proc/self/fd/<leaf>` (util-linux 2.42.4's fix).
  - This works around the stdlib wrapping no fd-based mount API.
- **28 LOW / INFO fixes**, listed in the audit report.
- **13 more (sixth pass)**, listed in the audit report:
  - the mount denylist covers `/run`'s system subtrees, `/lib32`, `/libx32`
    and `/efi` (I152);
  - a poison build sees DeviceInfo lifetimes, and CI runs the suite
    poisoned (I236–I238);
  - devices carry a detection time (I061);
  - read_toc is documented as CD-only (I117);
  - the partition fuzz harness no longer writes past its own buffer (I037).
- **45 more LOW / INFO fixes (fifth pass)**, listed in the audit report.
  Among them:
  - mount failures are MOUNT_FAILED with the device (I083);
  - GPT names are UTF-8 (I130);
  - ASoC / SOF audio endpoints have a friendly name (I051);
  - one drive open per audio track instead of one per second of audio
    (I121);
  - one classification per hotplug event (I197);
  - `device_db` flags normalised and mutators returning patra's code
    (I079 / I078);
  - the history DB created 0600 and close-on-exec (I073, a workaround until
    patra);
  - API boundaries copy caller strings (I208).
- **41 more LOW / INFO fixes (fourth pass)**, listed in the audit report.
  Among them:
  - partition errors keep their kind (I135);
  - a DeviceInfo double free is refused (I063);
  - strict hex parsing (I086);
  - an indented ALSA longname line is never taken for a card (I048);
  - full-page sysfs reads (I184);
  - CAP_TRIM detected from `queue/discard_max_bytes` (I181);
  - `gpu_count` without building records (I089);
  - a mock-rooted manager refuses to eject a real device (I094);
  - the CLI sanitises device strings and exits 1 when its output fails
    (I097 / I099);
  - README examples rewritten to the Result value form, and compiled (I017). Among them:
  - USB optical drives classified as optical (I180);
  - no double close of the monitor descriptor (I201);
  - NULL-safe disc-type detection (I122);
  - `read_partition_table_by_name` confined to `/dev` (I141);
  - signed TOC LBAs (I116);
  - UMOUNT_NOFOLLOW on unmount (I171);
  - a failed mount removes the directory it made (I102 / I165);
  - the macOS mode bits (I065);
  - a GPU name check that read past the string (I087).

### Added

- `: Result` on the 52 public functions that return `Ok` / `Err`. A new CI
  step runs `cyrius header dist/yukti.cyr` and fails on any refusal. All 16
  artifacts were byte-identical before and after the annotations.

### Added (CI)

- Every target builds warning-free: x86_64, aarch64, agnos, Windows, both
  Mach-O, the suite and the bench. Nine builds, and any compiler warning fails
  (I006).
- The suite runs under qemu-aarch64 (aarch64 ships, and CI never ran it, I007)
  and under qemu-x86_64. The x86_64 run also covers the CLI, with no invariant
  TSC: the sakshi workaround's gate.
- The kernel-safe files may call nothing userland, and src/ has no inline asm
  (I008 / I010). `_db_exec`'s (literal, length) pairs are length-checked
  too (I013).
- The suite runs under the poison allocator (I238).
- An assertion floor of 1199 (I009). The stdlib-name scan catches an enum
  whose brace is on its own line (I001). core_smoke pins every class, state
  and capability value (I038).

### Upstream

- Filed cyrius `2026-12-06-stdlib-wraps-none-of-the-fd-based-mount-api.md`.
- Filed cyrius `2026-12-06-clock-epoch-secs-could-read-realtime-coarse.md`
  (I084). yukti cannot pick another clock without a raw syscall.
  The atomic mount path in the 2.5.0 plan needs it.
- Two findings were already open upstream, so nothing was filed for them;
  2.4.1 works around both:
  - sakshi `2026-12-06-first-event-exits-without-invariant-tsc.md`: on an x86
    host without an invariant TSC, the first span exits the process.
  - cyrius `2026-11-03-statfs-names-no-inode-or-fragment-fields.md`:
    `filesystem_usage` should count in `f_frsize`.

### Consumer-visible

- Classes change for real hardware. USB, optical and SD devices report
  `usb-storage` / `optical` / `sd-card`, with removable / eject / tray caps,
  where they reported `block-internal`. jalwa's USB auto-import and optical
  handling key on these classes.
- A `change` uevent without `DISK_MEDIA_CHANGE=1` or `DISK_EJECT_REQUEST=1`
  is no longer delivered.
- New error kinds where the cause is known:
  - `UNSUPPORTED_FS` from auto-detect;
  - `NO_MEDIA` / `DEVICE_NOT_FOUND` from optical calls;
  - `UDEV` from `enumerate_devices` on a missing `/sys/block`;
  - `UDEV_SOCKET` on a netlink overrun.
- `validate_mount_point` refuses `.` components and a trailing `/`.
- `network_mount` refuses a host name and an unknown fs type before touching
  the filesystem.
- `device_db_set_preference` returns patra's code on failure (it returned 0
  always).
- `find_mount_point` / `is_mounted` answer by device number for a block
  device. A FUSE mount that names itself after a device no longer counts as
  that device's mount. A dm / LUKS / by-id path now finds its mount.
- `storage_eject` on a disk unmounts every partition's mounts first.
  It refuses (DEVICE_BUSY) when a dm / LUKS / md holder or a system mount
  sits on it, and refuses an nvme / mmc disk (no `device/delete`) before
  unmounting anything. A path that does not resolve to `/dev/<kernel name>`
  is refused.
- `read_partition_table`:
  - refuses a GPT whose header or entry array fails its CRC32 (PARSE), unless
    the backup header is good;
  - reports logical partitions;
  - reports 4Kn disks with correct sizes.
- `read_partition_table_by_name` accepts only a kernel block name.
- `storage_unmount` does not follow a symlinked mount point
  (UMOUNT_NOFOLLOW).
- A failed `storage_mount` / `network_mount` removes the mount-point
  directory it created.
- `network_mount` refuses a port outside 1..65535.
- `parse_uevent`'s Strs (values, paths) share one copy of the message,
  instead of one copy each. They are read-only in every yukti path.
- Mount targets must be canonical. `storage_mount`, `network_mount` and
  `storage_unmount` refuse a path with a symlinked component (MOUNT_FAILED /
  UNMOUNT_FAILED), and refuse every mount when `/proc` is not mounted. The 2.0.0
  contract already said callers must pass resolved paths; this enforces it.
  On an ostree system (`/mnt` → `var/mnt`), pass the resolved path.
- `linux_dm_eject` on a manager built by `linux_dm_with_root` over a root
  other than `/sys` is refused.
- `device_db_set_preference` refuses a mount point over 255 bytes
  (PATRA_ERR_ROWSZ) instead of storing a truncated path.
- Devices that support discard report CAP_TRIM. `pci_class_name` names 0x40
  and 0xFF. `AUDIO_MAX_CARDS` is 256.
- The `yukti` CLI exits 1 when it cannot write its output.
- A mount(2) failure other than EPERM / EACCES / EBUSY / ENOMEDIUM is
  MOUNT_FAILED with the device, where it was IO without it.
- `device_db_record_seen` / `_record_mount` return patra's code, 0 on
  success; `_record_mount` refuses an action other than mount / unmount /
  eject. Boolean flags are stored as 0 / 1.
- A DeviceId built from a cstr owns a copy of it.
- `validate_mount_point` refuses `/run` and its system subtrees, `/lib32`,
  `/libx32` and `/efi`.
- DeviceInfos from enumeration and hotplug carry `detected_at`.
- Consumers get all of this at the next cyrius fold of `lib/yukti.cyr`.

## [2.4.0] - 2026-12-06

**aarch64 Linux ships.** `scripts/retest-aarch64.sh pi` ran every target green
on a real Cortex-A72, with the suite at 845/845 on the hardware. The
2026-04-19 portability issue had been waiting on that retest since 2.1.4. Its
last step was "cut the yukti minor that claims native aarch64", and this is
that minor. The toolchain moves from cyrius 6.7.9 to 6.7.18, with the folds it
ships: sakshi 2.5.8 → 2.5.10, patra 1.16.0 → 1.16.6. Both open issues are
closed and archived. There is no public API change: `dist/yukti.cyr`'s body is
byte-identical to 2.3.18's.

Verification:

- **Tests:** 845/845 in `yukti.tcyr`, plus 15/15 in `yukti_raw_include.tcyr`
  under `--no-deps` with no `undefined function`. Also 845/845 with
  `CYRIUS_DCE=1`, under `qemu-aarch64`, and on the Pi (below).
- **aarch64 hardware:** Raspberry Pi 4 Model B Rev 1.2, Cortex-A72
  (`CPU part 0xd08`), Linux 7.0.0-1020-raspi.
  - All six cross-built targets exit 0: the CLI, `core_smoke`, the suite and
    the three fuzz harnesses.
  - The suite prints `845 passed, 0 failed (845 total)`.
  - The CLI enumerates 32 devices.
- **Gates:** fuzz, `core_smoke`, lint, fmt, the security scan and the
  stdlib-name scan (18 src files against 105 stdlib files, 0 redeclared) all
  pass under cyrius 6.7.18. Vet reports 33 deps, 0 untrusted, 0 missing.
- **Builds:** `src/main.cyr` is warning-free for Linux x86_64 and aarch64,
  both Mach-O targets, Windows and agnos. Sizes in bytes, 6.7.9 → 6.7.18:

  | Target | 6.7.9 | 6.7.18 |
  |---|---:|---:|
  | Linux x86_64, DCE | 179,032 | 119,408 |
  | Linux x86_64 | 551,768 | 516,720 |
  | Linux aarch64 | 678,544 | 618,912 |
  | agnos, DCE | 178,520 | 118,976 |
  | agnos | 538,968 | 512,192 |
  | Mach-O x86_64 | 790,528 | 516,096 |
  | Mach-O arm64 | 655,868 | 639,484 |
  | Windows | 650,240 | 631,296 |

  The DCE drop is sakshi's: see Changed.
- **Benchmarks:** 46 benchmarks, 6 interleaved runs per toolchain. The
  geometric-mean ratio, 6.7.18 / 6.7.9, is 1.014. Five benchmarks have
  ranges that do not overlap:
  - `storage/mount_options_create`: 50 → 64 ns
  - `device_info/size_display_zero`: 172 → 191 ns
  - `storage/default_mount_point`: 241 → 250 ns
  - `storage/find_mount_in`: 2,574 → 2,690 ns
  - `capabilities/bitwise_or_all`: 5 → 3 ns

  They are not attributed. yukti's source on those paths is unchanged,
  `lib/bench.cyr` is byte-identical between the toolchains, and
  `lib/alloc.cyr` differs only in comments, so the shift comes from
  6.7.18's code generation or layout. The `udev/*` benchmarks swing up to 2×
  between runs on one toolchain and are not counted.
- **Bundles:** regenerated by the 6.7.18 `distlib`.
  - `dist/yukti.cyr`: the version stamp, and `io` moves after `result` in
    the requires block. Same 16 leaves; `dist/yukti.deps` reorders to match.
  - `dist/yukti-core.cyr`: the version stamp only. It has 0 `alloc` /
    `sys_*` / `syscall` references.
- **Downstream:** the bundle body is byte-identical to the yukti 2.3.18 that
  cyrius 6.7.18 folds, so consumers on 6.7.18 already compile this code.
  - jalwa passes all 35 of its test files on 6.7.18 (`hardware.tcyr`
    55/55).
  - vani passes 1296 + 111 + 4.
  - argonaut and aethersafha do not include yukti, and the AGNOS kernel's
    source does not include `yukti-core` today.

### Added

- **aarch64 Linux is a supported target.** The issue's steps 5 and 6 were
  the hardware retest and the flip, and both are done. The roadmap's "Held —
  hardware-bound" Cortex-A72 item and its "run `filesystem_usage` on pi"
  item are closed. The latter was `fs usage root ok` / `avail > 0`, which
  failed on every ARM host from 2.3.2 to 2.3.11 (the ESYSXLAT `accept 43`
  defect, CHANGELOG [2.3.12]) and passes on the Pi. `scripts/retest-aarch64.sh`
  is now the hardware regression guard: its pass and fail lines stopped
  saying "promote from held" and "stay on 2.1.0". macOS-arm64 and agnos
  still have not run the suite (roadmap).

### Changed

- **Toolchain:** cyrius 6.7.9 → 6.7.18. `cyrius.lock` was regenerated from a
  clean `lib/`: 44 hashes, of which 31 changed. Every `lib/*.cyr` is
  byte-identical to the 6.7.18 snapshot. `lib/sakshi.cyr` and `lib/patra.cyr`
  are byte-identical to the `dist/` bundles of the sakshi 2.5.10 and patra
  1.16.6 tags.
- **The Linux x86_64 DCE binary is 59,624 B smaller,** and the change is
  sakshi's, not yukti's. `.text` is 1,072 B smaller and `.rodata` 281 B
  larger. `.bss`, which the image carries before `.rodata`, goes from
  79,080 B to 19,176 B.
  - sakshi 2.5.10 re-declares its four top-level arrays in bytes
    (`var _sk_ring_buf: u8[4096]`).
  - A bare top-level `var x[N]` is N × 8 bytes, so at 2.5.8 the two 4 KiB
    ring buffers reserved 32 KiB each, with `_sk_udp_addr` and
    `_sk_span_stack` also 8× their intent. That was 68,736 B where 8,592
    were meant.
  - Every program that includes sakshi gets the 60,144 B back. yukti has no
    bare top-level array of its own.

### Fixed

- **The CLI printed a stray NUL after its header.** `src/main.cyr:12` wrote
  27 bytes of the 26-byte literal `"========================\n\n"`, so every
  run emitted `\0` before `Found N device(s)`. `od -c` shows
  `= \n \n \0 F o u n d`. 6.7.18's cyrlint now checks a write's length
  against its literal (cyrius TL-3), and CI's lint gate failed on it:
  `write length 27, but its literal is 26 bytes`. The length is now 26. The
  CLI is not part of the bundle.

### Issues closed

Both are archived in `docs/development/issues/archive/`.

- **`2026-04-19-aarch64-syscall-portability.md`:** resolved by the hardware
  retest (see Added). Its relative links were re-pointed for the archive,
  and the cyrius proposal link now points at the proposal's archived home.
- **`2026-11-08-dh-size-collides-with-goonj.md`:** resolved upstream by
  goonj 2.3.2, which renamed its layout to `DHVANI_IR_*`. yukti's `DH_*`
  family is kernel-safe ABI in `src/core.cyr` and stays. Verified in a unit
  that includes hisab 3.5.0, goonj and the yukti 2.4.0 bundle, in dhvani's
  order:
  - With goonj 2.3.1 the filed `duplicate symbol 'DH_SIZE'` warning
    reproduces.
  - With goonj 2.3.2 there is no warning, and `alloc(DH_SIZE)` reserves 24
    bytes.
  - A name scan of yukti's `src/` against goonj's bundle finds exactly
    `DH_SIZE` shared at 2.3.1 and nothing at 2.3.2.

### Documentation

- **`docs/development/roadmap.md`:**
  - The pin section is 6.7.18.
  - The 2.4.0 plan (security hardening + prepared statements) becomes 2.5.0,
    and device-shape extensions become 2.6.0.
  - New items:
    - **`: Result` on the public Result-returning fns.**
      `cyrius header dist/yukti.cyr` exits 1 with 52 refusals under 6.7.18,
      which cyrius 6.7.12 parks as each fold's own patch.
    - **A cross-bundle name scan.** The stdlib-name gate could not see
      goonj, which is not a fold.
  - The toolchain-integration verbs were re-verified present under 6.7.18.
- **`CLAUDE.md`** caught up on 2.3.17 and 2.3.18, which it had missed:
  - no raw-syscall exception;
  - no `SYS_PPOLL` gate allowance;
  - the 16-leaf `.deps`;
  - sakshi and patra as stdlib folds;
  - the top-level `main();` call, in place of `syscall(60, …)`, which the
    gate rejects.
- **`cyrius-usage.md`, `threat-model.md`, `README.md`:** the 6.7.18 pin and
  the fold versions. aarch64 is described as shipped.

### Consumer-visible

- No public API change. The bundle body is the one cyrius 6.7.18 already
  ships as yukti 2.3.18, so consumers see this release only as a version
  stamp at the next fold.
- yukti can be relied on on aarch64 Linux.

## [2.3.18] - 2026-10-20

**`dist/yukti.cyr` compiles when included alone.** cyrius vendors the bundle as
`lib/yukti.cyr`, and `include "lib/yukti.cyr"` on its own was a compile error
(undefined `PATRA_OK`, with `sakshi_*`, `patra_*` and `fl_*` left undefined).
The bundle's `# Requires` block named only `fs`, `hashmap` and `process`.
Filed by cyrius as `2026-10-19-yukti-fold-does-not-compile-alone`. Part of the
cyrius 6.7.16 fold wave. The pin stays at cyrius 6.7.9, and there is no public
API change.

Verification:

- **Tests:** 845/845 in `yukti.tcyr`, plus 15/15 in `yukti_raw_include.tcyr`
  under `--no-deps` with no `undefined function` in its output (was 4, and it
  ran under the `[deps]` prepend); 845/845 under `qemu-aarch64`.
- **The cyrius repro:** `printf 'include "lib/yukti.cyr"\n' | cycc` with this
  bundle as `lib/yukti.cyr` (cyrius main, in flight for 6.7.16) exits 0 with
  no warning and no undefined function for x86_64 Linux, agnos, Windows, both
  Mach-O targets, aarch64 Linux and cx. With the 2.3.17 bundle it exits 1 on
  every one.
- **Fuzz, `core_smoke`, lint, fmt, vet, stdlib-name scan:** all pass under
  cyrius 6.7.9.
- **Builds:** `src/main.cyr` is warning-free for Linux x86_64 and aarch64,
  both Mach-O targets, Windows and agnos.
- **Binary:** Linux x86_64 with DCE 179,032 B (179,024 at 2.3.17). The 8 B
  come from the prepend order: sakshi and patra are now prepended in
  `[deps].stdlib` order. agnos 538,968 B (387,880 at 2.3.17, +151,088), and
  178,520 B with DCE (170,792, +7,728): patra is now compiled into the agnos
  build, where nothing calls it (see Fixed).
- **Bundles:** `dist/yukti.cyr` regenerated by the 6.7.9 `distlib`. Only the
  requires block, `device_db.cyr`'s header comment and the version stamp
  changed. `dist/yukti-core.cyr` changed only its version stamp.

### Fixed

- **The bundle's requires block names every module it calls into.**
  `cyrius.cyml` declared sakshi and patra as `[deps.*]` git deps.
  `cyrius distlib` never writes a named dep into `dist/yukti.deps` or the
  requires block. Its compile-verify also treated the named deps, and the
  stdlib leaves they bring (`io`, `freelist` and others), as already in scope.
  Both are cyrius stdlib folds, so they now sit in `[deps].stdlib`, as in
  vani's manifest, and the git blocks are gone. `dist/yukti.deps` now lists
  the 16 leaves the 6.7.9 verify derives:

  `syscalls io patra string str alloc result freelist chrono vec fnptr
  sakshi fs hashmap process fmt`

  It was 3. `[deps].stdlib` has no per-target form, so this drops
  `[deps.patra]`'s `target = "linux"`: the prepend now brings patra into the
  agnos build too, and the bundle's requires block includes it on every
  target. `src/device_db.cyr` still gates itself off on agnos, and
  `src/lib.cyr`'s `#ifndef` gates only its own include, so on agnos patra is
  dead code: measured with 6.7.9, `cyrius build --agnos src/main.cyr` grows
  387,880 → 538,968 B (+151,088), and 170,792 → 178,520 B with DCE (+7,728).
  patra compiles clean on agnos. `device_db.cyr`'s header (it ships in the
  bundle), the `cyrius.cyml` comment and `src/lib.cyr`'s comment now say so.
- **`yukti_raw_include.tcyr` tests the bundle alone.** It used to include
  `lib/sakshi.cyr` and `lib/patra.cyr` itself. A plain `cyrius test` prepends
  every `[deps]` stdlib module anyway, so the file could not see the missing
  leaves. Measured at 2.3.17: a probe that includes only the bundle passed
  under a plain `cyrius test` and failed under `--no-deps`. CI and release now
  run the file with `cyrius test --no-deps`. It includes `dist/yukti.cyr` and
  `lib/assert.cyr` only, and its rows reach four of the modules the bundle
  calls into:
  - `process`: `trigger_device`.
  - freelist: `device_event_new` and `udev_event_new`.
  - patra and sakshi: `device_db` open, record, `is_known`, close and a failed
    open.

  Against the 2.3.17 bundle it fails to compile (`PATRA_OK`, plus 15 reachable
  undefined functions).
- **The raw-include step fails on any undefined function.** An undefined
  function is a compile warning, and the run passes unless a row calls it.
  With `lib/fs.cyr` dropped from the requires block (`is_dir` and `dir_list`
  undefined), or `lib/hashmap.cyr` (`map_get`, `map_new`, `map_set`), the file
  still read 15/15. CI's and release's Test step now captures the run's output
  and fails on any `undefined function` line, which is the issue's acceptance:
  the bundle included alone compiles with no undefined function.
- **CI's dist-sync step diffs the `.deps` sidecars.** Both `distlib` profiles
  rewrite `dist/yukti.deps` and `dist/yukti-core.deps`, but the step diffed
  only the two bundles, so a stale or hand-trimmed sidecar passed. It now
  checks all four files.
- **`cyrius.lock`** regenerated from a clean `lib/`. It holds the same 44
  hashes (6.7.9's `lib/sakshi.cyr` and `lib/patra.cyr` are the 2.5.8 and
  1.16.0 tags), and the two git commit pins are gone.

### Consumer-visible

- A consumer that includes the bundle alone now gets sakshi, patra and the
  stdlib leaves from its requires block. Include-once is keyed on the path, so
  a consumer that already includes them first is unaffected. A consumer
  resolving yukti through `cyrius deps` now gets `sakshi` and `patra` from
  `dist/yukti.deps` as stdlib leaves.

## [2.3.17] - 2026-10-12

**yukti issues no raw syscall.** The udev monitor waits through cyrius
6.7.9's `sys_ppoll`, so `_yk_ppoll`, its local x86_64 `SYS_PPOLL = 271`
and CI's one allowed raw-`syscall()` site are gone; the optical and eject
paths call `sys_ioctl` directly. The toolchain moves to cyrius 6.7.9, and
the dep tags are the ones it bundles (sakshi 2.5.8, patra 1.16.0).

Verification:

- **Tests:** 845/845 in `yukti.tcyr`, plus 4/4 in
  `yukti_raw_include.tcyr`; 845/845 under `qemu-aarch64`.
- **Fuzz, `core_smoke`, lint, fmt, vet, stdlib-name scan:** all pass under
  cyrius 6.7.9.
- **Builds:** `src/main.cyr` is warning-free for Linux x86_64 and aarch64,
  both Mach-O targets, Windows and agnos. The Windows build warned
  `syscall 271 … not routed` before.
- **Binary (DCE):** 179,024 B (was 179,592 on 6.7.5; 179,032 from the pin
  move alone).
- **Bundles:** `dist/yukti.cyr` and `dist/yukti-core.cyr` regenerated by the
  6.7.9 `distlib`.

### Changed

- **`sys_ppoll` replaces `_yk_ppoll`** (`src/udev.cyr`, `src/syscalls.cyr`).
  `udev_monitor_poll` calls `sys_ppoll(&pfd, 1, tsp, 0, 8)`. The stdlib
  wrapper carries the per-target number (271 on x86_64, the 1073 alias on
  aarch64) and the declines (-78 on macOS, -38 on Windows and agnos), which
  `_yk_ppoll` carried itself since 2.3.12 / 2.3.14. Return values are
  unchanged on every target. A three-call probe (zero fds, a bad timespec
  pointer, one bad fd) gives 0 / -14 / 1 on Linux x86_64 and aarch64 (pi),
  -78 on ach and ecb, and -38 on cass; agnos returns -38 with no syscall.
  The only caller tests `ret < 0`.
- **`_yk_ioctl` is gone** (`src/optical.cyr`, `src/storage.cyr`): the 8
  sites call `sys_ioctl`. Its agnos arm returned -38, which cyrius 6.7.9's
  agnos peer now returns itself. `_yk_lstat` stays: its agnos arm is the
  real lstat #102.
- **CI:** the raw-syscall gate allows no site (it required `_yk_ppoll`'s
  exactly once), and the stdlib-name gate drops its `SYS_PPOLL` allowance.
- **Toolchain:** cyrius 6.7.5 → 6.7.9. sakshi 2.5.8 and patra 1.16.0 are
  what 6.7.9 bundles, so `lib/sakshi.cyr` and `lib/patra.cyr` are
  byte-identical to the tags and patra's shadow warning is gone;
  `cyrius.lock` regenerated from a clean `lib/`.

### Consumer-visible

- yukti no longer declares `SYS_PPOLL`. On Linux x86_64 and Intel macOS the
  6.7.9 stdlib declares the same 271; on Windows yukti was its only
  declarer, so a Windows build that named it calls `sys_ppoll` instead.

## [2.3.16] - 2026-10-08

**The SMB mount data can no longer be rewritten by a credential.** Part of the
cyrius 6.7.5 stdlib wave (W2). `network_mount` wrote the SMB username and
password into the cifs mount data unchecked, so a username of `bob,uid=0`
mounted the share with every file owned by root. It also gets the symlink
guard that `storage_mount` has, and `storage_unmount` only removes a mount
directory under `/run/media/` whose path has no `..` and no `//`. The
toolchain moves to cyrius 6.7.5 and the dep tags to the W2 releases.

Verification:

- **Tests:** 845/845 in `yukti.tcyr` (was 804, +41), plus 4/4 in
  `yukti_raw_include.tcyr`. Each fix's new assertions fail without it (see
  each entry below). The aarch64 cross-build passes 845/845 under
  `qemu-aarch64`.
- **Fuzz, `core_smoke`, lint, fmt, vet, stdlib-name scan:** all pass under
  cyrius 6.7.5.
- **Binary (DCE):** 179,592 B (was 161,256 on 6.6.18). The pin move alone
  makes it 179,456 B; this release's code adds 136. Without DCE: 552,328 B
  (548,096 B at the pin move alone; was 488,936).
- **Bundles:** `dist/yukti.cyr` and `dist/yukti-core.cyr` regenerated by the
  6.7.5 `distlib`.

### Security

- **SMB mount-option injection** (`src/network.cyr`). The cifs mount data is
  one comma-separated `key=value` list, and the kernel parses it for a mount
  that runs as root. `_build_smb_options` appended `username=` and
  `,password=` without checking them. A `,` in either credential ended its
  option and started a new one, so a username of `bob,uid=0` mounted with
  `uid=0`. The same trick sets `file_mode=`, `noperm` or `forceuid`. A NUL
  silently dropped every option after it. The fix:
  - **Username:** `,`, `=` and NUL are refused.
  - **Password:** `,` and NUL are refused. It is not escaped as `,,`. The
    kernel's cifs parser reads `,,` as a literal comma
    (`smb3_fs_context_parse_monolithic`), but `security_sb_eat_lsm_opts`
    runs first, and SELinux splits on every single comma. So an escaped
    `,,context=…` would still reach SELinux as a mount option of its own. A
    password with a comma never mounted through this path anyway, because the
    comma split it. `=` stays allowed in a password.
  - **Domain:** `NetworkShare` has no domain field, so no `domain=` is ever
    written. The host and path go into the mount source, not into this list.

  `_build_smb_options` returns 0 for a refused credential.
  `network_mount` refuses with `MOUNT_FAILED`, naming the credential, before
  it creates the mount point or calls `mount(2)`. It now builds the options
  ahead of `xmkdir`. The new `test_smb_option_injection_refused` (+17) covers
  the `,uid=0` injection, each refused byte, the `,,` form, that no directory
  is left behind, and that the span stack stays balanced. Without the fix, 7
  assertions fail and the run then segfaults.
- **`network_mount` follows no symlinked target** (`src/storage.cyr`,
  `src/network.cyr`). `storage_mount` has refused a symlinked or
  non-directory mount target since the audit MED-2 TOCTOU guard (the
  CVE-2026-27456 class). `network_mount` had no copy of that guard, so an
  SMB or NFS mount followed the symlink. The guard moves into a shared
  `_mount_target_check`, with the same three refusals and messages, and
  both mount paths call it after `xmkdir`. It is one helper rather than a
  second inline copy, because an inline fix is how the 8 KB `/proc/mounts`
  truncation came back in `network_list_mounted` (2.3.4). The new
  `test_mount_target_guard` (+11) covers a symlinked and a regular-file
  `network_mount` target. It also covers a symlinked `storage_mount`
  target, whose guard had no test before. Without the `network_mount`
  call, `mount(2)`'s EPERM comes back as `PERMISSION_DENIED` instead of
  `MOUNT_FAILED`, and the run then segfaults.
- **`storage_unmount`'s rmdir gate** (`src/storage.cyr`). After a successful
  `umount2`, `storage_unmount` removed the mount point if it began with
  `/run/media/`. That was a raw prefix match, so `/run/media/../../srv/data`
  passed it and `rmdir` removed a directory outside `/run/media/`. The
  decision is now `_unmount_rmdir_allowed`. It requires a path under
  `/run/media/` with `_path_has_traversal == 0` (no `..` component, no
  `//`), and it never allows `/run/media/` itself. The new
  `test_unmount_rmdir_gate` (+9) tests the predicate directly, because
  reaching the rmdir needs a `umount2` that succeeds, which needs root and
  a real mount. With the old gate, 5 of the 9 fail.

### Fixed

- **`map_errno_to_err`'s EPERM / EACCES error detail is a `Str`**
  (`src/error.cyr`). It was found while writing the tests above. A non-root
  `mount(2)` returns EPERM, and `map_errno_to_err` stored its `operation`
  cstr (`"mount"`, `"network mount"`) as the error's detail. Every reader
  takes the detail for a `Str`, so `yukti_err_to_str` read the cstr's first
  8 bytes as a data pointer. It now wraps the cstr with `str_from`; the IO
  branch already built a `Str`. `test_error_errno_mapping` gains 4
  assertions, two of which fail without the fix.

### Changed

- cyrius 6.6.18 → 6.7.5, sakshi 2.5.6 → **2.5.8**, patra 1.15.1 →
  **1.16.0**. Both are the W2 stdlib-wave tags, and both are AHEAD of what
  6.7.5 bundles (sakshi 2.5.7, patra 1.15.2). The 6.7.6 refold brings them
  into the stdlib. Until the pin reaches it, two effects are expected, and
  `cyrius.cyml` explains both:
  - `lib/patra.cyr` is the 1.16.0 tag, so `cyrius build` warns
    `./lib/ shadows … patra 1.16.0 (pinned: 1.15.2)`.
  - `lib/sakshi.cyr` is the 6.7.5 **fold** (2.5.7), not the 2.5.8 tag.
    patra's sidecar names `sakshi` as a stdlib leaf, and the fold wins over a
    named dep of the same name. So `cyrius.lock`'s sakshi commit line names
    2.5.8 while its `lib/sakshi.cyr` hash is the fold's. 2.5.8 changes only
    sakshi-private constants and a Windows-only UDP return code, so nothing
    yukti calls behaves differently.

  patra 1.16.0 turns five silent wrong answers into errors (`LIMIT 0`,
  `SUM`/`MIN`/`MAX` on a non-`INT` column, identifiers over 31 bytes,
  `ORDER BY` an unknown or chain column). `device_db` uses none of these
  shapes. 1.16.0 also recovers an orphaned WAL before every statement.
- `cyrius.lock` was regenerated from a clean `lib/`: 44 hashes, 2 commit
  pins. An in-place `cyrius deps` had kept the 1.15.1 / 2.5.6 commit lines
  next to the new ones.
- The four private mount-safety predicates (`_starts_with_dir`,
  `_path_has_traversal`, `_is_forbidden_mount`, `_yk_starts_with_cstr`) are
  now `: bool`, as are the two this release adds (`_smb_cred_ok`,
  `_unmount_rmdir_allowed`). A bool reads as 0 / 1, so no call site changes.
  **The bundle now needs cyrius 6.7.3 or later.** The public predicates wait
  for 2.4.0, because their declared type is public surface.
- Four resolved issue files moved to `docs/development/issues/archive/`, each
  with a status line:
  - the cc5_aarch64 SIGILL, fixed in Cyrius 5.4.8;
  - the aarch64 tarball packaging, shipped under `bin/` since cyrius 5.8.2;
  - the `ERR_*` enum collision, fixed by `YUKTI_ERR_*`;
  - the cycc 6.6.0 `parse_uevent` parameter clobber, fixed in cyrius
    [6.6.0].

  The live references now point at `archive/`. The aarch64 portability
  issue stays open, because its real-hardware retest has not run.
- Roadmap:
  - **Struck:** the `_read_sysfs_attr` borrowed-pointer item, which was
    refuted: `str_from_buf` allocates and copies. Also the
    `yukti-core.deps` `alloc` item, fixed by the 6.6.18 distlib. Also the
    three items this release fixes.
  - **Added:** restore dep-tag lockstep at the next pin move; teach the
    stdlib-name gate to read `const`; public `: bool` in 2.4.0.
  - **Reworded:** the `validate_mount_point` allowlist item now says it is a
    consumer contract.

## [2.3.15] - 2026-10-06

**The bundle compiles from a raw include.** The toolchain moves to cyrius
6.6.18 and `dist/` is regenerated by its `distlib`. `dist/yukti.cyr` now
opens with a compile-verified `# Requires` block (`include "lib/<leaf>.cyr"`
for each leaf of `dist/yukti.deps`), so with the named deps' bundles in front
of it, `include "dist/yukti.cyr"` compiles with nothing else. Before, the
bundle had no includes and the stdlib came only from the consumer's own
manifest. The sidecars now list exactly the leaves the compile-verify
fixpoint proves the bundle needs. No source change.

Verification:

- **Tests:** 804/804 in `yukti.tcyr`, plus 4/4 in the new
  `yukti_raw_include.tcyr`. Against the 2.3.14 bundle that file does not
  compile: `dir_list` (fs), `map_new` / `map_set` (hashmap) and `exec_vec` /
  `exec_capture` (process) are undefined. Against the 2.3.15 bundle it passes.
- **Bundles:** `cyrius distlib --check` reports both bundles current.
- **Fuzz, `core_smoke`, lint, fmt:** all pass under cyrius 6.6.18.

### Changed

- cyrius 6.6.7 → 6.6.18, sakshi 2.5.5 → 2.5.6, patra 1.15.0 → 1.15.1 (the
  versions cyrius 6.6.18 bundles). Kept at 2.5.5 / 1.15.0, `cyrius build`
  warned that `./lib/` shadowed the pinned patra 1.15.1, and `cyrius deps`
  had already swapped the bundled sakshi 2.5.6 into `lib/` under a lock that
  recorded the 2.5.5 commit. `cyrius.lock` regenerated.
- `dist/yukti.deps`: 18 leaves → 3. Before: `syscalls string alloc str fmt
  vec hashmap io fs tagged process fnptr chrono args freelist atomic sync
  thread_local`. After: `fs hashmap process`. Dropped: `alloc args atomic
  chrono fmt fnptr freelist io str string sync syscalls tagged
  thread_local vec`, which the named deps (sakshi, patra) bring.
- `dist/yukti-core.deps`: `alloc` → no leaves. The kernel-safe profile
  needs no stdlib, which is what `programs/core_smoke.cyr` asserts.
- `dist/yukti.cyr` carries the `# Requires` block; both bundle headers
  carry 2.3.15.

### Added

- `tests/tcyr/yukti_raw_include.tcyr`: includes only `lib/sakshi.cyr`,
  `lib/patra.cyr`, `dist/yukti.cyr` and `lib/assert.cyr`, round-trips a
  `yukti_err_new`, and calls `trigger_device` on a non-sysfs path (rejected
  before it spawns anything) so the `process` leaf is reachable. The CI and
  release Test steps run it.

## [2.3.14] - 2026-09-27

**The ppoll bridge declines on macOS.** Darwin has no ppoll, and neither
Mach-O backend routes the number yukti issues for it (271 on x86_64, the
stdlib's 1073 alias on arm64), so every Mach-O build that included yukti
warned `syscall N not routed`. Reached, `_yk_ppoll` was a SIGSYS kill on
Intel and, before cyrius 6.6.8, a silent re-run of the previous syscall on
Apple Silicon. It now returns Darwin's -ENOSYS (-78) without issuing a
syscall, the way the agnos arm already returns -ENOSYS. The Linux arm is
`#ifndef`-guarded as well, so the number is not even compiled there. The
only caller is the udev netlink monitor, which is Linux-only. The toolchain
moves to cyrius 6.6.7, with the dep tags that release bundles.

Verification:

- **Tests:** 804/804 on x86_64 and under `qemu-aarch64` (was 803; one new
  assertion, listed below).
- **Fuzz, `core_smoke`, lint, fmt, vet, the stdlib-name gate and the
  raw-syscall scan:** all pass under cyrius 6.6.7. The raw-syscall scan
  still finds exactly 1 call, at the allowed site.
- **Bundles:** a second `cyrius distlib` / `cyrius distlib core` run
  regenerates both byte-identically.
- **Mach-O:** built with cyrius 6.6.7, neither build warns about ppoll any
  more (271 / 1073 are gone). The remaining warnings there come from the
  stdlib (`thread_local`'s arch_prctl, the aarch64 peer's pause / epoll /
  inotify) and are fixed in cyrius 6.6.8.

### Fixed

- `_yk_ppoll` (`src/syscalls.cyr`) declines on macOS with -78 instead of
  issuing an unrouted syscall.

### Added

- `test_ppoll_bridge_per_target`: on Linux a zero-fd ppoll with a zero
  timeout returns 0 (the number reaches ppoll and nothing else). On macOS and
  agnos the bridge declines.

### Changed

- cyrius 6.6.6 → 6.6.7, sakshi 2.5.2 → 2.5.5, patra 1.14.3 → 1.15.0 (the
  versions cyrius 6.6.7 bundles). `cyrius.lock` regenerated.

## [2.3.13] - 2026-09-27

**yukti stops redeclaring stdlib names.** Every enum member and top-level
`var` in Cyrius is a program-wide global, and the last definition wins. yukti
declared eight names that the stdlib also declares, so it changed their values
for every program that included it. They now have private `_YK_` names. The
toolchain stays on cyrius 6.6.6, and 2.3.12's aarch64 statfs fix is carried
unchanged. cyrius 6.6.6 bundles 2.3.11, so the cyrius release that folds this
one is the first to ship that fix.

Verification:

- **Tests:** 803/803 on x86_64, and 803/803 under `qemu-aarch64` (was 797; the
  6 new assertions are listed below).
- **Fuzz and `core_smoke`:** 3/3 fuzz, and `core_smoke` passes, both native and
  under qemu-aarch64.
- **Static gates:** lint 0 warnings and 0 untracked deferrals, fmt clean, vet
  33 deps with 0 untrusted and 0 missing. The raw-syscall scan finds 1 call,
  at the allowed site.
- **Bundles:** a second run of `cyrius distlib` and `cyrius distlib core`
  regenerates both bundles byte-identically. Both `.deps` sidecars are
  unchanged (18 and 1 leaves).
  - A probe that takes the address of all 322 `pub fn` in `dist/yukti.cyr`
    compiles for x86_64, aarch64, both Mach-O targets, and agnos. The agnos
    probe leaves out the Linux-only `device_db` surface.
  - `dist/yukti-core.cyr` compiles for all six targets. It runs on x86_64,
    under qemu-aarch64 and under wine.
- **Mach-O:** neither build warns `duplicate symbol 'O_NONBLOCK' redefined
  with conflicting value` any more. The ppoll warning is still there (see
  the roadmap).

### Fixed — eight stdlib names redeclared program-wide

| was | now | stdlib declares it in |
|---|---|---|
| `O_RDONLY = 0` (`enum EjectConst`) | `_YK_O_RDONLY` | every peer; `io.cyr` on agnos |
| `O_NONBLOCK = 2048` (`enum EjectConst`) | `_YK_O_NONBLOCK` | the Linux and macOS peers |
| `MS_RDONLY` / `MS_NOSUID` / `MS_NODEV` / `MS_NOEXEC` (`enum MountFlag`) | `_YK_MS_*` | both Linux peers |
| `SOCK_DGRAM = 2` (`enum NetlinkConst`) | `_YK_SOCK_DGRAM` | `net.cyr` |
| `SOL_SOCKET = 1` (`enum NetlinkConst`) | `_YK_SOL_SOCKET` | `net.cyr` |

What the old names did:

- **Darwin.** `O_NONBLOCK` is 4 there, and 2048 is Darwin's `O_EXCL`. A
  Mach-O build that included yukti turned every `O_NONBLOCK` in the program
  into `O_EXCL`, stdlib code included. `SOL_SOCKET` had the same shape: when
  yukti came after `net.cyr`, its Linux value 1 replaced `net.cyr`'s Darwin
  0xFFFF, so `net`'s `setsockopt` calls passed the wrong level.
- **Windows and agnos.** Neither peer declares `O_NONBLOCK`, so yukti
  supplied one to other libraries. The same is true of `MS_*` on every
  non-Linux target.
- **Linux.** The values agree, so nothing changed at runtime.

`_YK_O_NONBLOCK` now follows the target. It is 4 on Darwin and 2048
everywhere else, which is Linux's value on both x86_64 and aarch64 and the
value every target received before. It moved to `src/syscalls.cyr`, the first
module in the chain, next to the other per-target definitions.

`enum NetlinkConst` was renamed as a whole: `_YK_AF_NETLINK`,
`_YK_SOCK_CLOEXEC`, `_YK_NETLINK_KOBJECT_UEVENT`, `_YK_SO_RCVBUF` and
`_YK_RECV_BUF_SIZE`. Its other names are just as likely to be added to the
stdlib.

No public API changed. Every renamed constant was used only inside yukti.
One consumer did rely on a renamed name by accident: **vani 1.2.6** reads
`O_NONBLOCK` in `_audio_open_pcm`, and on Windows only yukti declared it.
That build already failed on `SYS_FCNTL`, and it now also reports
`O_NONBLOCK`. vani 1.2.5, the version cyrius 6.6.6 bundles, does not use it,
and builds the same for Windows before and after this change.

### Added

- **Test `test_private_flags_match_linux_peer`** (6 assertions). On Linux,
  `_YK_O_RDONLY`, `_YK_O_NONBLOCK` and the four `_YK_MS_*` must equal the
  peer's values. Setting `_YK_O_NONBLOCK` to 2049 makes it fail.
- **CI gate "No stdlib names redeclared"** (build job). No enum member
  (valued `A = 1;` or bare `A;`), top-level `var` or top-level `fn` in
  `src/` may take a name that the installed stdlib declares anywhere:
  every platform peer and every fold, not just `./lib`.
  - It must see at least 15 source files and 50 stdlib files, so it cannot
    pass vacuously. Run on the 2.3.12 source, it fails with exactly the 8
    names above.
  - `PCI_VENDOR_AMD` is allowed. It is public API in the kernel-safe core
    profile. mabda declares its own `PCI_VENDOR_AMD = 0x1002`, which is
    ATI's id; yukti uses 0x1022 and names 0x1002 `PCI_VENDOR_ATI`. A program
    that includes both gets one value for both libraries. The rename belongs
    in mabda.
  - `SYS_PPOLL` is allowed. yukti declares it only on non-agnos x86 targets
    (Linux, Mach-O x86, PE). Only the aarch64 peer names it (1073), and that
    peer is never in the same build.

### Changed

- `cyrius.lock` gains the `commit … patra 1.14.3` pin line that `cyrius deps`
  writes. The 2.3.12 lock was missing it.

## [2.3.12] - 2026-09-25

**Cyrius 6.6.2 → 6.6.6, and no raw syscalls.** The deps move with the
toolchain: sakshi 2.5.1 → 2.5.2 and patra 1.14.1 → 1.14.3, the versions 6.6.6
folds. Every `syscall(SYS_*, …)` in `src/` now goes through a stdlib wrapper.
That move fixes `filesystem_usage` on aarch64, which has run accept(2) instead
of statfs(2) since cyrius 6.2.10.

Verification:

- **Tests:** 797/797 on x86_64, and 797/797 under `qemu-aarch64` (was 789
  passed, 2 failed, 791 total).
- **Fuzz and `core_smoke`:** 3/3 fuzz, and `core_smoke` passes, both native and
  under qemu-aarch64.
- **Static gates:** lint 0 warnings, 0 untracked deferrals and 0 notes (was 3).
  fmt clean. vet: 33 deps, 0 untrusted, 0 missing.
- **Builds:** `src/main.cyr` builds with **0 warnings** for x86_64, aarch64
  and agnos (was 0 / 1 / 1). The bench, `core_smoke` and all three fuzz
  harnesses are also warning-free for agnos.

### Fixed — `filesystem_usage` ran accept(2) on every ARM host

`src/syscalls.cyr` declared `SYS_STATFS = 43` for aarch64. 43 is aarch64's
native statfs number. But cycc reads a syscall number as an x86 number and
renumbers it through ESYSXLAT, whose x86-compat `accept 43 → 202` row reissued
the call as **accept(2)**. Traced under `qemu-aarch64 -strace` on the 2.3.11
source:

```
accept(6370930,0x00007fab4d70a200,[1937010799]) = -1 errno=14 (Bad address)
  FAIL: fs usage root ok
  FAIL: avail > 0
```

So every aarch64 host answered "statfs failed: errno 14". The suite hid part
of it:

- `test_filesystem_usage_overflow_guards` wraps its 6 root assertions in
  `if (is_ok(...))`, so on aarch64 they were skipped. That is why the aarch64
  run reported 791 total rather than 797.
- `test_filesystem_usage_nonexistent` passed for the wrong reason: accept
  failed too.

This is the "`filesystem_usage()` returns EFAULT on aarch64" item that has been
held as hardware-bound since 2.3.2, with qemu-user's statfs emulation as the
suspect. It was not qemu. cyrius root-caused it from its side (CHANGELOG
[6.6.5], "`lib/yukti.cyr` declares `SYS_STATFS = 43`"). 6.6.6 names statfs in
both Linux peers: x86 137, renumbered 137 → 43 on aarch64.

After the fix, the same run traces `statfs(…) = 0` for `/` and
`statfs(…) = -1 errno=2` for the nonexistent path, with no `accept`. All 797
assertions run and pass. **Verified under qemu-aarch64, not on real ARM
hardware.**

`filesystem_usage` also stopped hardcoding the x86_64-Linux layout. It read
`var buf[120]` with `load64(&buf + 8/16/24/32)`, and now reads
`var buf[STATFS_BUFSZ]` through `statfs_bsize(&buf)`, `STATFS_BLOCKS`,
`STATFS_BFREE` and `STATFS_BAVAIL`. On Linux the offsets are the same. They
differ elsewhere:

- Darwin's `statfs64` is 2168 bytes, with a 32-bit `f_bsize` at 0.
- agnos fills a frozen 32-byte record with `f_bsize` at 0.

The 2.3.8 FUSE sanity guards are unchanged; only the reads changed.

### Changed — every kernel call goes through a stdlib wrapper

19 raw call sites in `src/`:

| was | now | sites |
|---|---|---:|
| `syscall(SYS_IOCTL, …)` | `_yk_ioctl` → `sys_ioctl` | 8 (`optical.cyr` ×7, `storage_eject`) |
| `syscall(SYS_SOCKET, …)` | `_yk_socket` → `sys_socket` | 2 (udev monitor, `network_probe_host`) |
| `syscall(SYS_CONNECT, …)` | `_yk_connect` → `sys_connect` | 1 |
| `syscall(SYS_BIND, …)` | `_yk_bind` → `sys_bind` | 1 |
| `syscall(SYS_SETSOCKOPT, …)` | `_yk_setsockopt` → `sys_setsockopt` | 1 |
| `syscall(SYS_RECVFROM, …)` | `_yk_recvfrom` → `sys_recvfrom` | 1 |
| `syscall(SYS_PPOLL, …)` | `_yk_ppoll` (still raw inside; see below) | 1 |
| `syscall(SYS_LSEEK, …)` | `xlseek` | 2 (`partition.cyr`) |
| `syscall(SYS_STATFS, …)` | `_yk_statfs` → `sys_statfs` | 1 |
| `syscall(SYS_NEWFSTATAT, 0 - 100, p, &b, 256)` | `_yk_lstat` → `sys_fstatat(AT_FDCWD, p, &b, AT_SYMLINK_NOFOLLOW)` | 1 |

yukti's own `SYS_*` declarations are gone:

- The x86_64 and aarch64 `enum YkSyscalls` blocks. The stdlib now names each
  of those syscalls per target.
- The agnos `YkSyscallsAgnos` band of fake numbers 9001–9010. Its statfs stub,
  9009, shadowed agnos's real 103.

The one survivor is x86_64's ppoll number, 271 (see below).

**The agnos half.** The agnos stdlib peer is standalone. It wraps none of
socket, bind, connect, setsockopt, recvfrom, ioctl or fstatat, and its statfs
and lstat take an explicit path length. So each of these gets a `_yk_*` bridge
in `src/syscalls.cyr`, following `_yk_mount` / `_yk_umount2` (2.3.0 / 2.3.1):

- **agnos has the real syscall:** the bridge calls through. `_yk_statfs` →
  statfs #103, and `_yk_lstat` → lstat #102.
- **agnos lacks the call:** the bridge fails closed with -ENOSYS. That covers
  `_yk_ioctl`, `_yk_socket`, `_yk_bind`, `_yk_connect`, `_yk_setsockopt`,
  `_yk_recvfrom` and `_yk_ppoll`.

agnos binaries cannot run here, so this was checked by disassembly:

- A probe that calls `_yk_statfs` has exactly one more `mov $0x67,%eax` (103)
  than a probe that calls neither bridge. The extra site is inside a 3-argument
  (path, len, buf) call.
- A probe that calls `_yk_lstat` has exactly one more `mov $0x66,%eax` (102).
- The 2.3.11 agnos binary carries `mov $0x2331` (9009), `$0x2332` (9010),
  `$0x2329` (9001) and `$0x232a` (9002). The 2.3.12 one carries none of them.

**Compiled and disassembled for agnos, not run there.**

**x86_64 issues the same syscalls as before.** Each stdlib wrapper uses the
number the raw call already issued: lseek 8, ioctl 16, socket 41, connect 42,
recvfrom 45, bind 49, setsockopt 54, statfs 137 and newfstatat 262.

The TOCTOU guard now calls `sys_fstatat` with the named per-target
`AT_FDCWD` / `AT_SYMLINK_NOFOLLOW`. It deliberately does not use `sys_lstat`:
on x86_64 that issues lstat(6), which could trip a seccomp allowlist that
admits only newfstatat. `var stbuf[144]` is now `var stbuf[STAT_BUFSZ]`, which
is 144 on Linux and 48 for agnos's lstat.

A full x86_64 trace could not be taken: qemu-x86_64's TCG CPU never exposes
an invariant TSC, and sakshi's clock init refuses to start without one. The
partial trace up to that point shows the expected `statfs`, `mkdir` and `open`
calls.

**`_yk_ppoll` is the one raw `syscall()` left in yukti.** Neither Linux peer
wraps ppoll:

- The aarch64 peer names it 1073, a private alias that ESYSXLAT routes to
  native 73. Native 73 itself cannot be issued, because the x86-compat
  `flock 73 → 32` row claims it.
- The x86_64 peer does not name it at all, so `src/syscalls.cyr` keeps 271 for
  x86_64 Linux only.

**Also moved onto the portable helpers:**

- **`_yk_mkdir` is deleted.** lib/io.cyr's `xmkdir` (cyrius 6.5.7) does
  exactly what it did: it computes the length on agnos and passes the mode
  through elsewhere. `storage_mount` and `network_mount` call it directly.
  `test_yk_mkdir_creates_directory` is now `test_xmkdir_creates_directory`,
  with the same 5 assertions.
- **All 6 `sys_open` sites in `src/` → `xopen` / `file_open`.** Three of them
  passed numeric flags (`0`, `1`, `577`). Those were cyrlint's three "raw
  sys_open w/ literal flags" notes, now 0, and they close the roadmap item for
  them. On Linux it is the same `open(2)`: `xopen(p, f)` is
  `sys_open(p, f, 0644)`, and the mode is ignored without `O_CREAT`. The udev
  rule writer keeps its explicit mode with
  `file_open(p, O_WRONLY | O_CREAT | O_TRUNC, 420)`.
- **The fuzz harness spells its open flags as `O_*`.**
  `fuzz/fuzz_partition_table.fcyr` had `xopen(_tmp_path, 577)`.
- **Stale comments that quoted raw numbers are corrected.** They were:
  - `SYS_UNLINK = 87` above an `xunlink` call (87 is timerfd_gettime on
    aarch64).
  - `SYS_STAT=4` above `query_permissions`.
  - "via SYS_MOUNT (165)" and "via SYS_UMOUNT2 (166)".

### Changed — toolchain 6.6.2 → 6.6.6; sakshi 2.5.2, patra 1.14.3

The dep tags track what the pinned toolchain folds. 6.6.6 bundles sakshi 2.5.2
and patra 1.14.3, so those are the pins; newer local tags are folded into the
next cyrius release.

- **`lib/`** was re-resolved from clean. All 42 files are byte-identical to
  the 6.6.6 release tarball, which also ships `bin/cycc_aarch64` for the CI
  aarch64 step.
- **`cyrius.lock`** goes from 41 to 42 entries (+`alloc_cx.cyr`), 20 hashes
  change, and it now carries the `cyrius 6.6.6` stamp line.
- **Lock gate:** on a fresh copy, `cyrius deps --no-lock` then
  `cyrius deps --verify` passes 42/42 and leaves the lock untouched. With one
  vendored file tampered, `--verify` fails with exit 1.

Two 6.6.x fixes reach yukti with no source change here:

- patra 1.14.3's WAL `O_NOFOLLOW` fix. The old flag was the x86_64 bit, so on
  aarch64 a symlink at the WAL path was followed and its target truncated.
  `device_db` inherits the fix.
- The aarch64 build's `lib/io.cyr:442: raw syscall 32` warning, from the
  stdlib's `xflock`, is gone as of 6.6.4.

### CI — the raw-syscall gate now bans named syscalls too

The 2.3.2 gate rejected only `syscall(<digit>`. It now rejects any `syscall(`
in `src/`, `programs/`, `tests/` and `fuzz/`, with comments stripped. The one
exception is `_yk_ppoll`'s line. It is matched by file and spelling and must
appear **exactly once**, so a scan that silently matches nothing fails instead
of passing. The gate also rejects numeric flags passed to `xopen` /
`file_open` / `sys_open`, the check patra 1.15.0 added.

Mutation-tested with nine cases:

- **Fails, as it should:**
  - a named raw call in `src/syscalls.cyr`
  - `syscall(60, 0)` in a fuzz harness
  - `syscall(SYS_GETPID)` with a trailing comment in the tests
  - `xopen(p, 0)`
  - `file_open(p, O_WRONLY | 64 | 512, 420)`
  - the allowed site deleted
  - a scan that sees only 5 files
- **Passes, as it should:** the clean tree, and `syscall(SYS_GETPID)` inside a
  comment.

### Performance

Binary sizes, as 2.3.11 on 6.6.2 → 2.3.11 on 6.6.6 → **2.3.12**:

| target | 2.3.11 / 6.6.2 | 2.3.11 / 6.6.6 | 2.3.12 |
|---|---:|---:|---:|
| x86_64 (`CYRIUS_DCE=1`) | 161,128 B | 161,312 B | **161,256 B** |
| aarch64 | 742,600 B | 808,288 B | **808,240 B** |
| agnos | 152,632 B | 152,688 B | **152,608 B** |

The aarch64 +65.7 KB is the toolchain alone. 6.6.5 grew the ESYSXLAT table to
58 rows and inlines it at every aarch64 syscall site.

**Benchmarks are flat within code-placement noise.** Three builds were
interleaved over 3 rounds: 2.3.11 on 6.6.2, 2.3.11 on 6.6.6, and 2.3.12. The
median |Δ| between the last two is 3.1%. The largest move is
`storage/filesystem_parse_case`, 44 → 58 ns. No benchmarked function changed,
so this was tested rather than assumed. Three builds that only append an
**unused** function to `src/syscalls.cyr` moved the same benchmarks as far or
further:

| benchmark | 2.3.12 | + unused fn (3 builds) |
|---|---:|---|
| `storage/filesystem_parse_case` | 58 ns | 60 / 45 / 44 ns |
| `optical/detect_disc_type_bluray` | 566 ns | 520 / 515 / 510 ns |
| `udev/extract_caps_optical` | 434 ns | 514 / 543 / 602 ns |

`src/syscalls.cyr` heads the include chain, so any change there shifts every
later function's address. No benchmark does more work.

`docs/benchmarks/history.csv` is not appended here, because
`scripts/bench-history.sh` labels rows with `HEAD`. Run it after this commit.

### Not verified

- **Real ARM hardware (pi).** Everything aarch64 above ran under qemu-aarch64.
- **agnos runtime.** Compiled and disassembled only.
- **macOS.** The Mach-O builds compile but have not been run. They still warn
  about two pre-existing items, both recorded in the roadmap:
  - The ppoll number is unrouted on Darwin.
  - `storage.cyr`'s `enum EjectConst` re-declares `O_NONBLOCK = 2048`, which
    is Darwin's `O_EXCL`.

## [2.3.11] - 2026-09-12

### Changed

- **Toolchain `6.6.0` → `6.6.2`.** No source change: this repo was already on the
  value form, so the flip cost it nothing. Re-verified on every surface it ships —
  build, tests, and any bench/fuzz/distlib target, including every
  `[lib.<profile>]` bundle.

## [2.3.10] — 2026-09-06

### Fixed

- ⛔ **19 error-propagation sites returned the payload without its tag — an error that read as
  SUCCESS.** The 2.3.9 migration to cyrius 6.6.0's Result value form rewrote the declaration and
  the predicate of the standard idiom but not its `return`:

  ```
  var res_tag, res = f();
  if (is_ok(res_tag) == 0) { return res; }   # ← the payload ALONE; the Err tag is gone
  ```

  A propagated `Err(77)` arrived at the caller as `tag=77, is_err=0`. Every site is now
  `return Err(res);`. Affected `linux.cyr` (9), `optical.cyr` (6), `storage.cyr` (2),
  `network.cyr` (1) and `udev_rules.cyr` (1) — device enumeration, mount, and optical/network
  query paths, i.e. precisely the calls whose only job is to report failure.

  ⚠ **Neither spelling is a type error** — both are `return <i64>;` — which is why this survived
  a green build and a green test suite. cyrius 6.6.0 now WARNS on it (a fn that returns a pair on
  one path and a single value on another), and that diagnostic is what found these.

## [Unreleased]

## [2.3.9] — 2026-09-06

**Cyrius 6.6.0 `Result` value-form migration.** The pin moves 6.5.29 → 6.6.0,
where `enum Result<T, E>: stack` returns a REGISTER PAIR (tag in `rax`, payload
in `rdx`) and allocates nothing. There is no 16-byte box any more, so there is
no `tag at +0 / payload at +8` layout, `payload()` is gone, and every helper
that used to take the box now takes both halves.

790 of 797 assertions pass, 2/3 fuzz harnesses pass, `core_smoke` passes, lint 0
warnings, 0 untracked deferrals, `vet` 33 deps clean, x86_64 and aarch64 both
build. The 7 missing assertions and the third fuzz harness are blocked on a
cycc codegen regression that is NOT part of this migration — see
"Known-red on 6.6.0" below.

### Changed — every `Result` receive site moved to the value form

23 declarations in `src/` and 42 in `tests/` + `fuzz/` were rewritten from

```
var r = f();
if (is_ok(r) == 0) { return r; }
var v = payload(r);
```

to

```
var r_tag, r = f();
if (is_ok(r_tag) == 0) { return r; }
var v = r;
```

The payload deliberately keeps the ORIGINAL variable name, so every downstream
use of the value is untouched and the diff stays confined to the declaration
and the tag-reading call.

Files touched: `src/linux.cyr` (9), `src/optical.cyr` (6), `src/udev.cyr` (3),
`src/storage.cyr` (2), `src/main.cyr`, `src/network.cyr`, `src/udev_rules.cyr`
(1 each); `tests/tcyr/yukti.tcyr` (40); `fuzz/fuzz_partition_table.fcyr` (2).

Two shapes the mechanical rule does not cover, fixed by hand:

- **`payload(f(...))` on a direct call** — 8 sites in `tests/tcyr/yukti.tcyr`
  read `var devices = payload(linux_dm_enumerate(mgr));`. `payload` has no
  1-argument replacement, so these became
  `var devices_tag, devices = linux_dm_enumerate(mgr);`.
- **`is_ok(f(...))` on a direct call** — 57 assertion sites such as
  `assert(is_ok(validate_mount_point("/mnt/usb")), ...)` needed NO change.
  `is_ok` takes the tag, which is exactly what `rax` carries, so the direct
  form still reads the tag under the value form. Verified with a standalone
  probe against the 6.6.0 compiler rather than assumed.

No test was deleted or weakened. `test_error_result` still asserts the payload
is 42 and `test_linux_dm_get_nonexistent` still asserts it is 0 — both now read
the bound payload variable instead of calling `payload()`.

### Checked — no hand-rolled box reads

`payload()` failing to compile is loud; a hand-rolled `load64(r)` / `load64(r + 8)`
against a register pair is not — it dereferences a plausible-looking address and
reads garbage. Every `load64(x)` and `load64(x + 8)` in `src/`, `tests/`,
`fuzz/` and `programs/` was checked against what produces `x` — 18 of the
`+ 8` shape and 27 bare. All 45 are yukti's own struct accessors
(`yukti_err_kind`, `mr_dev_path`, `pt_entries`, `toc_tracks`, the
`filesystem_usage` struct, …). Zero were Result box reads.

### Known-red on 6.6.0 — a cycc stack-slot regression, NOT this migration

Three assertions-bearing tests and one fuzz harness SIGSEGV under cycc 6.6.0:

- `test_parse_uevent_usb_add`
- `test_parse_uevent_remove`
- `test_parse_uevent_no_header`
- `fuzz/fuzz_parse_uevent.fcyr`

All four go through `parse_uevent` (`src/udev.cyr:479`), and none of them touch
`Result` at all. The crash reproduces on the **unmigrated 2.3.8 tree** compiled
with cycc 6.6.0, and the same tree compiled with cycc 6.5.29 passes 797/797 — so
it is a compiler regression, not a migration defect.

The mechanism: inside `parse_uevent`, the `len` PARAMETER is overwritten with a
`Str` data pointer partway through the split loop, so `for (var i = 0; i <= len; …)`
never terminates and walks off the buffer. Bisected across installed toolchains
to **cycc 6.5.57** (6.5.56 good, 6.5.57 bad) — the release that added
`_try_aggregate_copy_assign`, the multi-word copy for `dst = src` on aggregates.
`Str` is `struct Str { data; len; }`, so `action = val;` where `action` was
declared `var action = str_from("");` now copies two words into a slot the
declaration path sized for one, clobbering the neighbouring stack slot.

Reduced to a 20-line stdlib-only repro; no `CYRIUS_IR` / `CYRIUS_RELOADELIM` /
`CYRIUS_FRAMETRIM` / `CYRIUS_MONOMORPH` / `CYRIUS_STACK_ARRAYS` setting avoids
it. The repro and the bisect are recorded in
`docs/development/issues/2026-09-06-cycc-660-parse-uevent-param-clobber.md`; the
four tests stay in the tree unmodified so they go green the moment the compiler
is fixed.

## [2.3.8] — 2026-08-19

**Untrusted input.** The four correctness items from the 2.3.4 audit backlog,
all of the same shape: a value that comes off a disk, out of `/proc`, or back
from patra was used without checking it, and produced a wrong answer or an
unsafe read.

797 assertions (was 774, +23), 3/3 fuzz, `core_smoke` passes, lint 0 warnings,
0 untracked deferrals, vet 33 deps clean, x86_64 / aarch64 / agnos all build.

### Fixed — `device_db_get_preference` returned strings pointing into freed memory

Every preference this function returned pointed at memory that had already been
released, and whether the caller saw the right value depended on whether
anything had reused the block yet.

Two stdlib facts combine badly:

- **`str_from` does not copy.** `str_from_a` is
  `store64(s, cstr); store64(s + 8, slen)` — it keeps the caller's pointer.
- **`patra_result_get_str` returns a raw pointer into the result row**, and
  that row lives inside the `rs` allocation, so `patra_result_free(rs)` —
  three lines further down — frees it.

The same call also ran an unbounded `strlen` over a fixed 256-byte column with
no guaranteed NUL, so a field holding exactly `COL_STR_SZ` non-NUL bytes scanned
off the end of the field and through whatever followed.

Both fixed by a new `_db_own_str`, which uses patra's own bounded accessor
(`patra_result_get_str_len` stops at `COL_STR_SZ`) and then `str_clone`, which
memcpy's into a fresh NUL-terminated buffer the caller owns.

Gated by forcing the reuse: fetch a preference, run 40 rounds of patra work over
the freed block, *then* read the string. Reverting to `str_from` produces
exactly the predicted corruption — 2 failures on `mount_point` and `fs_type`.

### Fixed — GPT type GUIDs that were not one of four hardcoded values rendered as one garbage byte

`_gpt_type_guid_to_str` returned a cstr **literal** for the four known GUIDs and
`_format_guid`'s **Str** for everything else — a function whose return *type*
depended on which branch it took. The single call site wrapped it in
`str_from(...)`, correct for a literal and reading a Str struct as a cstr
otherwise.

Measured: an unknown type GUID that should render as
`abababab-abab-abab-abab-abababababab` came out as `x`. That is most of the real
world — Windows recovery, LVM PV, ZFS, BIOS boot, LUKS, anything vendor-specific
— all showing a one-character name in a device sidebar.

It now returns a `Str` on every path. The two existing assertions used `streq`
(cstr-vs-cstr) and so only ever covered the literal branches, which is exactly
why the suite stayed green through this; they now use `str_eq_cstr`, and three
new assertions cover the formatted branch including that two different unknown
GUIDs render differently.

### Fixed — GPT LBA fields were used without any range check

Every LBA in a GPT comes off the disk, and the threat model names a hostile disk
explicitly. Until now:

- `entry_start_lba * SECTOR_SIZE` overflowed i64 and wrapped to a negative or
  aliased seek target.
- `end_lba - start_lba + 1` with `end < start` yielded a **negative** sector
  count, which flowed into `pe_size_sectors` and out to callers.
- `sector_count * SECTOR_SIZE` overflowed for a large span.
- A u64 LBA above 2^63 reads as a **negative** i64 here.

New `GPT_MAX_LBA` (2^48 sectors — 144 PB, far past any real device and low
enough that `lba * 512` cannot approach i64 overflow) bounds both the entry
array offset and each entry's start/end, and `end < start` is rejected. Entries
that fail are skipped via a `keep` flag rather than `continue`, because 2.3.5
measured a `continue` aborting a loop in `src/udev.cyr` after one iteration and
that trigger was never isolated.

Six hostile fixtures added to `fuzz_partition_table` driving each case through
the real entry point. Removing the per-entry checks trips
**`INVARIANT VIOLATED: negative size_sectors`**.

⚠ Honest limit: the `entry_start_lba` guard is **not** gated. Removing it still
passes, because a wild seek simply reads nothing and the loop breaks — the
observable outcome is identical. It is defense-in-depth against handing a
wrapped negative offset to a seek, and is recorded as such rather than counted
as covered.

### Fixed — `filesystem_usage` overflowed above ~839 TiB, and trusted `statfs` blindly

`(used_bytes * 10000) / total_bytes` overflows i64 once `used_bytes` passes
`i64max / 10000` — about 839 TiB — returning a negative or wrapped percentage.
`blocks * bsize` had no overflow check at all.

`statfs` looks like a kernel call, but **a FUSE or network filesystem supplies
these numbers itself**, so they are not trustworthy bounds. Now rejects a
non-positive or implausible `f_bsize` (> 1 MiB), a negative `f_blocks`, and a
block count whose byte product would overflow; clamps `f_bfree`/`f_bavail` into
range. The percentage is computed by halving both sides until the multiply is
safe, which costs at most one part in 10^4 — below the precision this x100
figure reports.

### Fixed — `_audio_load_drivers` took an unbounded card index from `/proc/asound/cards`

The parsed index was used directly as a vec fill count, and the rebuild that
follows is O(n) per line — so a crafted or corrupted line
(`999999999 [x]: drv - x`) made it O(n²) on an arbitrary n. ALSA's own ceiling
is `SNDRV_CARDS = 32`; anything at or above that is not a card index, so the
line is dropped.

The parse is now `_audio_parse_cards_text`, split from the file read so the
bound is testable without a real `/proc/asound/cards` — and the read goes
through the shared `read_procfs_text` added in 2.3.4, which clears one more of
the raw-`sys_open` portability notes (4 → 3).

### Notes

- Binary 467,792 → 467,928 bytes (+136).
- `filesystem_usage`'s guards are the one item here that cannot be gated by
  reverting: the real `statfs` will not return hostile values on demand. The
  test asserts a real mount still reports sanely, and checks the replacement
  scaling arithmetic directly on the boundary values.
- Two of my own additions tripped gates added in earlier releases, which is the
  point of having them: a churn key containing `XXX` was flagged as an untracked
  deferral by the 2.3.6 deferral gate, and a long fixture line by the lint
  120-column rule.

## [2.3.7] — 2026-08-19

**Memory retention.** The three findings the 2.3.4 audit grouped under that
heading, all fixed: `DeviceInfo` retained forever, `udev_monitor_run` leaking
per event, and `device_db_open` orphaning handles. Every one mattered for the
same reason — argonaut, aethersafha and the file-manager sidebar are all
long-running refresh loops, so a per-iteration leak is unbounded growth.

774 assertions (was 763, +11), 3/3 fuzz, `core_smoke` passes, lint 0 warnings,
0 untracked deferrals, vet 33 deps clean, x86_64 / aarch64 / agnos all build.

### Fixed — `device_info_free` freed nothing, and the comment explaining why was wrong

It was `return 0;`. A documented free function that did nothing, so **168 bytes
per device were retained permanently even when the caller dutifully called
it** — measured at 2.3.4, 1,000 refreshes of a 10-device sidebar retained
2,560,536 bytes.

The constructor's comment justified this:

> benchmark showed fl_alloc regresses this hot path by ~30% without matching
> fl_free callsites to amortize the per-alloc overhead … so pooling doesn't
> win here

The caveat in that sentence was the whole story. Re-measured, 200,000
iterations of a 168-byte allocation:

| strategy | ns/op |
|---|---|
| `alloc()` — bump, never freed | 22 |
| `fl_alloc` + `fl_free` — recycled | **17** |
| `fl_alloc`, never freed | **133** |

So the freelist *beats* bump when blocks come back, and loses 6× when they do
not. The old measurement was the third row; the conclusion drawn from it
("pooling doesn't win") only held because nothing was freeing.

Routing `DeviceInfo` straight to `fl_alloc` was tried and **measured to
regress**: `device_info/create` went 129 ns → 243 ns, because that benchmark —
like `enumerate_devices` itself — creates without freeing and pays the 133 ns
carve every time. Reporting that rather than shipping it:

| | 2.3.4 | `fl_alloc` attempt | shipped |
|---|---|---|---|
| retained per device | 272 B | 88 B | **88 B** |
| `device_info/create` | 129 ns | 243 ns (+88%) | **138 ns** |
| `udev/device_info_from_udev` | 2.353 µs | 2.341 µs | **2.330 µs** |

What shipped is a yukti-owned recycle list: a freed block is pushed onto
`_di_recycled` and the next `device_info_new` pops it (two loads, cheaper than
bump); when nothing has been freed the list is empty and it falls straight
through to `alloc()`, so a caller that never frees pays exactly what it paid
before. The link is threaded through `DI_ID`, which the constructor overwrites
immediately, so a recycled block carries nothing forward.

**Retention 272 → 88 bytes per device.** The remaining 88 B are the borrowed
`Str`s and the device id: `device_info_new` and the `di_set_*` setters store
caller-allocated pointers **without copying**, so `device_info_free` cannot
free them without double-freeing memory the caller may still hold. Reclaiming
those needs the ownership model `enumerate_devices_into(pool)` would give —
new surface, still tracked separately.

⚠ **Contract change.** `device_info_free` now really frees. Using a
`DeviceInfo` after freeing it was previously harmless and is now a
use-after-free. That is the documented meaning of the call, and the
alternative is unbounded growth in every long-running consumer.

Gated by pointer identity — a freed block must come straight back out of the
next `device_info_new` — plus LIFO ordering, non-aliasing of live blocks, and
that a recycled block does not carry the previous device's identity forward.
Reverting to the no-op produces 3 failures.

### Fixed — `udev_monitor_run` leaked a freelist block on every hotplug event

The `UdevEvent` was never freed on **any** path, and the `DeviceEvent` leaked
on both paths that discard it. A hotplug daemon runs this loop for the life of
the process.

The per-event body is now `_udev_handle_event`, extracted **precisely so it
could be gated** — `udev_monitor_run` needs a real `AF_NETLINK` fd, so as long
as the logic lived inside the loop nothing could test it, which is how it
leaked unnoticed.

Ownership, stated explicitly because it is not obvious:

- **`uevent` — always freed once converted.** `udev_event_free` is
  `fl_free(e)` on the UE *struct* only; the `Str`s it points at are
  bump-allocated and outlive it. `udev_event_to_device_event` stores
  `ue_dev_path(uevent)` into the `DeviceEvent`, and that `Str` stays valid, so
  the event does not dangle.
- **`dev_event` — freed only when no listener saw it.** It is deliberately
  *not* freed after dispatch: `fncall1` hands the pointer downstream and
  nothing frees it today, so a listener that retains the event is currently
  correct. Freeing after dispatch would make that a use-after-free for every
  existing consumer — a contract change, not a repair. Tracked.
- **The attached `DeviceInfo`** is also freed on the reject path.
  `device_event_free` deliberately does not touch it (a `DeviceInfo` can be
  shared and it has no way to know), but here we do know: both were created
  for this event a few lines earlier and nobody received them. This leak was
  **invisible before** — `DeviceInfo` was bump-allocated, so it never showed
  up in freelist accounting. Making `device_info_free` real is what surfaced
  it; the new test failed on exactly this.

Gated by driving 300 filtered events and asserting the freelist carves no new
block. That single assertion covers both frees — dropping either one grows the
arena by 24,000 bytes over 300 events, verified independently.

### Fixed — `device_db_open` orphaned a handle on every reopen

It assigned `patra_open()`'s result straight into the global, so a reopen never
closed the previous handle. Measured by counting `/proc/self/fd` across 8
reopens: **8 leaked file descriptors**, one per reopen; **0** after the fix. A
daemon reopening on config reload or retrying after an error leaked one each
time.

A failed reopen also zeroed the global, silently swapping a live database for 0
so every later call became a no-op returning 0 — indistinguishable from
"nothing recorded". A reopen is now explicitly close-then-open into a local:
a failure leaves no handle **and returns an `Err`**, rather than leaving the
caller to discover it.

An earlier version of this test asserted the handle *value* and **passed
against both the old and new code** — it was measuring nothing. Only the
deliberate-revert check caught that. It now asserts fd counts, which is the
thing that actually differs.

### Notes

- Binary 467,784 → 467,792 bytes (+8).
- The recycle list is a plain LIFO with no double-free detection, unlike the
  stdlib freelist's poison mode. Freeing the same `DeviceInfo` twice would
  make the list cyclic. That is the cost of not paying the 133 ns carve;
  recorded here rather than discovered later.

## [2.3.6] — 2026-08-19

**Gate audit.** 2.3.3 found the format gate failing every file unconditionally;
2.3.5 found the large-stack-buffer check reporting wrong line numbers and
matching inside comments. Two broken gates in three releases, both discovered
only because something happened to trip them, is a pattern — so this release
audits every gate the way those two were found: **deliberately break the thing
each one checks and confirm it fails.**

Result: of 16 gates, **5 were broken** and 1 category had no gate at all. Every
one of the five would have passed a genuinely bad tree.

753 assertions, 3/3 fuzz, `core_smoke` passes, lint 0 warnings, **0 untracked
deferrals** (was 6), fmt clean, vet clean, x86_64 / aarch64 / agnos all build.

### Fixed — the version gate could not detect a version regression

`grep -q "$VERSION" CHANGELOG.md` matches the version **anywhere** in the file,
including its own historical entry. Measured with the tree at 2.3.5:

| VERSION | old gate |
|---|---|
| `2.3.2` — rolled back **four releases** | **PASS** |
| `9.9.9` — never existed | FAIL |

So the only thing it caught was a version that had never been mentioned. A
rollback, or a VERSION left stale while the CHANGELOG moved on, sailed through.

Now: VERSION must be semver-shaped, must equal the CHANGELOG's **top** entry,
and must match **both** dist bundle headers — the same set that has been
checked by hand at every release since 2.3.3. Verified: 2.3.2 against a 2.3.5
tree now fails.

### Fixed — the vet gate was scanning the one file with nothing in it, and could not fail anyway

Two independent defects:

1. **Wrong target.** `cyrius vet` does not recurse. Pointed at `src/main.cyr`
   it sees exactly one include (`src/lib.cyr`) and reports
   `1 deps, 0 untrusted, 0 missing` regardless of the tree's state. Pointed at
   `src/lib.cyr` — the actual include chain — it reports **33 deps**.
2. **It exits 0 even when it finds something.** Injecting
   `include "lib/totally_untrusted_thing.cyr"` makes vet print
   `34 deps, 0 untrusted, 1 missing` **and exit 0**. So `run: cyrius vet …`
   could never fail the build on its own, at any target.

Now scans `src/lib.cyr` and parses the summary, because the exit code cannot be
trusted: it fails on any untrusted or missing dep, and also fails if the scan
sees fewer than 20 deps (which would mean it was pointed at the wrong file
again). Verified in both directions.

### Fixed — the aarch64 architecture check was tautological

```sh
file "$bin" | grep -q "aarch64"
```

`file` prints the **filename** ahead of its description, and every binary this
loop checks is named `*-aarch64` by construction. So the grep matched the
name, never the architecture, and the check could not fail. Measured: an
**x86_64** build copied to `impostor-aarch64` passed the gate, while `file`
described it as `x86-64`.

Now uses `file -b` (brief — omits the filename) and greps for `ARM aarch64`.
The impostor is now rejected. The loop is also **counted**: it was
`[ -f "$bin" ] || continue`, so a run that produced no binaries at all would
skip every iteration and pass vacuously. It now asserts it verified exactly
`2 + <fuzz harness count>` binaries — 5 today.

### Fixed — a release could publish with empty notes

The release workflow extracts its body with an awk range on
`^## \[<tag>\]`. A tag with no matching heading yields a **0-byte** body, exit
0, and a published release with no notes. Measured: tag `9.9.9` → 0 bytes, no
error. The hardened version gate above makes that unreachable transitively
(VERSION = tag there, VERSION = CHANGELOG top here), but a silent, user-visible
failure is worth its own guard. The step now fails on an empty body and prints
the headings it did find.

### Added — a gate for untracked deferrals

cyrlint reports untracked deferrals (`for now`, `deferred`, `out of scope`, …)
separately from warnings, and CI only ever failed on `warn`. So they
accumulated invisibly: the tree had **6**, and **3 of those were introduced by
2.3.5 itself** with nothing objecting.

This is not bookkeeping. An untracked deferral is an unrecorded promise, and it
is exactly the class that let `skip mock sysfs for now` sit from April to
August — during which the tests it was deferring turned out to be the ones that
found `str_starts_with` being wrong at all six call sites and partitions never
being enumerated at all.

All 6 are now resolved — cross-referenced to the roadmap or audit **on the same
line as the keyword**, which is what cyrlint requires — and CI fails on any
new one. Verified: adding `# this is a hack for now` fails the gate.

### Verified working — no change needed

Broken by deliberate injection, confirmed to fail, then restored:

| gate | how it was proven |
|---|---|
| Lint | a >120-char line → `warn line 224` → gate fires |
| Test | a forced failing assertion → exit 1 |
| Kernel-safe tripwire | `DC_USB_STORAGE == 999` → `FAIL: DC_USB_STORAGE`, exit 1 |
| Fuzz | harness exiting 3 → gate fires |
| Bench | bench exiting 4 → gate fires |
| Dist sync | edited `src/pci.cyr` → regenerated bundles differ |
| Verify ELF | non-ELF file → magic check fires |
| Required files | removed `SECURITY.md` → exit 1 |
| release Verify version | already checks semver shape **and** VERSION == tag |
| sakshi literal/length | added and verified in 2.3.5 |
| Format check | fixed and verified in 2.3.3 |
| Dep-hash verify | verified in 2.3.3 (`38 verified, 1 failed`, exit 1) |

### Notes

- Every gate fixed here was **latent from the day it was written**. None broke;
  they were never able to fail. The recurring shape is a check that looks
  plausible and matches something other than what it means to match — a
  filename instead of an architecture, any historical mention instead of the
  current entry, one file instead of the chain, a comment instead of code.
- The same shape is still present upstream in `dist/yukti-core.deps`, which
  lists `alloc` because cyrius's sidecar generator matches the word inside a
  comment. Confirmed by experiment in 2.3.4; not fixable here (CI's dist-sync
  gate would reject a hand-edit) and still filed for upstream.

## [2.3.5] — 2026-08-19

Repair release: the confidently-wrong answers from the 2.3.4 audit backlog,
plus the test-credibility work. No new public surface — every change here
fixes behaviour that was already meant to work.

**753 assertions** (was 692, +61), 3/3 fuzz, `core_smoke` passes, lint 0
warnings, fmt clean, vet clean, x86_64 / aarch64 / agnos all build.
Binary 467,712 → 467,784 bytes (+72).

Two of the findings below were **not** on the 2.3.4 backlog. They surfaced
because the deferred mock-sysfs tests finally got written, and they are the
most serious things in this release.

### Fixed — `str_starts_with` was called with a C string at all 6 sites, which is undefined behaviour

The stdlib's `str_starts_with(s: Str, prefix: Str)` takes a **Str** prefix. It
has cstr peers for equality (`str_eq_cstr`), containment (`str_contains_cstr`)
and indexing (`str_index_of_cstr`) — but **none for prefix**. So the
natural-looking `str_starts_with(s, "foo")` compiles clean and is silently
wrong: the cstr pointer is read as a Str struct, so `str_len` and `str_data`
return whatever bytes follow it in memory.

The result is **undefined, not merely false**. Measured on 6.5.29: against a
rodata literal it returned 0 for every input; against a `str_cstr()` result it
returned 1 for every input. Which one you get depends on adjacent memory.

Every yukti call site had it:

| site | consequence |
|---|---|
| `udev.cyr:424` | partition filter — see the `continue` bug below |
| `udev_rules.cyr:482`, `:484` | `list_devices` matched neither `P: ` nor `E: `, so it parsed **nothing** |
| `network.cyr:271` | `network_list_mounted` detected **no SMB share** |
| `storage.cyr:690` | the `/run/media/` guard never matched, so unmount **never cleaned up** its mount dirs |
| `storage.cyr:729` | optical devices took the sysfs-delete path instead of `CDROMEJECT` |

Added `_yk_starts_with_cstr` in `src/syscalls.cyr` (first in the include chain,
already the `_yk_` shim home; internal, not `pub`). This also absorbs the
unprefixed `str_starts_with_cstr` that `src/audio.cyr` had defined privately —
which the 2.3.4 audit flagged as a collision waiting to happen the moment the
stdlib gains that name.

### Fixed — partitions were never enumerated, on any machine

`enumerate_devices`' partition scan used two `continue` guards. In this
toolchain that loop **aborted at the first entry that failed a guard** rather
than skipping it. `dir_list` returns sysfs entries in directory order, so the
first entry (`ro`, `size`, `device`, …) killed the scan every time.

Measured in situ with counters inside the real function against a mock tree of
5 entries: **1 iteration, 0 candidates passing**. After restructuring to nested
`if` guards: all 5 iterate and the partition is found.

CLAUDE.md documents `break` as unreliable in var-heavy loops; `continue`
carries the same defect here. Note the honest limit of this finding: **the
trigger is not isolated.** Six synthetic reproductions — `continue` with a
`var` after it, nested loops, `var` loop bounds, allocation in the body,
allocation inside the guard condition, two guards — all behave correctly. So
the in-situ measurement is unambiguous but the minimal case is not known, and
the other 27 `continue` sites in `src/` have **not** been rewritten on a
hypothesis. Most have direct test or benchmark coverage that demonstrates they
iterate fully. Tracked for a follow-up sweep with per-site verification.

### Fixed — every data track on an audio CD was reported as audio

`struct cdrom_tocentry` packs `cdte_adr:4` then `cdte_ctrl:4`. Little-endian
puts the first-declared bitfield in the LOW bits, so the raw byte is
`[ctrl(hi) | adr(lo)]` and `CDROM_DATA_TRACK` (0x04), which is defined against
`cdte_ctrl`, is mask **0x40** on the raw byte.

The code tested `(adr_ctrl & 4)` — bit 2 of **cdte_adr**, which is 0 for the
normal `adr=1`. So the predicate was effectively always false and every data
track was classified as audio, which the audio-CD ripping API then treats as
rippable. Extracted as `_toc_ctrl_is_data` so it is testable without a drive;
8 assertions, verified to produce 4 failures under the old mask.

### Fixed — `list_devices` was reading 2.4% of the udev database

`var buf[8192]` against `udevadm info --export-db`, which is **344,721 bytes**
on an ordinary desktop (measured on the dev box).

Both obvious fixes are wrong here and are documented at the call site: a
`var buf[1048576]` is **static data that lands in the binary** (measured: the
DCE build went 467,720 → 1,516,296 bytes), and an `alloc()` per call leaks a
megabyte per invocation under the bump allocator. So: one lazily-created heap
buffer, reused across calls — 80 bytes of binary growth, no per-call growth —
and truncation is now reported rather than silent.

### Fixed — `mount_count` never incremented, and took `last_seen` with it

`SET mount_count = mount_count + 1, last_seen = <now>`; patra's `_parse_update`
accepts only an INT literal, a `?` param or a STR literal after `=`, so a
column reference failed the **whole statement** and `last_seen` was collateral
damage. Now read-then-write with literals.

Its test asserted `assert(mc >= 0)` — true for every possible value — under a
comment explaining that the UPDATE "may not work". It now asserts the count
reaches 1, then 2, and that an UNMOUNT does not bump it. 3 failures under the
old form.

### Fixed — `network_probe_host` probed the local machine for any hostname

The parser skipped every non-digit and accumulated the rest, so `server.local`
produced **0.0.0.0** — which Linux treats as localhost for `connect(2)`. A
remote-share probe therefore tested the local machine and, if anything was
listening on that port, reported the remote host as reachable. It also accepted
`999.1.1.1` and any number of octets.

Replaced with a strict `_parse_dotted_quad` (exactly four 0..255 octets,
rejects hostnames, empty octets, >3 digits, leading/trailing dots). Failing to
parse now reports unreachable rather than probing a different machine — name
resolution is out of scope and inventing a resolver here would be new surface.
19 assertions.

### Fixed — `udev_monitor_poll` rejected the conventional "block forever"

`tv_sec = timeout_ms / 1000` and `tv_nsec = (timeout_ms - tv_sec*1000)*1000000`
computed unconditionally. For `timeout_ms = -1` that is `tv_nsec = -1000000`,
which `ppoll` rejects with EINVAL — so a caller asking to block indefinitely got
an immediate error and `udev_monitor_run` spun. A negative timeout now passes a
NULL timespec, which is how ppoll spells "no timeout".

### Fixed — a `sakshi_info` literal/length pair over-read by 2 bytes

`linux.cyr` declared 31 for a 29-byte literal, so the log line carried two bytes
of whatever followed it in rodata. Found by sweeping every
`sakshi_*("literal", N)` pair in the tree; it was the only mismatch.

**CI now gates this.** A length longer than its literal is a buffer over-read
that compiles, runs, and prints plausible output — nothing else catches it. The
security job now checks every literal/length pair in `src/`, `programs/`,
`tests/` and `fuzz/`.

### Fixed — CI's large-stack-buffer check reported the wrong line and matched inside comments

Caught by CI failing on this very release. The check is:

```awk
awk -F: '/var [A-Za-z_][A-Za-z0-9_]*\[[0-9]+\]/ { ... print FILENAME":"NR": large stack buffer ...' src/*.cyr
```

Two defects, both latent since it was written and both surfaced by the
`list_devices` comment above, which documents the measured cost of a
`var buf[1048576]`:

1. **`NR`, not `FNR`.** awk is handed `src/*.cyr`, so `NR` counts records
   across *all* files. `src/udev_rules.cyr` starts at cumulative record 6355,
   so the comment at line **413** was reported as line **6767**. Only the
   first file alphabetically ever reported a correct line number — every
   other hit this gate has ever produced pointed at the wrong place.
2. **It matched inside comments.** The security job's own header says
   *"Matches code lines only — rejects patterns in `#` comments"*, but that
   handling lives in the `scan()` helper and this awk block never had it. So
   documenting a buffer size failed the build.

Now strips everything from the first `#` before matching (covering trailing
comments as well as whole-line ones) and reports `FNR`. Coverage also extends
to `programs/*.cyr`, which it never scanned. Verified both directions: a real
`var evil_big[1048576]` injected into `udev_rules.cyr` is caught and reported
at its true line, while both a whole-line and a trailing comment mentioning
one are ignored.

### Changed — test credibility

- **8 mock-sysfs tests, deferred since the April 2026 Rust port.** The file
  carried "Linux device manager tests (13 in Rust — skip mock sysfs for now)"
  and only 5 were ported. The blocker was **stale**: `linux_dm_with_root` has
  always existed and `linux_dm_enumerate` honours it, so a real tree under
  `/tmp` works. These drive enumeration end to end — device discovery, sysfs
  field population, removable flag, size conversion, partitions, cache lookup by
  id, refresh of an existing device, and re-enumeration stability. **They are
  what found the two headline bugs above.**
- **`test_linux_dm_listener` was a duplicate of `test_linux_dm_new`** — it
  asserted `ldm_sysfs_root(mgr) == "/sys"` and nothing about listeners, on the
  stated grounds that a function-pointer listener needs global state. It does; a
  module-level counter is that global state. Now asserts delivery happens, that
  the handler receives the right event, that repeat dispatch delivers again, and
  that a reject-all filter suppresses. 3 failures when dispatch is disabled.
- **`test_udevadm_sysfs_path_gate` had only negative assertions**, so an
  `_is_sysfs_path` that rejected everything would have passed it. Now asserts
  acceptance of `/sys/` paths and rejection of the `/sysfoo` prefix trick.
- **`fuzz_parse_uevent` only ever mutated the header.** Its own comment admitted
  it: `strlen()` stops at the first NUL, so the NUL-separated `KEY=VALUE`
  properties — the actual parsing surface — were never touched by the mutation
  or truncation loops. The payload is now built byte-wise with an explicit
  length, so NULs are inside the fuzzed region: 4000 single-byte mutations, 2000
  two-byte mutations, and truncation across the whole thing.
- **`fuzz_partition_table` asserted nothing** beyond "does not crash". It now
  checks invariants that must hold for any input — table type in range, entry
  count bounded, `PT_NONE` carries no entries, no negative index / start_lba /
  size, `size_bytes >= size_sectors` (catching a wrapped multiply), booleans
  actually 0/1, name length sane — each with a distinct exit code so a CI
  failure names the broken invariant. Verified to fire.

## [2.3.4] — 2026-08-19

P(-1) audit / refactor / hardening / security sweep. Ten parallel dimension
reviews with two adversarial verifiers per finding — 153 agents, 72 raw
findings, 142 verdicts, 44 refuted — plus a manual in-code deferral review.
Full write-up in [`docs/audit/2026-08-19-audit.md`](docs/audit/2026-08-19-audit.md).

**692 assertions** (was 669, +23), 3/3 fuzz, `core_smoke` passes, lint 0
warnings, fmt clean, vet clean, and x86_64 / aarch64 / **agnos** all build.

**No finding survived at HIGH.** Every HIGH-rated raw finding was downgraded or
refuted on verification — usually because reachability was never traced, or
because a userspace `mount.cifs` helper option had been mistaken for a kernel
`mount(2)` parameter. Stated plainly rather than inflated.

### Fixed — sakshi spans leaked on 18 error paths, permanently killing observability after 16

The most consequential finding, and the sweep did not find it — a manual
deferral review did. See *What the sweep did not catch* in the audit.

`sakshi_span_enter` pushes onto a fixed 16-entry stack behind `_sk_span_depth`,
a global that is **never reset**, and silently no-ops once
`_sk_span_depth >= _SK_MAX_SPANS`. An unbalanced enter therefore burns one of 16
slots for the life of the process; after 16, **all structured logging stops with
no diagnostic**. Before that, each leak makes the next `span_exit` pop the wrong
frame, misattributing span names and elapsed times. CLAUDE.md lists sakshi
logging on all device operations as a key constraint.

Measured with a probe reading `sakshi_span_depth()` between calls:

| call | depth |
|---|---|
| `open_tray(bad dev)` | 0 → **1** |
| `close_tray(bad dev)` | 1 → **2** |
| `read_toc(bad dev)` | 2 → **3** |
| `storage_eject(bad dev)` | 3 → **4** |

`udev_monitor_run` is worse and structural — `enter=1, exit=0`, so the daemon
main loop leaks on its **success** path. Sixteen failed ejects on a flaky
optical drive and argonaut/aethersafha lose logging for good.

18 `sakshi_span_exit()` calls added across `optical.cyr` (6), `storage.cyr`
(10), `linux.cyr` (1) and `udev.cyr` (1). `storage_unmount` was checked and is
**not** affected — its exit at `storage.cyr:638` dominates all four of its
returns, which the probe confirmed. Post-fix the probe reads 0 → 0 throughout.

A regex over enter/exit pairs was not good enough: it produced 3 false
positives and missed 3 of `read_toc`'s 4 leaks. The runtime probe settled it.

New `test_span_balance_on_error_paths` drives nine error paths and asserts the
depth is unchanged. Verified to fail when it should — reverting one
`sakshi_span_exit` yields 10 failures.

### Fixed — every `struct stat` offset in `src/` was an x86_64 literal

`src/` contained **zero** named `STAT_*` constants. `query_permissions`
(`device.cyr:157`) read `load32(&buf + 24/28/32)`, which is x86_64-Linux only;
aarch64-Linux is `STAT_MODE=16, STAT_UID=24, STAT_GID=28`, so on aarch64 it read
**st_uid as the mode, st_gid as the uid, and padding as the gid**. Flagged
independently by three dimensions.

`storage.cyr:575` had the same bug in the TOCTOU symlink guard added for audit
MED-2 — offset 24 is `st_uid` on aarch64, so the guard compared a uid against
`S_IFLNK` and could never fire. That one was already filed for this release; the
second instance is what turned it from a slip into a pattern.

Both now use the stdlib's per-target `STAT_MODE`/`STAT_UID`/`STAT_GID`/
`STAT_BUFSZ`, which resolve to exactly 24/28/32 on x86_64 — a provable no-op
there, a correctness fix on aarch64.

**The agnos build caught fallout the tests could not.** agnos's `struct stat` is
`{mode@0, nlink@8, size@16, ino@24, blocks@32, mtime@40}` in 48 bytes with **no
uid or gid field at all**, so `STAT_UID`/`STAT_GID` do not exist there and the
build failed. `query_permissions` now fails closed on agnos rather than
returning a fabricated 0/0 a caller would read as root-owned — the same
philosophy `_yk_mount` states in `src/syscalls.cyr`.

### Fixed — `network_list_mounted` had re-introduced the 8 KB `/proc/mounts` truncation

Flagged by four independent dimensions. `var readbuf[8192]` +
`file_read_all(..., 8192)` is exactly the defect audit **MED-3 (2026-04-19)**
fixed in `find_mount_point`, whose own comment says `/proc/mounts` exceeds 8 KB
on container/btrfs/snap-heavy systems. It came back because that fix lived
**inline in one function** instead of being shared, so every network share past
the cut vanished and an already-mounted share read as not-mounted.

Extracted `read_procfs_text(path, cap)` into `storage.cyr`, used by both call
sites. Chunked 4 KB reads to EOF, bounded at `PROC_READ_CAP` (1 MB) against a
hostile `/proc` file, and — unlike either previous version — it **reports**
truncation via `sakshi_warn` instead of silently returning a short answer.
Third instance of the pattern, which is what makes extracting it justified
rather than speculative.

### Fixed — udev rule name and rule content were both injectable

Two distinct injections, each flagged by two dimensions.

**Path.** `write_rule`/`remove_rule` concatenate the rule name into
`"<rules_dir>/<name>.rules"`, and `validate_rule` checked only that it was
non-empty. `../../../etc/cron.d/evil` escapes `rules_dir`; `write_rule` opens
with `577` = `O_WRONLY|O_CREAT|O_TRUNC`, so that is **arbitrary file
create-and-truncate**, and `remove_rule` — which never called `validate_rule`
at all — is **arbitrary unlink**.

**Content.** `render_rule` emits `KEY=="VALUE"` unescaped. A value of
`x", RUN+="/bin/sh -c '…'` closes the rule and authors a second one, and udev
runs `RUN+=` **as root** on device events.

Added `_is_safe_rule_name` (allowlist `[A-Za-z0-9_-]`, 1..64) and
`_is_safe_rule_token` (rejects `"`, `\`, DEL and every control byte — a udev
rule is one line by definition), applied to the name and to every match/action
key and value, with `remove_rule` gated directly. `ATTR{idVendor}` still passes,
asserted by test. 12 new assertions; neutering both allowlists produces 8
failures.

### Changed — `find_mount_point` and `network_list_mounted` share one procfs reader

Consequence of the MED-4 fix, called out separately because it also converts a
raw `sys_open` with literal flags to `xopen`, clearing one of the five
agnos-portability lint notes.

### Deferred to a later release

Held out to keep this release reviewable; all re-verified and filed with
file:line in the audit and roadmap. Highlights:

- **`DeviceInfo` is retained forever** — `device_info_free` is a no-op and
  **measured 256 bytes/device permanently**, 2,560,536 bytes after 1,000
  refreshes of a 10-device sidebar, with `free` called every time. The deferral
  comment's "pooling doesn't win here" is true for one enumeration and false for
  a daemon, and a no-op `free` misleads callers. All three consumers are
  long-running refresh loops.
- **`udev_monitor_run` leaks a freelist block pair and a property hashmap per
  event.**
- **GPT fields used without range validation** — entry-array offset can wrap i64
  to 0; `end_lba < start_lba` yields a negative size.
- **`device_db_open` overwrites a live handle without closing it**;
  `device_db_get_preference` returns `Str`s aliasing patra-owned memory.
- **`adopt defer { sakshi_span_exit(); }`** — verified working on every
  early-return path in 6.5.29 and recommended by sakshi's own docs; deferred
  because it also changes which work falls inside the measured span.
- **Mock-sysfs tests** — the "skip mock sysfs for now" blocker on 8 of the 13
  ported Rust tests is **stale**: `linux_dm_with_root` exists and
  `linux_dm_enumerate` honours it.

### Upstream — sakshi 2.4.11

The span-leak investigation found a defect on sakshi's side as well, and it is
the reason the yukti bug was so expensive: `sakshi_span_enter` returned `0` on
overflow — **the same value it returns on success** — and emitted nothing. So
an unbalanced enter was undetectable by the caller and invisible to the
operator, right up until the 16th one silently ended all tracing.

Fixed in **sakshi 2.4.11** (pin also moved 6.5.15 → 6.5.29): the enter returns
a non-zero cumulative drop count when refused, and the first drop emits a
one-shot `sakshi_warn`. Enter/exit pairing semantics are deliberately
unchanged — the stronger fix (skip the exit matching a refused enter) alters
observable behaviour for unbalanced callers, and sakshi is included by every
AGNOS Cyrius project, so it is a minor rather than a patch.

**yukti still pins sakshi 2.4.10 here** — 2.4.11 is committed locally but not
yet tagged. Bump `[deps.sakshi]` and regenerate `cyrius.lock` once it is.

### Notes

- **In-code deferral review.** All four in-tree deferrals audited. One
  (`syscalls.cyr:94`) verified **still accurate** — agnos 6.5.29 does still ship
  0-arity `sys_mount`/`sys_umount` stubs, so the fail-closed bridge rationale
  holds. Two were stale in ways that mattered (above). Zero
  TODO/FIXME/XXX/HACK markers exist in the tree.
- **Refuted findings are recorded** in the audit so they are not re-reported —
  notably the SMB `credentials=` "arbitrary file read", which is a mount.cifs
  *userspace helper* option that never reaches `mount(2)`.

## [2.3.3] — 2026-08-19

Toolchain and dependency refresh: cyrius **6.5.3 → 6.5.29**, sakshi
**2.4.6 → 2.4.10**, patra **1.12.12 → 1.13.8**. The interesting part is not
the bump — it is what the bump broke: one silent-data-loss regression in
`device_db`, one CI gate that would have failed on every file, and formatting
drift across eight sources. All three are fixed here.

**669** assertions pass (was 658, +11), 3/3 fuzz harnesses pass, `core_smoke`
passes, lint 0 warnings, vet clean, both dist bundles regenerate idempotently.

### Fixed — patra 1.13.8 silently stopped recording any device with a >255-byte identifier

The one behavioural regression the bump carried, and it destroys data rather
than announcing itself.

A patra `STR` column is `COL_STR_SZ` = 256 bytes: 255 payload plus a NUL.
patra **≤ 1.12.12** truncated an over-long value to 255 on write, in silence —
`PATRA_ERR_ROWSZ` was declared in the enum and returned from nowhere. patra
**≥ 1.13.6** rejects it instead (their audit S2-8: "truncating silently made two
distinct values indistinguishable on disk"). That is the right call upstream.

yukti discarded the return of **all 12** `patra_exec` calls, and had zero
references to `PATRA_OK` or any `PATRA_ERR_*` anywhere in `src/`. So the
rejection was invisible: the `INSERT` failed, nothing was written, and
`device_db_record_seen` returned 0 exactly as if it had succeeded.

Measured with yukti's own API — three replugs of **one** device, `rows` from
`device_db_device_count()` / `is_known` from `device_db_is_known()`:

| serial length | patra 1.12.12 | patra 1.13.8 | 2.3.3 |
|---|---|---|---|
| 254 B | 1 / 1 | 1 / 1 | 1 / 1 |
| 255 B | 1 / 1 | 1 / 1 | 1 / 1 |
| **256 B** | **3** / 0 | **0** / 0 | **1 / 1** |
| **300 B** | **3** / 0 | **0** / 0 | **1 / 1** |

Both old and new patra were wrong above 255, in opposite directions. Old: the
row landed truncated while the `WHERE` literal still compared at full length, so
the lookup never matched and **every replug appended another duplicate**. New:
nothing is stored at all, so `device_db_device_count()` goes from over-counting
to reporting zero and `device_db_is_known` / `_audio_known` / `_audio_last_seen`
answer "never seen" forever.

**Fix, two parts.**

1. **Clamp to 255 bytes in `_sql_escape_str`.** That function is the single
   funnel every SQL value passes through — *both* stored values and `WHERE`
   literals — so both are clamped identically and still match each other. That
   is why the fix is strictly better than either patra version: it also repairs
   the `is_known = 0` case, which was broken under 1.12.12 too. The raw value is
   clamped, never the escaped result: escaping doubles quotes, so cutting the
   escaped string could split a `''` pair and emit malformed SQL, and patra's
   limit applies to the parsed value anyway. Clamping is logged with
   `sakshi_warn` — two identifiers differing only past byte 255 now collide, and
   that trade is stated rather than hidden.
2. **Check the return.** New `_db_exec` wraps `patra_exec` and emits a
   `sakshi_warn` naming the statement on any non-`PATRA_OK`. All 8 mutating call
   sites route through it. The 4 `CREATE TABLE` calls in `device_db_open`
   deliberately do not — they are expected to fail on an already-initialised
   database. This is the part that stops the *next* one: patra keeps converting
   silent-wrong-answer behaviour into error codes, and 1.13.6 alone added three
   more.

**Reachability** — over-long identifiers are not hypothetical:

- `src/udev.cyr:281` `_read_sysfs_attr` reads into `var attr_buf[256]` via
  `file_read_all(…, 256)`. A sysfs attribute that fills the buffer yields
  **exactly 256 bytes — one over the cap.** This feeds `ID_VENDOR`, `ID_MODEL`
  and `ID_SERIAL_SHORT`.
- `src/audio.cyr:368` builds the USB `hw_id` as `"usb:"` + `PRODUCT` + `":"` +
  `../serial` + `":dev"` + N + `":"` + suffix, where `PRODUCT` and `serial` are
  each their own 256-byte `_read_sysfs_attr` read. A 250-byte USB serial alone
  puts it past 255.
- `parse_uevent` bounds values not at all — it splits an 8192-byte netlink
  buffer on NULs and takes everything after `=`.
- `device_db_set_preference` takes a caller-supplied mount path with no length
  check. `/run/media/<user>/<volume-label>` over 255 bytes is ordinary.

The most exposed callers are downstream: `device_db_record_seen`,
`_record_mount`, `_record_audio_seen` and `_set_preference` have **no in-tree
callers** — they exist for jalwa, argonaut, aethersafha and the file manager.

**Why 658/658 said nothing.** Every fixture used short strings — `"SN12345"`,
`"/mnt/myusb"`, a 23-byte `hw_id`. There was no assertion at or near the
boundary. Two new tests sweep it at **254 / 255 / 256 / 300** bytes for both
`serial` and the audio `hw_id`, asserting one row and a successful lookup after
three replugs. Verified to fail when they should: disabling only the clamp
produces **7 failures**, exactly the >255 cases, while 254 and 255 still pass.

### Fixed — the CI format gate was about to fail unconditionally on a correctly-formatted tree

`cyrius fmt <file>` **no longer prints the formatted source to stdout**. On
6.5.29 it rewrites the file in place and prints nothing. The gate installed at
2.2.2 was:

```sh
diff -q <(cyrius fmt "$f" 2>/dev/null) "$f"
```

which on 6.5.29 compares **empty output against the file** — so every one of the
24 gated sources reports as drifted and the job fails, on a tree that is
perfectly formatted. Measured before the fix: 24 of 24 files "needs fmt",
including `src/core.cyr` and `src/error.cyr`, which `--check` simultaneously
reported as clean. The two answers disagreeing is what gave it away.

Second-order damage: because the no-flag form *writes*, the gate also mutated
the checkout underneath the later "Verify dist bundles are in sync" step, which
then compared regenerated bundles against sources CI itself had just edited.

The 2.2.2 comment justifying the stdout form said `--check` was "exit-code-only
and emits no stdout". That is no longer true. On 6.5.29 `--check` prints the
offending file and its first differing line, exits 1, and leaves the file
untouched — verified both directions on a clean file (exit 0, silent) and on a
deliberately de-indented copy (exit 1, diagnostic, file unmodified). The gate is
back to `cyrius fmt "$f" --check`.

### Changed — 8 files reformatted to the current canonical continuation indent

Real drift, not a gate artifact: `cyrfmt` wants 2 spaces per open paren on
continuation lines, and these had 4-or-flush.

`programs/core_smoke.cyr`, `src/audio.cyr`, `src/network.cyr`,
`src/storage.cyr`, `src/udev.cyr`, `src/udev_rules.cyr`,
`tests/bcyr/yukti.bcyr`, `tests/tcyr/yukti.tcyr`.

Landed as its own whitespace-only change and **proven** to be one, so it can
never be confused with a functional diff:

- `git diff -w` across all eight is empty — the change is whitespace and nothing
  else.
- The DCE-built binary is byte-identical across the reformat:
  `aac154cf5c01805e358d0a6ddde0e7dd6f7d58658be82d2dbca393dbcf789a17` both
  before and after, from the same `CYRIUS_DCE=1 cyrius build src/main.cyr`.
  (Measured on the reformat in isolation, before the `device_db` fix above
  was written — that fix is a deliberate logic change and moves the hash.)

The remaining 16 gated sources were already canonical and are untouched.

### Changed — dependency and toolchain pins

- `cyrius.cyml`: `cyrius = "6.5.3"` → **`6.5.29`**, matching the installed
  wrapper. This clears the `toolchain drift` warning that every build, test and
  bench invocation had been printing.
- `[deps.sakshi]` `2.4.6` → **`2.4.10`**, `[deps.patra]` `1.12.12` → **`1.13.8`**.
  6.5.29 bundles exactly those two versions, so this also clears the second
  standing warning:

  ```
  warning: ./lib/ shadows version-pinned .../6.5.3/lib — 1 bundled lib(s) differ:
        sakshi 2.4.6 (pinned: 2.4.7)
  ```

  Both warnings are now gone; `cyrius build` is silent apart from the
  informational `dead:` note.
- `cyrius.lock` regenerated from a clean `rm -rf build lib && cyrius deps` —
  new commit pins `5815fa9` (sakshi 2.4.10) and `0188523` (patra 1.13.8), and 24
  of the 39 locked hashes moved: `lib/patra.cyr` and `lib/sakshi.cyr` themselves
  plus 22 stdlib files carried over from the 6.5.3 → 6.5.29 tree (`alloc`, `args`,
  `atomic`, `fmt`, `fnptr`, `freelist`, `fs`, `io`, `mmap`, `process`, `result`,
  `string`, `sync`, `tagged`, `vec` and all seven `syscalls*` variants). The other
  15 are byte-identical across the two toolchains. `cyrius deps --verify` reports
  `39 verified, 0 failed`.
- The `[deps.patra]` comment claimed the override could be dropped "once cyrius
  re-bundles patra >= 1.12.12". That has now happened, and the advice was still
  wrong: the override carries `target = "linux"`, which a bundled lib has no way
  to express and which is what keeps patra off the agnos build. Comment rewritten
  to say why it stays, and to note the tag must track the bundled version or the
  shadow warning returns. Confirmed empirically: `cyrius build --agnos
  src/main.cyr` resolves **1 dep, 1 commit-pinned** (sakshi only — patra
  excluded) and compiles clean, against 2 deps / 2 commit-pinned on Linux.

### Changed — `dist/yukti.deps` now declares 18 stdlib leaves, was 15

`atomic`, `sync` and `thread_local` were added. These have been in
`[deps].stdlib` since 2.2.x as patra's transitive requirements, but the sidecar
generator had not been reporting them — the same class of under-declared sidecar
patra fixed on its own side in 1.13.7. A consumer resolving `dist/yukti.cyr`
from the sidecar alone was getting an incomplete list.

### Deferred to 2.3.4

The dependency audit surfaced four issues that **predate this upgrade** and are
not caused by it. Held out deliberately so 2.3.3 stays scoped to the bump plus
the one regression the bump introduced; 2.3.4 is the audit-sweep release. Each
is written up with file:line in `docs/development/roadmap.md`.

- **`mount_count` never increments** — `device_db.cyr:321` emits
  `SET mount_count = mount_count + 1`, and patra's `_parse_update` rejects a
  column reference after `=` with `PATRA_ERR_SYNTAX`, failing the whole
  statement so `last_seen` never updates either. This release's `_db_exec` made
  it audible: the suite now prints
  `[WARN] device_db: devices mount_count update failed` once, from
  `test_device_db_mount_count`. The test at `yukti.tcyr:1768` documents the bug
  rather than catching it (`assert(mc >= 0)` holds for every value).
- **`st_mode` read at the x86_64 offset on all architectures** —
  `storage.cyr:575` hardcodes `+ 24`; aarch64-Linux puts `st_mode` at 16, where
  24 is `st_uid`. The MED-2 TOCTOU symlink guard therefore cannot fire on
  aarch64.
- **`lib/fs.cyr`'s `dir_list` / `is_dir` scratch lost reentrancy** — 6.5.29
  moved it from `alloc(4096)` to `var sbuf[4096]`, which in Cyrius is *static*
  data, not stack. yukti's seven call sites are safe today; the guarantee is
  gone, so it is recorded rather than assumed.
- **`dist/yukti-core.deps` falsely lists `alloc`** — upstream cyrius sidecar
  generator matches the word in comments; confirmed by experiment. Not
  hand-correctable without failing the dist-sync gate.

### Notes

- **Binary size 442,104 → 463,352 bytes** (+21,248, +4.8%), `CYRIUS_DCE=1`,
  x86_64. Measured against a clean `git archive HEAD` checkout resolved at the
  old pins, not against a remembered number. Almost all of it is patra: 1.13.x
  added per-statement WHERE type checking, WAL v4 with database identity, and
  error reporting on paths that previously failed silently. The `device_db`
  clamp and `_db_exec` account for 352 bytes of it.
- **Benchmarks are flat.** All 46 operations within run-to-run noise of the
  2.3.2 baseline; the two largest moves, `storage/find_mount_in` (2.849 →
  2.597 µs) and `find_mount_in_miss` (4.855 → 4.386 µs), are ~9% and sit inside
  the spread these two show across repeat runs. No performance claim is made
  either way. `docs/benchmarks/history.csv` is deliberately **not** appended
  here: `scripts/bench-history.sh` stamps rows with `git rev-parse HEAD`, which
  until this work is committed is still the 2.3.2 commit, and mis-attributing
  2.3.3 numbers to it would corrupt the regression baseline. Run the script
  after committing.
- **`cyrius deps --verify` re-validated on 6.5.29** — the `--no-lock` step in CI
  is load-bearing and its rationale was measured on 6.5.3, so it was re-measured
  here. Corrupting one hash in the committed lock still yields
  `38 verified, 1 failed` **exit 1** under `deps --no-lock` + `deps --verify`,
  and still yields `39 verified, 0 failed` exit 0 under plain `deps` + `verify`.
  The comment in `ci.yml` remains accurate and `--no-lock` must stay.
- **`dist/yukti-core.deps` lists `alloc`** despite the kernel-safe bundle
  containing zero allocation. The only two matches in `dist/yukti-core.cyr` are
  the words "alloc" inside comments on lines 17 and 100; cyrius's sidecar
  generator scans comment text. Pre-existing and byte-identical to what 2.3.2
  committed, so it is not a regression here, and it cannot be hand-corrected
  without failing CI's dist-sync gate — `cyrius distlib` would regenerate it.
  Upstream cyrius issue. The real tripwire, `programs/core_smoke.cyr`, passes.

## [2.3.2] — 2026-07-31

Raw syscall review and cleanup. 2.1.4 migrated all 33 arch-divergent raw
`syscall(N, …)` sites in `src/` and stopped at that boundary; this finishes the job
across tests, fuzz harnesses, benchmarks and `programs/` — 40 sites, now zero.

### Fixed — 20 raw `syscall(87)` calls were silently corrupting the aarch64 test run

The headline number was supposed to be "unlink doesn't work off x86_64". It is worse
than that.

`87` is `unlink` on x86_64 and **`timerfd_gettime(fd, otmr)`** on aarch64. Called as
`syscall(87, path)` the second argument is never set, so the kernel takes whatever
that register happens to hold and **writes 32 bytes of `struct itimerspec` into it**.
Twenty of those fired per test run, from the `device_db` / `audio_db` fixture cleanup.

The effect was not a visible crash. It was a quiet lie:

| build | x86_64 | aarch64 |
|---|---|---|
| 2.3.1 | `658 passed, 0 failed (658)` | **`182 passed, 0 failed (182)`** |
| 2.3.2 | `658 passed, 0 failed (658)` | `656 passed, 2 failed (658)` |

476 assertions vanished from the count and two genuine failures were masked, while
the suite still reported a clean run. Isolated by reverting *only* the 20 unlinks on
top of the fixed tree, which reproduces `182 passed, 0 failed` exactly.

All 20 now use `xunlink`, which also handles agnos's length-carrying
`sys_unlink(path, pathlen)` ABI. Fixture cleanup verified: 10 files leaked per
aarch64 run before, 0 after.

### Fixed — the remaining 20 sites were correct only by accident

`syscall(1)` write ×9, `syscall(60)` exit ×8, `syscall(2)` open, `syscall(3)` close.
These **did** work on aarch64 — verified under `qemu-aarch64`, where the pre-2.3.2
`core_smoke` printed `FAIL:` and exited 1 on a forced assertion failure.

They worked because the backend's `ESYSXLAT` renumbers a whitelist of exactly nine
values `(0,1,2,3,9,10,11,60,228)`. `87` is not on that list, which is the whole
difference. `lib/syscalls.cyr` documents the mechanism as macOS-scoped and
"KNOWN-INCOMPLETE"; relying on it for Linux aarch64 was relying on unspecified
behaviour that happened to hold. Migrated to `sys_write` / `sys_exit` / `xopen` /
`sys_close`, which resolve per target at compile time.

This corrects the 2.3.1 roadmap, which asserted these sites were broken and that
`core_smoke` "cannot fail on aarch64". That came from static reading; running the
binary disproved it.

### Fixed — two writes reported success they had not earned

- `storage.cyr` — the sysfs `/device/delete` eject discarded `sys_write`'s return and
  returned `Ok(0)` regardless. A rejected write meant the device was still there and
  the caller believed otherwise: the same fabricated-success shape `_yk_mount` exists
  to prevent.
- `udev_rules.cyr` — both rule-file writes discarded their return, so a short write
  produced a truncated rule file and still returned `Ok(path)`.

The other ~38 discarded returns in `src/` are deliberate (`sys_close`, stdout writes,
`_yk_mkdir` where `EEXIST` is the expected case) and are left alone, now documented
in the threat model rather than glossed as "every syscall is checked".

### Added — CI gate against raw syscall numbers

The security-scan job now rejects any numeric-literal `syscall(` outside comments
across `src/`, `programs/`, `tests/` and `fuzz/`. Named `SYS_*` constants still pass,
so the arch-conditional layer and the deliberate 9001+ agnos stub band are unaffected.
Verified to pass clean and to catch a reintroduced `syscall(87, …)`.

### Known — `filesystem_usage()` faults on aarch64

The two failures the migration exposed are real and pre-existing: `statfs` returns
`-14` (EFAULT) where `newfstatat` on the *same* static buffer returns 0, so the
buffer is valid and the fault is specific to `SYS_STATFS`. **Seen only under
`qemu-aarch64`** — qemu-user's statfs emulation is a plausible culprit, so this is
filed as hardware-bound pending a Cortex-A72 reproduction, not claimed as a yukti
bug. Tracked in the roadmap's Held section.

Also corrected: `tests/bcyr/yukti.bcyr` announced "45 operations" while running 46.

## [2.3.1] — 2026-07-30

Continues the 2.3.0 agnos ABI sweep with the two sites it missed, and repairs a
toolchain-pin drift that had silently disarmed the dependency lock gate.

### Fixed — `sys_mkdir` passed the POSIX *mode* where agnos expects *pathlen*

The fourth instance of the bug class 2.3.0 swept up, and the one it could not see.
The other three had **mismatched arity**, which cyrius 6.5.1 turned into a hard
error. This one does not:

```
lib/syscalls_x86_64_agnos.cyr:   fn sys_mkdir(path, pathlen)
lib/syscalls_x86_64_linux.cyr:   fn sys_mkdir(path, mode)
lib/syscalls_aarch64_linux.cyr:  fn sys_mkdir(path, mode)    # via mkdirat
```

Both are 2-arity, so `sys_mkdir(path, 493)` (0755) compiled clean on every target
while meaning something different on each. On agnos the `493` bound to `pathlen`,
telling the kernel to read 493 bytes from a path string far shorter than that — an
over-read past the NUL.

Both sites (`storage.cyr`, `network.cyr`) now route through **`_yk_mkdir`**
(`src/syscalls.cyr`). Unlike `_yk_mount`, this one does **not** fail closed: agnos's
`sys_mkdir` is a real syscall rather than a no-op stub, so the bridge computes the
length and calls through correctly. That mirrors the stdlib's own `xrmdir`
(`lib/io.cyr`), which resolves the identical split for the sibling rmdir call and
which `storage.cyr` already used. `mode` is necessarily dropped on agnos — its mkdir
ABI carries no mode argument. **No behavior change on Linux or aarch64.**

### Fixed — 8 `SYS_*` constants were double-defined on agnos, resolved by file order

agnos **is** an x86_64 target, so cycc defines `CYRIUS_ARCH_X86` *and*
`CYRIUS_TARGET_AGNOS` on an agnos build. `src/syscalls.cyr` gated its Linux-x86
block on `CYRIUS_ARCH_X86` alone and its fail-closed 9001+ stub block on
`CYRIUS_TARGET_AGNOS`, assuming the two were mutually exclusive. They are not, so
both emitted and 8 names were defined twice with conflicting values:

| constant | Linux-x86 | agnos stub |
|---|---|---|
| `SYS_SOCKET` | 41 | 9002 |
| `SYS_CONNECT` | 42 | 9003 |
| `SYS_BIND` | 49 | 9004 |
| `SYS_RECVFROM` | 45 | 9005 |
| `SYS_SETSOCKOPT` | 54 | 9006 |
| `SYS_PPOLL` | 271 | 9007 |
| `SYS_STATFS` | 137 | 9009 |
| `SYS_NEWFSTATAT` | 262 | 9010 |

cyrius resolves this as *last definition wins*. The stubs won — but only because
they sit textually lower in the file. **Reordering the two blocks would have
silently substituted real Linux syscall numbers into agnos builds**, which is
exactly what the deliberately-invalid 9001+ band exists to prevent. Runtime
behavior was correct; the invariant protecting it was accidental.

The x86 block is now nested inside `#ifndef CYRIUS_TARGET_AGNOS`, so the two are
genuinely exclusive and correctness no longer depends on ordering.

Verified: the `CYRIUS_TARGET_AGNOS=1` compile of `src/lib.cyr` now emits **zero
warnings of any kind** (was 8 duplicate-symbol + 1 undefined-function). Off agnos
the guard is inert — both the x86_64 and aarch64 `build/yukti` binaries are
**bit-identical** before and after the change.

### Fixed — `sys_umount2` does not exist on agnos at all

`_yk_mount`'s symmetric counterpart, missed by the same sweep. This is not an ABI
mismatch but an outright absence: `sys_umount2` is defined only in
`lib/syscalls_linux_common.cyr`, so an agnos build of `storage.cyr` emitted
`warning: undefined function 'sys_umount2'` and produced a binary with an
unresolved call in the unmount path. 2.3.0's claim that the agnos build was clean
was therefore not quite true.

Routed through **`_yk_umount2`**, which fails closed with `-ENOSYS` on agnos. Note
what it deliberately does *not* do: agnos ships `fn sys_umount(): i64` — a 0-arity
stub returning **0**. Routing there would have re-introduced the exact defect
`_yk_mount` exists to prevent, with `storage_unmount` reading that 0 as success and
returning `Ok(0)` for a filesystem still mounted.

Verified: `CYRIUS_TARGET_AGNOS=1` compile of the full `src/lib.cyr` chain now
reports **zero undefined functions** (was 1).

### Fixed — `cyrius.lock` was frozen three minor series behind the pin

CI failed `cyrius deps --verify` with 5 hash mismatches
(`syscalls_x86_64_agnos`, `fmt`, `chrono`, `fs`, `io`) while the same command
passed locally. Both were true, and the local pass was the bug.

`cyrius deps` does **not** overwrite an existing `./lib/`. The working tree's
`lib/` had been resolved back at cyrius **6.4.67** and never re-resolved, so every
subsequent `deps` run re-locked those same stale hashes — lock and `lib/` drifted
together, in agreement with each other and with nothing else. CI clones without
`lib/` (it is gitignored), resolves fresh stdlib, and correctly rejected the
6.4.67-era hashes the lock still carried.

The stale `lib/` was also masking a real defect: `src/storage.cyr:656` calls
`xrmdir()`, added to the stdlib's `io.cyr` after 6.4.67. Building against the frozen
`lib/` emitted `warning: undefined function 'xrmdir'` and produced a binary with an
unresolved call in the unmount path. A clean re-resolve fixes it — no source change
needed.

- Toolchain pin `6.5.2` → **`6.5.3`** (`cyrius.cyml`), matching the wrapper and
  clearing the `toolchain drift` warning. Note the 6.5.2 and 6.5.3 stdlib trees are
  byte-identical across all 99 files, so the pin bump alone would **not** have fixed
  the verify failure — the lock regeneration is what did.
- `cyrius.lock` regenerated from a clean `rm -rf lib && cyrius deps`. The 5 hashes it
  changed are exactly the 5 CI reported.

### Fixed — CI lint gate failure

`src/syscalls.cyr:68` used box-drawing `─` for a section rule. At 3 bytes per glyph
the line measured **171 bytes**, over the 120-byte lint limit, failing CI's
treat-warnings-as-errors lint gate. It was the only box-drawing rule in the codebase;
now uses the ASCII `# ---` header style every other module uses.

### Fixed — CI comment invited disabling the supply-chain gate

The `--no-lock` flag on CI's `Resolve dependencies` step was documented as a
workaround for a cyrius 6.0.1 lockfile-truncation bug, ending "Drop the flag once
upstream restores the lockfile writer." That bug **is** fixed as of 6.5.3 — so the
comment actively invited removing a flag that is load-bearing for a different reason.

Plain `cyrius deps` rewrites `cyrius.lock` from the resolve it just performed, so the
following `--verify` compares a fresh `lib/` against a lock generated from that same
`lib/` — it cannot fail. Measured on 6.5.3 with one committed hash corrupted:

| CI step | `--verify` result | gate |
|---|---|---|
| `cyrius deps --no-lock` | `38 verified, 1 failed` (exit 1) | catches it |
| `cyrius deps` | `39 verified, 0 failed` (exit 0) | **defeated** |

Comment rewritten in `.github/workflows/ci.yml` and `.github/workflows/release.yml`
to record why the flag stays. No behavior change — both workflows already passed
`--no-lock`.

### Fixed — `scripts/retest-aarch64.sh` could not run on any 6.x toolchain

The prerequisite check hard-required `~/.cyrius/bin/cc5_aarch64`. That binary was
renamed **`cycc_aarch64` in Cyrius 6.0**, so the script hit `exit 2` before doing any
work on every toolchain since. CI already probes both names; the script now uses the
same dual-name check.

### Fixed — `$CYRIUS_VERSION` was empty in CI's aarch64 error message

`CYRIUS_VERSION` is assigned inside the install step's shell, but only `CYRIUS_HOME`
was exported to `$GITHUB_ENV`. Each `run:` block is a separate shell, so the
aarch64-backend-missing error rendered as `aarch64 backend missing from Cyrius
(looked for …)` with no version. Now exported in both workflows.

### Changed

- `CLAUDE.md`, `cyrius.cyml` comments, and `docs/development/cyrius-usage.md`
  updated from the stale `6.4.66` toolchain reference to `6.5.3`.
- Both stdlib module lists in the docs were missing `atomic`, `sync`, and
  `thread_local` — declared in `[deps].stdlib` since 2.2.x as patra 1.12.12's
  transitive requirements, but never added to the prose. Now 18 entries in all
  three places.

### Tests

- **653 → 658 assertions.** New `test_yk_mkdir_creates_directory` pins the POSIX
  side of the `_yk_mkdir` bridge: mode 0755 creates a real directory, and a repeat
  call returns `-EEXIST` rather than succeeding. The agnos branch is not reachable
  from a Linux test run.

### Fixed — the benchmark baseline measured software that no longer exists

`docs/benchmarks/history.csv` held 382 rows, all recorded 2026-03-22/23 against
the **Rust** implementation via criterion. That code was deleted in the April 2026
port. `CLAUDE.md` pointed at the file as the regression baseline, so the project's
"numbers don't lie" gate had nothing behind it — no Cyrius run had ever been
recorded in the four months since the port.

The Rust rows are preserved verbatim as `history-rust-preport.csv`; `history.csv`
restarts from the Cyrius build with a 3-run baseline (138 rows, 46 benchmarks
each). New `docs/benchmarks/README.md` explains the split and warns against
charting the two together.

Regenerating it surfaced a second defect in `scripts/bench-history.sh`. Its parser
matched `([0-9]+)ns`, so it silently dropped every benchmark reporting 1µs or
more — **the 11 slowest, which are exactly the ones worth tracking**. Two sitting
near the 1µs boundary (`device_queries/query_permissions`,
`optical/detect_disc_type_unknown`) crossed it run-to-run and so appeared and
vanished from the history depending on noise. The name class also excluded digits.
The parser now normalises ns/µs/ms/s to nanoseconds and captures all 46 (verified:
`storage/find_mount_in_miss` at 5.993µs records as 5994 ns).

### Fixed — `scripts/version-bump.sh` aborted on every run

A Rust-era leftover: under `set -euo pipefail` it wrote VERSION, then ran `sed -i`
against a `Cargo.toml` deleted at the port, aborting before its success message.
`cyrius.cyml` resolves `version` from the VERSION file, so writing VERSION was
always the entire job — the Cargo.toml step is removed rather than replaced.

### Documentation — repo-wide staleness sweep

Nine files still described the pre-port Rust implementation or 1.x-era counts. All
now match the tree at 2.3.1 (658 assertions, 3 fuzz targets, 46 benchmarks,
~424 KB binary, 10 DeviceClass variants, 16 domain modules, toolchain 6.5.3,
sakshi 2.4.6 / patra 1.12.12):

- **`SECURITY.md`** — the published security policy still listed `0.22.x` as the
  only supported line, so under its own terms the shipping release was
  unsupported. It also documented libc syscalls, `Arc<dyn EventListener>`,
  `unsafe` blocks and `tracing` — none of which exist, and the libc claim was the
  direct negation of `src/storage.cyr`. Rewritten for the Cyrius implementation.
- **`README.md`** — advertised a 152 KB binary (the port-day figure), Cyrius
  5.7.48, 485 assertions and 8 device classes; the features table and
  architecture diagram both omitted five shipped modules. The Rust-vs-Cyrius
  comparison is now explicitly labelled a frozen port-day snapshot rather than
  left to read as current.
- **`CONTRIBUTING.md`** — required "Cyrius 5.4.6+", on which this repo cannot
  build, and set a 531-assertion floor that would have accepted a 120-assertion
  regression.
- **`docs/guides/testing.md`**, **`docs/architecture/overview.md`**,
  **`docs/development/threat-model.md`**, **`docs/development/cyrius-usage.md`**,
  **`CLAUDE.md`** — stale counts, missing modules, and `poll` where the code has
  used `ppoll` since 2.1.4. `overview.md` also attributed `DeviceClass` and the
  `DeviceInfo` layout to `device.cyr`; both live in `core.cyr`.

Two further items found during the sweep:

- **README's Quick Start would not compile.** It opened with
  `include "yukti/lib.cyr"` — a path matching neither convention. The toolchain
  ships the bundle as `lib/yukti.cyr` (same shape as `lib/sakshi.cyr`,
  `lib/patra.cyr`), which is what a consumer actually writes. Anyone copying the
  example hit an unresolved include.
- **The threat model overstated its own mitigation.** It claimed "every
  `syscall(SYS_*, …)` has its return checked at the call site". 41 statement-position
  calls in `src/` discard theirs. Most are deliberate and harmless (`sys_close` ×26,
  stdout/stderr writes, `_yk_mkdir` where `EEXIST` is the expected case), but three
  file-descriptor writes — `udev_rules.cyr:147-148` and `storage.cyr:773` — silently
  ignore a short write. Now documented accurately, with the three gaps tracked for
  2.3.2 rather than papered over. A threat model that overstates coverage is worse
  than one that admits a gap.

Also corrected two source comments that had drifted: `error.cyr` described "15
variants matching Rust YuktiError" (16 variants, and no Rust type to match), and
`syscalls.cyr` claimed the aarch64 stdlib defines `SYS_NEWFSTATAT = 79` — it
defines 262 deliberately, relying on cyrius's `ESYSXLAT` 262→79 renumber.

### Changed — roadmap

- **2.3.2 scheduled: raw syscall review and cleanup.** 2.1.4 migrated all 33
  arch-divergent raw syscalls in `src/` and stopped at that boundary; 40 live
  sites remain in tests, fuzz harnesses, benchmarks and `programs/`, all
  hardcoding x86_64 numbers. Two of them falsify a gate: `core_smoke.cyr`'s abort
  path is `syscall(60, 1)` and `fuzz_partition_table.fcyr` writes its fixture with
  raw open/write/close, so on aarch64 neither can report failure — and
  `scripts/retest-aarch64.sh` judges purely on exit code.
- Security hardening renumbered **2.3.0 → 2.4.0** (the original 2.3.0 slot was
  consumed by the agnos ABI work); device-shape extensions **2.4.0 → 2.5.0**.
- The held aarch64 retest now names the 6.5.3 toolchain and records that it must
  be sequenced *after* 2.3.2, since a retest today would pass regardless of what
  the hardware did.
- Toolchain-integration items re-verified present under 6.5.3 rather than left
  described as pending a 5.7.x upgrade.

## [2.3.0] — 2026-07-29

**yukti has never worked on the agnos target — six syscall ABI mismatches, one of
them fabricating success.** Every one of these predates this release; cyrius 6.5.1
escalated an argument-count mismatch from a *warning* to an error, and the six fell
out of the first agnos build after that. `include "lib/yukti.cyr"` under
`CYRIUS_TARGET_AGNOS=1` previously emitted six errors and no binary.

### Fixed — `sys_mount` reported success for a mount that never happened

agnos's wrapper is a **0-parameter no-op stub** that returns 0:

```cyrius
# lib/syscalls_x86_64_agnos.cyr
fn sys_mount(): i64 { return syscall(SYS_MOUNT); }
```

yukti called it with five arguments at three sites (`storage.cyr` ×2,
`network.cyr` ×1). All five were discarded, 0 came back, and `storage.cyr` read that
as success — returning `Ok(mount_result_new(...))` for a filesystem that was never
mounted, so every caller downstream believed it had a mount. That is the worst
available failure mode, and it was reachable on agnos with no diagnostic.

All three sites now route through **`_yk_mount`** (`src/syscalls.cyr`), which passes
through to the kernel on POSIX and **fails closed with `-ENOSYS` on agnos**. This
matches the stated philosophy of the `9001+` stub-number block directly above it:
the Linux-only enumerator modules (optical / storage / network / device) exist on
agnos so they **compile**, never so they run, and an accidental call must fail rather
than alias something real. Callers already treat a negative return as an errno, so
`map_errno_to_err` surfaces a genuine failure with no call-site changes.

**Deliberately NOT "fixed" by giving agnos a real 5-argument `sys_mount`** — that is
an agnos-side kernel ABI commitment and not yukti's to make. If agnos gains real
mount support, delete the one `#ifdef` branch in `_yk_mount`; nothing else changes.

### Fixed — three length-carrying wrappers called with the Linux shape

agnos's raw `sys_*` wrappers take explicit `(ptr, len)` pairs because its kernel does
not walk NUL-terminated strings at the syscall boundary. These three were called with
the bare-pointer POSIX shape, so the length argument bound to garbage:

| site | was | now |
|---|---|---|
| `src/device.cyr` | `sys_stat(path, &buf)` | `xstat(path, &buf)` |
| `src/udev_rules.cyr` | `sys_unlink(str_cstr(path))` | `xunlink(str_cstr(path))` |
| `src/storage.cyr` | `sys_rmdir(mount_point_cstr)` | `xrmdir(mount_point_cstr)` |

All three now use the portable `lib/io.cyr` bridges, which carry the agnos length
branch. **`xrmdir` did not previously exist** — it was added to cyrius's `lib/io.cyr`
for this release (cyrius 6.5.2), mirroring `xunlink`; a consumer should never
hand-roll an ABI bridge the stdlib is supposed to own.

### Verification

`src/lib.cyr` builds clean on **both** Linux and `CYRIUS_TARGET_AGNOS=1` (was: OK /
6 errors). `tests/tcyr/yukti.tcyr` **653 passed, 0 failed** — unchanged, as expected:
every fix is either an agnos-only branch or a same-semantics swap to a portable
wrapper on the Linux path.

### Changed

- **Minor, not patch.** No API is added or removed and no Linux behaviour changes,
  but agnos behaviour does change: three mount entry points now return a real error
  where they previously returned a fabricated `Ok`. A consumer on agnos that was
  (incorrectly) relying on that success will now see the failure.
- Toolchain pin → cyrius **6.5.2** (the release that ships `xrmdir`).

## [2.2.10] — 2026-07-17

**Toolchain + dependency refresh — no yukti source change.** cyrius pin
`6.4.26` → `6.4.66`, sakshi `2.2.5` → `2.4.6`, patra `1.12.7` → `1.12.12`. The
device-abstraction surface is untouched; every gate (build, lint, fmt, vet, 653
tests, 3 fuzz harnesses, both dist bundles, `core_smoke`) is green on the new
stack.

### Changed

- **cyrius pin `6.4.26` → `6.4.66`.** The installed wrapper had already drifted
  to 6.4.66 while the manifest still pinned 6.4.26 — every build printed a
  `toolchain drift` warning. The pin now matches the toolchain and the warning
  is cleared.
- **sakshi `2.2.5` → `2.4.6`.** Additive for yukti's usage: yukti calls only the
  stable `sakshi_info` / `sakshi_warn` / `sakshi_span_enter` / `sakshi_span_exit`
  surface, none of which changed across the 2.3.x/2.4.x line. The span between
  versions is new-target / agnos-portability / toolchain-pin work
  (`SK_OUT_ATOMIC_RING` lock-free ring in 2.3.0, 128-bit W3C trace-id in 2.4.4,
  agnos `_sk_open` / clock fixes, pin catch-up to 6.4.49 in 2.4.6) — yukti
  exercises none of it.
- **patra `1.12.7` → `1.12.12`.** yukti calls only the stable `patra_open` /
  `patra_exec` / `patra_query` / `patra_result_*` surface (unchanged). The
  headline change is 1.12.12's migration of patra's five thread-local slots off
  hardcoded indices onto cyrius's slot allocator (`thread_local_alloc`), which
  **requires cyrius ≥ 6.4.65** — satisfied by the 6.4.66 pin above. 1.12.10 also
  added standard `''` SQL-string escaping + `patra_quote_str` (device_db builds
  its SQL via prepared-statement binds, so it was never exposed to the escaping
  bug, but the fix is inherited for free).
- **`cyrius.lock` re-resolved** under the new pin (39 deps, 2 commit-pinned):
  sakshi → `bfc127f` (2.4.6), patra → `f67aef0` (1.12.12), plus the stdlib
  leaf hashes re-stamped from the 6.4.66 stdlib snapshot.
- **`[deps.patra]` comment refreshed** in `cyrius.cyml` to record the new
  `thread_local_alloc` / cyrius ≥ 6.4.65 requirement.

### Notes

- **A pin bump needs a clean stdlib re-resolve, not just `cyrius deps`.** Bumping
  the pin and re-running `cyrius deps` refreshed only the two git deps — the
  cached stdlib modules in `lib/` were left at their 6.4.26-era snapshot, so
  `lib/thread_local.cyr` still lacked `thread_local_alloc` and the build warned
  `undefined function 'thread_local_alloc'` (patra 1.12.12's new call site). A
  clean re-resolve (`rm -rf lib build && cyrius deps`, closeout gate #9) pulled
  the 6.4.66 stdlib and cleared it. Worth remembering for the next toolchain bump.

## [2.2.9] — 2026-07-08

### Fixed

- **`udev.cyr` `src_len[1]` → `src_len[4]`.** The `recvfrom` `socklen_t` out-param was
  declared as a 1-element local (`var src_len[1]`). `var x[N]` reserves N bytes rounded to
  8, so the 4-byte write fits — benign — but it is the under-declared-slot idiom the
  repo-wide v6.3.18 sweep removed everywhere else. Now `src_len[4]`, stating the 4-byte
  socklen intent. No behavior change.

## [2.2.8] — 2026-07-04

**AGNOS target support — yukti's audio path now builds + runs on agnos.** The
motivation: vani's full `vani_*` API (multi-device routing) bottoms out in
`yukti_audio_*`, so vani couldn't build `--agnos` until yukti did. Now it does
— proven end-to-end (`vani_open_playback` → `yukti_audio_devices` → the sovereign
HDA output, QEMU-validated via play_tone, RMS/PEAK non-silent).

### Added

- **`#ifdef CYRIUS_TARGET_AGNOS` branch in `yukti_audio_devices()`** (`src/audio.cyr`).
  agnos has no `/dev/snd`, `/proc/asound`, or `/sys/class/sound` to walk, so the
  agnos branch reports a single fixed playback endpoint (card 0, device 0) — the
  one sovereign HDA output the kernel driver routes by jack-detect. Self-contained:
  it does NOT call the Linux `/proc`+sysfs helpers (`_audio_load_drivers` /
  `_audio_compute_hw_id`), so it pulls in no `udev`/`gpu` module code on agnos.
- **agnos stub constants for the Linux-only syscalls** (`src/syscalls.cyr`, gated
  `#ifdef CYRIUS_TARGET_AGNOS`): `SYS_IOCTL` / `SYS_SOCKET` / `SYS_CONNECT` /
  `SYS_BIND` / `SYS_RECVFROM` / `SYS_SETSOCKOPT` / `SYS_PPOLL` / `SYS_POLL` /
  `SYS_STATFS` / `SYS_NEWFSTATAT` — none of which agnos defines. They exist ONLY
  so the Linux-only enumerator modules (optical/storage/network/device) COMPILE
  on agnos; those code paths are never reached (vani drives only the audio path).
  High, deliberately-invalid stub numbers so an accidental call fails closed
  rather than aliasing a real low-numbered agnos syscall (Linux `ioctl`=16 ==
  agnos `kill`).

### Changed

- **cyrius pin `6.2.1` → `6.4.2`** — for the `target =` conditional-dep feature
  (cyrius v6.3.1+). The 6.4.x toolchain also enforces a **strict transitive-dep
  check**, so patra's stdlib requirements must now be named explicitly (below).
- **Added `atomic` / `sync` / `thread_local` to `[deps].stdlib`** — these are
  patra 1.12.7's transitive stdlib requirements (previously tolerated implicitly
  under the older pin). All three have agnos branches, so they are target-safe.
- **`[deps.patra]` marked `target = "linux"`** (tag stays `1.12.7` — no downgrade).
  patra — the SQLite-analog backing `device_db` — is Linux-only: agnos has no
  persistent device-history store. `target = "linux"` drops patra from the agnos
  build entirely.
- **`device_db.cyr` gated `#ifndef CYRIUS_TARGET_AGNOS`** (whole module) and the
  `lib/patra.cyr` include in `lib.cyr` likewise. device_db is a pure leaf (nothing
  else in yukti calls it), so excluding it on agnos is free; it still builds
  normally on Linux (patra materializes there).

### Notes

- Only the `yukti_audio_*` path is exercised on agnos; the Linux device
  enumerators (PCI/storage/optical/network/udev) compile (via the stub constants)
  but are never invoked there. A residual `sys_umount2` arity warning remains in a
  dead storage path — harmless (agnos never mounts).

## [2.2.7] — 2026-06-25

**Namespace all error codes `ERR_*` → `YUKTI_ERR_*` (BREAKING).** yukti's
`YuktiErrorKind` enum (`src/error.cyr`) defined bare `ERR_*` names — notably
`ERR_IO = 14` and `ERR_PERMISSION_DENIED = 6` — that collide with other
stdlibs' error enums under cyrius's flat symbol namespace (e.g. sigil
`ERR_IO = 6` / `ERR_PERMISSION_DENIED`; the cyrius `CHKDUPVAL` guardrail warns
on the conflicting-value duplicate). All 16 yukti error constants are renamed
to the `YUKTI_ERR_*` prefix so yukti owns its namespace. No compat aliases —
the bare names are dropped (an alias would re-introduce the colliding name).
Enum **values are unchanged**; only the identifiers move. Resolves cyrius
issue `2026-06-14-stdlib-constant-value-collisions` (yukti half). All tests
pass (653/653).

### Changed (BREAKING)
- `YuktiErrorKind`: all 16 `ERR_*` (`ERR_DEVICE_NOT_FOUND` … `ERR_IO` …
  `ERR_PARSE`) → `YUKTI_ERR_*`. Consumers referencing yukti's bare `ERR_*`
  must update to `YUKTI_ERR_*`.

## [2.2.6] — 2026-06-17

### Fixed

- **Cross-platform wall-clock timestamps.** The CLOCK_REALTIME timestamps in
  `src/event.cyr` and `src/device_db.cyr` (3 sites) called
  `syscall(SYS_CLOCK_GETTIME, 0, &ts)` with a **`var`** syscall number. A `var`
  does not const-fold, so on macOS/Windows the toolchain's `syscall(228)` reroute
  (to `_clock_gettime_nsec_np` / `GetSystemTimeAsFileTime`) never fired and a raw
  bad syscall resulted (returned garbage/-9); the sites also read `&ts`, which the
  Darwin/Windows clock paths don't fill. Both now delegate to stdlib
  `chrono.clock_epoch_secs()`, which is correct on every target. Linux was
  unaffected (svc 228 there genuinely is `clock_gettime`). Surfaced by cyrius
  issue `2026-06-16-var-syscall-number-defeats-macho-pe-reroute`.
- Removed the now-dead `SYS_CLOCK_GETTIME` from `src/syscalls.cyr` (both arches) —
  timestamps no longer hand-roll the clock syscall, so no `var` clock number
  remains to misuse. Socket/statfs shims unchanged.

## [2.2.5] — 2026-06-12

### Changed

- **cyrius pin `6.0.1` → `6.2.1`** (ecosystem-wide stdlib pin sweep onto the
  current toolchain). No source changes — yukti's `[deps]` carries no carved-out
  modules and its external deps (sakshi, patra) are unaffected. Verified green on
  6.2.1: `cyrius deps` resolves cleanly, full `.tcyr` suite 653/653, bench 1/1,
  `dist/yukti.cyr` + `dist/yukti-core.cyr` regenerated via `cyrius distlib`.

## [2.2.4] — 2026-05-21

### Changed

- `cyrius` pin bumped 5.11.4 → 6.0.1.
- `[deps.sakshi].tag` bumped 2.2.3 → 2.2.5 (latest);
  `[deps.patra].tag` bumped 1.9.3 → 1.9.5 (latest).

### Removed

- **`sys_stat` shim in `src/syscalls.cyr`**. Cyrius 6.0.1's stdlib now
  exposes `sys_stat(path, buf)` on x86_64 as well as aarch64, so the
  yukti-side x86 fill-in is redundant and was triggering a duplicate-fn
  warning. Comment block and `#ifdef CYRIUS_ARCH_X86` shim removed; arch
  enum blocks retained.

### Verified

- `cyrius test`: **653 / 653** asserts pass against cyrius 6.0.1 with
  sakshi 2.2.5 + patra 1.9.5 resolved.
- `cyrius lint src/main.cyr` + `programs/core_smoke.cyr`: 0 warnings.
- `cyrius fmt --check`: clean across `src/`, `programs/`, `tests/`,
  `fuzz/` (per-file invocation; 6.0.1 fmt is positional-file-then-flag).
- `cyrius vet src/main.cyr`: 1 dep, 0 untrusted, 0 missing.
- `programs/core_smoke.cyr`: kernel-safe subset linked clean (exit 0).
- `dist/yukti.cyr` regenerated at 6089 lines; `dist/yukti-core.cyr` at
  458 lines. Both tagged v2.2.4; kernel-safe bundle has zero `alloc` /
  `sys_*` / `syscall` references.

### Notes

- Cyrius 6.0.1's `cyrius deps` writes an empty `cyrius.lock` (regression
  vs. 5.11.4 — resolves correctly but logs `0 deps locked`). `cyrius.lock`
  for this release was hand-written with `sha256sum lib/{sakshi,patra}.cyr`
  and `cyrius deps --verify` confirms `2 verified, 0 failed`. CI's
  `Resolve dependencies` step now uses `cyrius deps --no-lock` to skip
  the broken writer and preserve the committed lockfile into the verify
  step. Drop the flag once upstream restores auto-lock writes.

## [2.2.3] — 2026-05-11

### Changed

- **Stdlib annotation pass**: every public fn in `src/*.cyr`
  carries a `: i64` return-type annotation. One multi-line fn
  (`_audio_info_new`) hand-fixed. Mechanical pass matching
  cyrius's v5.11.x annotation arc; parse-only, zero runtime
  / codegen change.
- `cyrius` pin bumped 5.8.64 → 5.11.4 — required for `: i64`
  return-type syntax (v5.10.x REAL TYPE SYSTEM).
- `dist/yukti.cyr` regenerated via `cyrius distlib` at v2.2.3
  (6098 lines). Ready for next cyrius-side fold-in slot.

## [2.2.2] — 2026-05-05

### Changed

- `cyrius` pin bumped 5.7.48 → 5.8.64 ahead of the cyrius v5.8.65
  stdlib foldin. Yukti is on the foldin manifest; this patch is
  the prerequisite for cyrius's `[deps].yukti.tag` to point at
  2.2.2 in the foldin slot.
- `[deps.sakshi].tag` bumped 2.0.0 → 2.2.3 (latest);
  `[deps.patra].tag` bumped 1.9.2 → 1.9.3 (latest). Aligns yukti
  with the cyrius-side pin set heading into the foldin.
- `cyrius fmt` pass applied across `src/`, `programs/`, `tests/`,
  `fuzz/` to clear pre-existing fmt drift carried since the prior
  cyrius-fmt-update.

### Verified

- `cyrius test`: **653 / 653** asserts pass against cyrius 5.8.64
  with sakshi 2.2.3 + patra 1.9.3 resolved.
- `cyrius fmt --check`: clean across all source.
- `dist/yukti.cyr` rebuilt at 6098 lines.

## [2.2.1] — 2026-04-30

Audio domain follow-on. Wires the 2.2.0 audio enumerator into
yukti's hotplug pipeline (so a USB DAC plug-in surfaces as a
`DeviceEvent` the same way a USB drive does) and adds the
`audio_devices` table to `device_db` so re-plugging the same
DAC carries history forward. Both items were intentionally
deferred from 2.2.0 — vani's `vani_open_yukti(desc, direction)`
adapter calls `yukti_audio_devices()` on demand and never needed
either, but the file-manager / aethersafha / jalwa consumer flow
does.

### Added

- **`SUBSYSTEM=sound` classification in `src/udev.cyr`**
  (`classify_device` line 109+). Sound subsystem events are
  filtered to the `pcmC*D*` substring on `DEVPATH` — control
  nodes / sequencer / timer share the subsystem but aren't PCM
  endpoints, and downstream hotplug consumers shouldn't see
  them. The substring filter is the cheap form of the strict
  filename grammar in `src/audio.cyr`'s `_audio_parse_pcm_name`
  used by the enumerator. PCM devices classify as `DC_AUDIO`;
  everything else falls through to `DC_UNKNOWN`.
- **`audio_devices` table in `src/device_db.cyr`**:
  `(hw_id STR, friendly_name STR, driver STR, direction INT,
  card INT, device INT, first_seen INT, last_seen INT)`. Schema
  mirrors the existing `devices` table shape; keyed by
  `hw_id` so the PCI-BDF / USB-VID:PID:SERIAL anchors from the
  audio enumerator carry forward across reboots and ALSA
  reorderings.
- **Audio device_db public API** (4 functions, all `pub`):
  - `device_db_record_audio_seen(audio_info)` — UPSERT by
    `hw_id`. First call inserts with `first_seen = last_seen
    = now`; subsequent calls bump `last_seen` and refresh
    `friendly_name` / `driver` / `card` / `device` fields. The
    most recently observed display name wins (e.g. when a
    kernel firmware update renames a card).
  - `device_db_audio_count()` — total rows; convenient for
    "how many audio devices have I ever seen" diagnostics.
  - `device_db_audio_known(hw_id)` — 1 if seen before, 0
    otherwise. Cheap probe for "is this a new DAC?".
  - `device_db_audio_last_seen(hw_id)` — unix epoch of the
    most recent record, or 0 if never seen. Powers
    "show me devices I haven't plugged in for a while" UIs.

- **14 new test assertions** in `tests/tcyr/yukti.tcyr`
  covering: 5 classify-sound paths (pcm playback / capture
  → `DC_AUDIO`; control / sequencer / timer → `DC_UNKNOWN`),
  5 audio_db paths (open creates table, record_seen inserts,
  re-plug UPSERTs without duplicating, known-lookup on
  recorded vs unrecorded hw_ids, last_seen returns
  positive epoch). Total: 639 → 653.

### Verified

- Build clean on 5.7.48, lint 0 warnings, fmt 0 drift across
  every CI-scanned file, 653/653 tests, 3/3 fuzz, bench,
  `core_smoke` PASS, kernel-safe invariant holds (zero
  `alloc`/`sys_*`/`syscall` references in
  `dist/yukti-core.cyr`).
- aarch64 cross-build emits valid ARM ELFs for all 5 CI
  targets.
- Both dist profiles regenerate clean (`yukti.cyr` 6098
  lines, `yukti-core.cyr` 458 lines, both v2.2.1). Lockfile
  unchanged (sakshi 2.0.0, patra 1.9.2).

## [2.2.0] — 2026-04-30

Audio device discovery — unblocks vani 0.3.x. New `src/audio.cyr`
enumerates ALSA PCM devices (playback + capture) and surfaces the
typed descriptor adapter API that vani's `vani_open_yukti(desc,
direction)` consumes. After this lands, vani's roadmap items #8
(typed yukti audio descriptor adapter) and #9 (multi-device
routing — onboard / USB / HDMI) can fill in and ship 1.0.0.

Domain split: yukti reports presence + identity; vani opens the
kernel handle and asks via `SNDRV_PCM_IOCTL_HW_REFINE` what the
device actually supports. Capability queries deliberately stay
out of yukti — see vani's `audio_query_caps` (v0.2.0).

### Added

- **`src/audio.cyr`** — new ~430-line module mirroring
  `src/gpu.cyr`'s shape (sysfs/procfs enumeration, named offset
  constants, named struct accessors). Surfaces:
  - **Direction constants**: `YUKTI_AUDIO_PLAYBACK = 0`,
    `YUKTI_AUDIO_CAPTURE = 1` — bit-for-bit match with vani's
    `VaniDirection` so the adapter is a copy, not a translation.
  - **`AudioDeviceInfo` struct** (72 bytes): `card`, `device`,
    `subdevice`, `direction`, `name`, `driver`, `hw_id`,
    `dev_path`, `sys_path`. All fields i64 or Str — matches
    yukti's flat-pointer convention.
  - **Top-level enumerator**: `yukti_audio_devices()` walks
    `/dev/snd/pcmC{N}D{M}{p|c}`, cross-references
    `/proc/asound/cards` for driver name and
    `/proc/asound/card{N}/pcm{D}{p|c}/info` for friendly name.
  - **Filters**: `yukti_audio_devices_for_direction(dir)`,
    `yukti_audio_devices_for_card(card)`,
    `yukti_audio_count()`.
  - **Vani descriptor adapter API** — typed accessors that
    vani 0.3.x reads against an `AudioDeviceInfo*`:
    `yukti_audio_card(d)`, `_device`, `_subdevice`, `_direction`,
    `_name`, `_driver`, `_hw_id`, `_dev_path`, `_sys_path`.

  **`hw_id` construction** (anchors NEVER on the ALSA card index
  — adding a PCIe sound card reorders cards and would break
  device_db history):
  - **PCI** (built-in HDA, discrete sound, GPU HDMI): PCI BDF
    from card{N}/device/uevent's `PCI_SLOT_NAME` —
    `pci:0000:04:00.1:dev3:p`. Stable across reboots and ALSA
    reorderings.
  - **USB** (USB DAC, USB headset): `usb:VID:PID:SERIAL:dev{M}:{p|c}`
    using card{N}/device/uevent's PRODUCT triple plus
    card{N}/device/../serial when available.
  - **Fallback**: `card{N}_dev{M}_{p|c}` for loopback /
    bluetooth / virtual sources where neither PCI nor USB
    metadata exposes a stable identifier. Documented as
    "transient" in the module header — consumers should treat
    these as non-persistent.

- **`DC_AUDIO = 9`** appended to `DeviceClass` enum
  (`src/core.cyr:25`) for the udev classifier path. Placed
  AFTER `DC_UNKNOWN = 8` to preserve the AGNOS-pinned numeric
  value of the unknown sentinel — new variants always go at
  the tail; never inserted in the middle.

- **45 new test assertions** in `tests/tcyr/yukti.tcyr`
  covering `_audio_parse_pcm_name` (valid / multi-digit /
  capture / 7 invalid-input cases), bit-pack/unpack roundtrip,
  and AudioDeviceInfo accessor contracts. Total: 594 → 639.

### Fixed

- **`_parse_uevent_key` in `src/gpu.cyr`** silently returned
  the entire uevent text from the matched key onward instead
  of just the value. The inner line-end loop set
  `line_end = text_len` as a "break" sentinel and the
  post-loop fixup never fired (`line_end == text_len`, not
  `>`), so `vlen = line_end - vstart` captured everything
  through end-of-buffer. `gpu_info_driver` returning
  `"amdgpu\nPCI_CLASS=...\nPCI_ID=...\nPCI_SLOT_NAME=..."`
  instead of `"amdgpu"` was the symptom. Bug pre-dated
  2.1.x — surfaced when 2.2.0's audio module re-used the
  helper and got the same garbage. Replaced the negative-index
  break sentinel with the standard `done`-flag pattern
  (CLAUDE.md: "`break` in `var`-heavy loops unreliable —
  use flag + `continue`"). gpu.cyr's `gpu_info_driver` /
  `gpu_info_pci_slot` now return clean values
  (`amdgpu` / `0000:04:00.0`).

### Verified — live hardware (this build host)

- **3 ALSA cards × 8 PCM endpoints** detected end-to-end:
  card 0 HDMI 0/1/2/3 (playback × 4), card 1 ALC897 Analog
  (playback + 2 × capture), card 2 acp (capture × 1). All
  PCI hw_ids resolved correctly to BDF identifiers; acp falls
  back to `card2_dev0_c` because its uevent doesn't expose
  PCI_SLOT_NAME (expected — it's an AMD audio coprocessor
  with a different probe path).
- All gates green: build clean, lint 0 warnings, fmt 0 drift,
  639/639 tests, 3/3 fuzz, bench, core_smoke, dist regen
  (yukti.cyr 5925 lines, yukti-core.cyr 458 lines), kernel-safe
  invariant holds, aarch64 cross-build emits valid ARM ELFs
  for all 5 CI targets.

### Held — for 2.2.1+

The roadmap's audio-domain section listed two stretch items
that aren't blocking the vani consumer contract — vani 0.3.x
calls `yukti_audio_devices()` on demand, so it doesn't need
either before shipping:

- **udev hotplug subscription for `SUBSYSTEM=sound`** with a
  `pcmC*D*[pc]` DEVPATH filter (the control / sequencer /
  timer event noise has to be filtered out). Will land in
  2.2.1 alongside the file-manager / aethersafha consumer
  flow.
- **`device_db` persistence keyed by `hw_id`** — first-seen /
  last-seen / friendly-name table mirroring the existing
  `devices` table shape. Same 2.2.1 timing.

Both threads tracked in `docs/development/roadmap.md`.

## [2.1.4] — 2026-04-30

aarch64 runtime correctness — closes the second held-aarch64
thread (raw-number arch-divergent syscalls) flagged in 2.1.3.
2.1.3 made cross-builds *compile* clean; 2.1.4 makes them
*run* the right syscalls. The remaining held aarch64 work is
the original 5.4.6 SIGILL retest on real Cortex-A72 — that's
hardware-bound, not a code change. No yukti API changes. No
behavioural shift on x86_64 (every migration is pass-through:
either to a stdlib wrapper that resolves to the same syscall
on x86, or to an arch-conditional `SYS_*` constant whose
x86 value matches the hardcoded number it replaces).

### Changed

- **Raw-number `syscall(N, …)` calls migrated — 33 sites
  across 9 modules.** Pre-2.1.4 yukti src/ had hardcoded
  x86_64 syscall numbers throughout — the aarch64 binary
  built and linked but would invoke the *wrong* syscalls at
  runtime. Two migration paths depending on stdlib coverage:

  - **To stdlib wrappers** (which arch-translate internally):
    - `syscall(0, …)` → `sys_read(…)` — partition.cyr × 2,
      storage.cyr.
    - `syscall(1, …)` → `sys_write(…)` — main.cyr × 6,
      udev_rules.cyr × 2, storage.cyr.
    - `syscall(2, …)` → `sys_open(…)` — storage.cyr (the
      `/proc/mounts` reader; was missed in 2.1.3 because it
      used the literal `2` rather than the `SYS_OPEN`
      symbol).
    - `syscall(4, …)` → `sys_stat(…)` — device.cyr.
      Stdlib only ships `sys_stat` for aarch64; x86 gap
      filled with a yukti-local shim in `src/syscalls.cyr`
      (`fn sys_stat(path, buf) { return syscall(SYS_STAT,
      path, buf); }` under `#ifdef CYRIUS_ARCH_X86`). On
      aarch64 the stdlib's `sys_stat` (which routes through
      `SYS_NEWFSTATAT(AT_FDCWD, …)`) takes over.
    - `syscall(60, code)` → `sys_exit(code)` — main.cyr × 2.
    - `syscall(83, …)` → `sys_mkdir(…)` — network.cyr,
      storage.cyr (uses `SYS_MKDIRAT(AT_FDCWD, …)` on
      aarch64).
    - `syscall(84, …)` → `sys_rmdir(…)` — storage.cyr (uses
      `SYS_UNLINKAT(AT_FDCWD, AT_REMOVEDIR)` on aarch64).
    - `syscall(165, …)` → `sys_mount(…)` — network.cyr,
      storage.cyr × 2.
    - `syscall(166, …)` → `sys_umount2(…)` — storage.cyr.

  - **To stdlib `SYS_*` constants** (arch-correct values
    resolve at compile time):
    - `syscall(8, …)` → `syscall(SYS_LSEEK, …)` —
      partition.cyr × 2 (LSEEK has no wrapper in stdlib;
      arch-divergent number — x86=8, aarch64=62 — but the
      stdlib's enum resolves correctly per arch).

- **Arch-conditional `SYS_*` constants for stdlib-uncovered
  syscalls** — new file `src/syscalls.cyr` (added to
  `[lib] modules` and `src/lib.cyr` include chain just before
  `src/error.cyr`). Defines a single `enum YkSyscalls` block
  per arch under `#ifdef CYRIUS_ARCH_{X86,AARCH64}`,
  centralising what's currently a stdlib gap:
  - `SYS_SOCKET` (41 / 198), `SYS_CONNECT` (42 / 203),
    `SYS_BIND` (49 / 200), `SYS_RECVFROM` (45 / 207),
    `SYS_SETSOCKOPT` (54 / 208) — for udev netlink monitor +
    network probe.
  - `SYS_PPOLL` (271 / 73 — aarch64 has it in stdlib;
    x86 doesn't, so we add it x86-side only).
  - `SYS_STATFS` (137 / 43), `SYS_NEWFSTATAT` (262 / 79 —
    aarch64 has it in stdlib; x86 only), `SYS_CLOCK_GETTIME`
    (228 / 113) — for filesystem usage, mount-symlink TOCTOU
    guard, and event timestamping.
  - Plus the x86-side `sys_stat` shim noted above.

  Centralisation prevents the 2.1.3-era pattern where each
  src/ file had its own local `enum` shadow with hardcoded
  x86 numbers (silently wrong on aarch64). Will fold into
  the upstream cyrius stdlib whenever those constants get
  promoted; tracked alongside the held-aarch64 issue.

- **udev netlink monitor: `poll(2)` → `ppoll(2)`** in
  `udev_monitor_poll` (`src/udev.cyr:647-660`). Linux
  aarch64's syscall table has no `SYS_POLL` — the kernel
  exposes only `ppoll`. ppoll takes a `timespec*` (not int
  ms) and an extra `(sigmask, sigsetsize)` pair, so the call
  site now constructs a stack-allocated 16-byte timespec
  from `timeout_ms` (`tv_sec = ms / 1000; tv_nsec = (ms %
  1000) * 1_000_000`) and passes `sigmask = NULL,
  sigsetsize = 8` for "no signal mask change". x86_64 also
  has `ppoll` (271), so we drive both arches uniformly
  through it — no arch-conditional dispatch in the call site.

- **Local arch-divergent `enum NlConst` cleanup**
  (`src/udev.cyr:589-601`) — dropped `SYS_SOCKET = 41`,
  `SYS_BIND = 49`, `SYS_SETSOCKOPT = 54`, `SYS_POLL = 7`,
  `SYS_RECVFROM = 45` from the netlink constants enum. The
  socket-family numbers now resolve through
  `src/syscalls.cyr`; `SYS_POLL` is gone entirely (replaced
  by `SYS_PPOLL`). The enum keeps the truly-arch-stable
  socket constants (`AF_NETLINK`, `SOCK_DGRAM`,
  `SOCK_CLOEXEC`, `NETLINK_KOBJECT_UEVENT`, `SOL_SOCKET`,
  `SO_RCVBUF`, `RECV_BUF_SIZE`).

### Verified

- Build clean on 5.7.48: `OK`, only the expected `dead:
  sakshi_error` import-unused report.
- `cyrius lint` 0 warnings, `cyrfmt --check` 0 drift across
  every `src/*.cyr`, `programs/*.cyr`, `tests/tcyr/*.tcyr`,
  `tests/bcyr/*.bcyr`, `fuzz/*.fcyr`.
- 594/594 unit tests, 3/3 fuzz harnesses (uevent, mount
  table, partition table), bench suite running cleanly,
  `core_smoke` PASS, kernel-safe invariant holds (zero
  `alloc`/`sys_*`/`syscall` references in
  `dist/yukti-core.cyr`).
- aarch64 cross-build: all 5 CI targets emit valid ARM ELFs
  (`yukti`, `core_smoke`, three fuzz harnesses). Remaining
  `syscall arity mismatch` warnings are entirely inside
  stdlib `lib/syscalls_*.cyr` wrappers and patra dep —
  yukti src/ is now clean of direct-syscall arity issues.
- Both dist profiles regenerate clean (`yukti.cyr` 5417
  lines, `yukti-core.cyr` 451 lines, both v2.1.4). Lockfile
  unchanged (sakshi 2.0.0, patra 1.9.2).

### Held

- **Runtime SIGILL retest on real Cortex-A72** (the original
  5.4.6 codegen bug, still untested against any of
  5.5.x → 5.7.x's aarch64 backend fixes). Unchanged from
  2.1.3 — hardware-bound, not a code change. Tracked in
  `docs/development/issues/2026-04-19-cc5-aarch64-repro.md`.

## [2.1.3] — 2026-04-30

Modernization sweep + aarch64 portability + roadmap docs.
Toolchain pin steps from Cyrius 5.5.11 to 5.7.48 with the
project's standard closeout-pass discipline. Replaces the
intended-but-skipped 2.1.2 (CI gated on aarch64 cross-build,
which surfaced 30 raw `SYS_OPEN`/`SYS_CLOSE`/`SYS_UNLINK`
callers in yukti src/ + the patra 1.1.1 dep that hadn't done
the same migration; addressing both was scoped beyond a
docs-only patch, so the in-flight 2.1.2 work rolls forward to
2.1.3 with the aarch64 fix included). Adds the 2.2.0
audio-domain roadmap so the requirements blocking vani 0.3.x
live here rather than only in a sibling repo's notes. No
yukti public-API changes. No behavioural shift on x86_64.
Downstream consumers (jalwa / file manager / aethersafha /
argonaut / AGNOS kernel) build and link unchanged.

### Changed

- **Toolchain pin bumped 5.5.11 → 5.7.48** (`cyrius.cyml`). The
  5.5.x → 5.7.x arc is mostly stdlib expansion (json
  pretty-print/streaming/pointer in v5.7.40-5.7.42, sandhi
  HTTP/TLS folded into the toolchain at v5.7.0, regex engine
  v5.7.18, JSON tagged-tree engine v5.7.20, Landlock +
  getrandom syscall wrappers in v5.7.35) and aarch64 backend
  hardening (f64 basic ops v5.7.30, EB() codebuf cap raised
  v5.7.34). v5.7.48 is the closeout-backstop release for the
  longest minor in cyrius history (49 patches across 35 days).
  Two latent language gotchas surface during the bump — both
  audited, neither requires a yukti code change:
  - `var buf[N]` inside a function is **static data**, not
    stack — consecutive calls share backing memory, so any
    `Str` or pointer aliasing into `buf` dangles on the next
    call. Yukti has six such sites (`device.cyr:153`,
    `partition.cyr:358`, `storage.cyr:125`, `udev.cyr:666`,
    `udev_rules.cyr:246`, `udev_rules.cyr:293`); all six are
    safe today because the parsing-bound sites pass through
    `str_from_buf` (`alloc + memcpy` at `lib/str.cyr:283-284`)
    before any `Str` escapes, and the syscall-buffer sites
    only do scalar i64 loads. Build warning to watch for:
    "large static data (N bytes)".
  - 5.x stdlib lookup helpers (`toml_get`, `args_get`, etc.)
    take cstr keys, not `Str`; passing `str_from("…")` silently
    returns 0 because `str_eq_cstr` calls `strlen` on a NUL-less
    Str. Yukti uses `map_*` exclusively (cstr-keyed via
    `map_new()`), with bare-cstr literals or `str_cstr(s)` at
    every call site (`linux.cyr:80,95`, `udev.cyr:67`,
    `udev.cyr:298,301,304,309,316,322,327,330,493,515`). No
    consumers of the affected helpers in yukti src/.

  Sandhi (HTTP/TLS service-boundary stdlib) is now available
  via `lib/sandhi.cyr`; not pulled into yukti's `[deps] stdlib`
  because yukti has no HTTP surface.

  Full gate verified on 5.7.48: build 0 warnings in yukti code,
  `cyrius lint` 0 warnings across every `src/*.cyr`,
  `programs/*.cyr`, `tests/tcyr/*.tcyr`, `tests/bcyr/*.bcyr`,
  `fuzz/*.fcyr`, `cyrfmt --check` 0 drift across the same
  surface, `cyrius vet` clean (2 deps, 0 untrusted, 0 missing),
  594/594 tests pass (+2 from the patra 1.9.2 bump),
  3/3 fuzz targets pass (uevent / mount table / partition table),
  `core_smoke` PASS, kernel-safe invariant holds (zero
  `alloc`/`sys_*`/`syscall` references in `dist/yukti-core.cyr`),
  both dist profiles regenerate clean. Binary 341 KB → 384 KB
  (~13% growth from the json/freelist/chrono stdlib expansion
  net of the json drop and patra dep refresh).

  Notable additions yukti doesn't currently exercise but worth
  flagging for follow-on work:
  - `cyrius smoke` / `cyrius soak` subcommands (v5.7.38) —
    natural fit for `programs/core_smoke.cyr` to replace the
    current manual build+run dance.
  - `cyrius api-surface` (v5.7.33) — public-API diff gate; could
    formalize yukti's stable surface for jalwa / argonaut /
    aethersafha / AGNOS kernel.
  - `lib/security.cyr` Landlock + `lib/random.cyr` getrandom
    (v5.7.35) — useful for path-traversal hardening on mount
    points (currently defense-in-depth at MED-2 in the
    2026-04-19 audit).
  - `lib/test.cyr` v1 with `test_each` table-driven dispatch
    (v5.7.43) — could compress the 594-assertion suite.

- **`[deps.patra]` bumped 1.1.1 → 1.9.2** (`cyrius.cyml`). Eight
  intervening minor releases since yukti's previous pin
  (`1.5.x` slab + perf, `1.6.x` `COL_BYTES`, `1.7.x` `INSERT
  OR IGNORE` + STR-keyed B+ tree, `1.8.x` group commit +
  prepared statements + page-slab allocator, `1.9.x`
  `json_build → patra_json_build` rename + the matching
  aarch64 syscall-wrapper migration that 2.1.3 needs from
  yukti's side). Yukti consumes patra exclusively through
  `src/device_db.cyr`, which calls only the stable
  `patra_open` / `patra_exec` / `patra_query` /
  `patra_result_*` / `patra_close` surface — none of those
  changed signatures across the 1.x line, so no yukti
  call-site edits required. Lockfile refreshed (sakshi 2.0.0
  unchanged).

- **Syscall wrapper migration — 30 sites across 6 modules**
  (the aarch64 unblock; pairs with patra 1.9.2's matching
  migration on its side). aarch64's syscall table omits
  `SYS_OPEN` (legacy x86 number 2) and `SYS_UNLINK` (87) —
  the kernel exposes only the AT-variants on arm64
  (`SYS_OPENAT = 56`, `SYS_UNLINKAT = 35`). Yukti's previous
  raw `syscall(SYS_OPEN, …)` / `syscall(SYS_UNLINK, …)` /
  `syscall(87, …)` callers were undefined-symbol or wrong-
  number on aarch64. Migrated:
  - `src/optical.cyr` — 1 `sys_open` + 8 `sys_close`
    (eject / close / status / TOC read / audio rip).
  - `src/partition.cyr` — 1 `sys_open` + 9 `sys_close`
    (MBR + GPT readers).
  - `src/udev_rules.cyr` — 1 `sys_open` + 1 `sys_close` +
    1 `sys_unlink` (the latter was a raw `syscall(87, …)`
    with no symbol — most fragile of the lot).
  - `src/storage.cyr` — 2 `sys_open` + 2 `sys_close` (eject
    + delete-partition paths).
  - `src/udev.cyr` — 2 `sys_close` (sysfs walk).
  - `src/network.cyr` — 1 `sys_close` (was raw
    `syscall(3, fd)` after a connect probe).

  Plus dropped the local `enum EjectConst` shadowing of
  `SYS_OPEN = 2` / `SYS_CLOSE = 3` / `SYS_IOCTL = 16` in
  `src/storage.cyr:670` — the stdlib provides arch-correct
  values for all three (notably `SYS_IOCTL = 16` on x86_64
  vs `29` on aarch64 — the local hardcoded 16 was silently
  wrong on aarch64). Verified: `cyrius build --aarch64
  src/main.cyr` produces `ELF 64-bit LSB executable, ARM
  aarch64, version 1 (SYSV), statically linked`, as do
  `programs/core_smoke.cyr` and all three fuzz harnesses.

  **Held for follow-on**: yukti still has direct raw-number
  `syscall(N, …)` calls for syscalls that don't have stdlib
  wrappers — `clock_gettime` (228 x86 / 113 aarch64),
  `mount` (165 / 40), `socket` (41 / 198), `connect`
  (42 / 203), `write` (1 / 64), `exit_group` (60 / 94),
  `stat` (4 / no-aarch64), `mkdir` (83 / no-aarch64). These
  use arch-divergent numbers hardcoded for x86_64; the
  aarch64 binary builds and links but would call the
  *wrong* syscall at runtime. Tracked under the existing
  held-aarch64 issue
  (`docs/development/issues/2026-04-19-cc5-aarch64-repro.md`)
  alongside the original 5.4.6 SIGILL retest — both block
  the same downstream goal (real-hardware aarch64 yukti).
  Not 2.1.3 scope.

- **`"json"` dropped from `[deps] stdlib`** (`cyrius.cyml`)
  + matching `include "lib/json.cyr"` removed from
  `src/lib.cyr`. Cleanup deferred from the 2.1.2 work
  (where it was deferred because patra 1.1.1 still vendored
  its own `json_build` and a no-stdlib-json bundle would
  have changed the dist resolution order). With patra 1.9.2
  now using `patra_json_build` and shipping the stdlib
  helpers it actually needs through its own deps, yukti
  cleanly drops the unused stdlib include.
  `device_info_to_json` continues to use `str_builder`
  directly — no stdlib `json_*` helper consumers in yukti
  src/.

- **CI workflows hardened on aarch64**
  (`.github/workflows/{ci,release}.yml`). The pre-2.1.3
  skip-on-missing-cc5_aarch64 logic is replaced with a
  hard requirement: cyrius 5.7.43+ ships `cc5_aarch64` in
  the x86_64 release bundle, and yukti+patra are now
  cross-build-clean, so the gate enforces real verification
  on every push instead of silently passing.

- `docs/development/roadmap.md` gains a new "Next minor — 2.2.0"
  section detailing the audio device discovery work needed to
  unblock vani v0.3.0 #8 (typed yukti audio descriptor adapter)
  and #9 (multi-device routing). Spelled out as a concrete
  punch list:
  - `src/audio.cyr` enumerator over `/dev/snd/` + `/proc/asound/`
  - `AudioDeviceInfo` struct (card, device, subdevice,
    direction, name, driver, hw_id)
  - `yukti_audio_devices()` + direction / card filters
  - udev hotplug subscription for `SUBSYSTEM=sound`
  - `device_db` persistence scoped by hw_id
  - Vani descriptor adapter API: `yukti_audio_card(d)` /
    `_device` / `_subdevice` / `_direction` / `_name` / `_hw_id`
  Capability queries explicitly stay on the vani side
  (`audio_query_caps` via `SNDRV_PCM_IOCTL_HW_REFINE`); yukti
  reports presence + identity only.
- `vani — audio device discovery → descriptor → open` added to
  the "Ecosystem Integration" list, gated on the new audio
  module.
- `src/device.cyr` re-formatted (lines 222-263, `device_info_to_json`
  body): pre-existing 8-space indentation dedented to the canonical
  4-space. The 5.5.11 `cyrfmt` was tolerant; 5.7.x catches it. Pure
  whitespace, no semantic change.
- aarch64 retest note (CHANGELOG 2.1.0 "Investigated, held",
  `docs/development/cyrius-usage.md`, `roadmap.md`) rolls
  forward from "pending retest on 5.5.11" to "pending retest
  on 5.7.48" — the 5.7.30 f64 fixes, 5.7.34 codebuf cap raise,
  and 2.1.3's syscall-wrapper migration are the meaningful
  aarch64 deltas since the original 5.4.6 SIGILL repro. Cross-
  builds now succeed on every CI run; the runtime SIGILL
  retest on real Cortex-A72 is the remaining held work, gated
  also on the raw-number-syscall portability follow-on
  flagged above.

## [2.1.1] — 2026-04-20

Housekeeping patch. Toolchain pin bumped from Cyrius 5.4.8 to
5.5.11 with the project's standard closeout-pass discipline —
dead-code audit, stale-comment sweep, version-consistency check,
security re-scan, full clean rebuild, all gates re-run. No new
features, no API changes, no behavioural shift for downstream
consumers (jalwa / file manager / aethersafha / argonaut / AGNOS
kernel). Ship as the last patch of the 2.1.x minor before any
further roadmap work lands.

### Changed

- **Toolchain pin bumped 5.4.8 → 5.5.11** (`cyrius.cyml`). The
  intervening Cyrius 5.4.9–5.5.11 arc is entirely Windows PE /
  Apple Silicon Mach-O / aarch64 backend work — no language-level
  breaking changes for Linux x86_64. Clean bump, zero source edits
  required for the upgrade itself. Full gate verified on the
  5.5.11-pinned toolchain: build 0 warnings in yukti code,
  `cyrius lint` 0 warnings across every `src/*.cyr`, `cyrius vet`
  clean (1 dep, 0 untrusted, 0 missing), 592/592 tests pass,
  3/3 fuzz targets pass, `core_smoke` PASS, both dist profiles
  (`yukti.cyr` / `yukti-core.cyr`) regenerate clean, benchmark
  numbers match the 5.4.8 baseline within noise. Lockfile
  (`cyrius.lock`) unchanged — sakshi 2.0.0 and patra 1.1.1
  tags didn't move. Notable upstream additions yukti doesn't
  currently exercise: `--strict` CLI flag (v5.4.19) escalates
  undef-fn warnings to hard errors; `#ifplat PLAT` / `#endplat`
  preprocessor directives (v5.4.19) as a cleaner alternative to
  `#ifdef CYRIUS_ARCH_*`; fncall arity ceiling raised 6→8
  (v5.4.13). One upstream stdlib warning
  (`lib/syscalls_x86_64_linux.cyr:358: syscall arity mismatch`)
  is flagged by 5.5.11 — known benign, documented in Cyrius
  v5.4.20 CHANGELOG as "standalone include emits warning;
  low-priority cleanup" — will be picked up automatically when
  upstream resolves it.

### Removed

- **`_is_dangerous_action` in `src/udev_rules.cyr`** — private
  helper that recognised `RUN` / `PROGRAM` / `IMPORT` as
  privileged udev-rule action keys. Defined but never wired into
  `validate_rule` (which still returns `Ok(0)` silently when
  those actions appear). Dead code today; if the threat model
  later calls for flagging these keys, the policy re-lands with
  explicit tests rather than an orphaned predicate.
- **`_map_ioctl_error` in `src/optical.cyr`** — private helper
  whose comment read "Read errno from last syscall failure —
  we pass it from caller" but whose body ignored the `op`
  argument and unconditionally returned `err_tray_failed`. Never
  called. Removed rather than completed, since no production path
  needed it and each ioctl call site already composes its own
  specific error.

### Fixed

- **Stale "pending Cyrius 5.2.3 distlib profiles" comment** in
  `programs/core_smoke.cyr` header. Distlib profiles shipped in
  Cyrius 5.4.6 and `dist/yukti-core.cyr` has been produced via
  `cyrius distlib core` ever since. Comment rewritten to describe
  current reality (AGNOS kernel consumes `dist/yukti-core.cyr`
  directly; this smoke binary is just the invariant check).
- **Stale assertion / line-count numbers** across `CLAUDE.md` and
  `docs/development/cyrius-usage.md` — `531 assertions` updated to
  `592`, source line count bumped from `~5270` to `~5490`,
  binary size reference from `~362 KB` to `~341 KB` (matches
  current `cyrius build` output).
- **Stale toolchain version refs** — `README.md` now says
  "Cyrius 5.5.11 or newer" (was `5.2.x`); `CLAUDE.md`, roadmap,
  and threat-model all reference 5.5.11 consistently; the
  held-aarch64 note now flags that the 5.4.6 Cortex-A72 repro
  needs a retest on the 5.5.11 cc5_aarch64 (v5.4.19 added an
  aarch64 `EW` alignment assert; v5.5.11 shipped an Apple
  Silicon Mach-O probe — both touched aarch64 codegen and the
  Linux repro has not yet been re-run).

### Investigated, held

- **Native aarch64**. Cross-build succeeded with Cyrius 5.4.6's
  `cc5_aarch64`, but the produced binaries crashed with `SIGILL`
  on real Cortex-A72 hardware (Raspberry Pi 4, Ubuntu 24.04).
  Faulting PC landed on word `0x800000d6` — an unallocated
  opcode in the ARMv8-A top-level encoding space. Affected every
  yukti target, including the minimal `core_smoke` (no stdlib,
  no syscalls). Diagnosed as a Cyrius compiler codegen bug, not
  a yukti issue. Pending retest on the 5.5.11 toolchain (Cyrius
  v5.4.19 added an `EW` aarch64 alignment assert; v5.5.11 shipped
  an Apple Silicon Mach-O probe — both touch aarch64 codegen,
  and the Cortex-A72 Linux repro has not yet been re-run).
  Reproducer filed at
  `docs/development/issues/2026-04-19-cc5-aarch64-repro.md`;
  one-command retest script at `scripts/retest-aarch64.sh`. The
  CI and release workflow hooks are in place and gated on
  `cc5_aarch64` existing — they stay dormant today and pick up
  automatically once the toolchain ships a fixed compiler.

## [2.1.0] — 2026-04-19

Follow-up release to close out the LOW findings from the 2.0.0
security audit (`docs/audit/2026-04-19-audit.md`) and ship the
near-term roadmap items. CHANGELOG is now the source of truth for
historical work — the roadmap has been trimmed to forward-looking
items only.

### Added
- **Dual-layer / dual-sided optical disc types**:
  `DT_DVD_WRITABLE_DL`, `DT_DVD_ROM_DL`, `DT_DVD_DUAL_SIDED`,
  `DT_BLURAY_DL`, `DT_BLURAY_XL`. Detection covers
  `dvd-r-dl`, `dvd+r-dl`, `dvd-r_dl`, `dvd-rom-dl`, `dvd-ds`,
  `dvd-dual-sided`, `bd-dl`, `bd-r-dl`, `bdxl`, `bd-xl` (case-insensitive).
  New `disc_type_nominal_sectors(dt)` returns the expected sector
  count per family (CD, DVD SL/DL/DS, BD SL/DL/XL) for display
  until the drive reports actual geometry.
- **Audio CD ripping** — `read_audio_sectors(dev, lba, nframes, buf, buflen)`
  wraps the `CDROMREADAUDIO` ioctl (2352-byte CD-DA frames, capped
  at 75 frames per call to bound latency). Higher-level
  `read_audio_track(dev, toc_entry, buf, buflen)` loops the per-
  call cap to rip a whole audio track.
- **Freelist plumbing** for DeviceEvent + UdevEvent — matching
  `device_event_free()` / `udev_event_free()`. Lets transient
  events from the hotplug dispatch loop be reclaimed. Investigation
  on `DeviceInfo` showed freelist overhead regresses the current
  long-lived call pattern by ~30%; kept on bump allocator with a
  no-op `device_info_free()` for API symmetry.
- **New test coverage** (+30 assertions, 562 → 592):
  `test_read_audio_sectors_rejects_bad_input`,
  `test_read_audio_track_rejects_data_track`,
  `test_detect_disc_type_layered`,
  `test_disc_type_nominal_sectors`,
  `test_disc_type_layered_predicates`,
  `test_validate_mount_point_trailing_slash`.
- **`docs/development/threat-model.md`** — full rewrite for the
  Cyrius era (was Rust leftover: `unsafe`, `cargo-deny`,
  `Option<String>`, `bitflags`). Covers trust boundaries, the
  17-row attack-surface matrix, privilege model, supply-chain
  stance, audit cadence, known gaps.

### Security (LOW-severity audit findings from 2.0.0)

- **[LOW-1] sysfs eject input allowlist**. `storage_eject` now
  validates the extracted device basename as `[a-zA-Z0-9_-]{1,32}`
  before composing `/sys/block/<name>/device/delete`. Defense-in-depth
  against path-traversal via crafted `dev_path` (sysfs legitimately
  uses symlinks under `/sys/block/`, so `O_NOFOLLOW` on the full
  path isn't applicable — we gate the untrusted component instead).
- **[LOW-2] TOC integer clamp**. `read_toc` clamps both track
  `length` and `leadout_lba` at 128 M sectors before any
  multiplication. A crafted disc can no longer produce nonsense
  duration / size values via adversarial TOC entries.
- **[LOW-3] Trailing-slash mount blacklist**. Already closed by
  the 2.0.0 MED-1 prefix-matching fix (`_starts_with_dir` treats
  trailing `/` as the component boundary). Regression test added.
- **[LOW-4] Mount-path label cap**. `default_mount_point`
  truncates the sanitized label at 64 chars to bound pathological
  USB labels and leave room under `PATH_MAX` for downstream file
  operations.
- **[LOW-5] Observability on malformed uevents**. `parse_uevent`
  emits `sakshi_warn` on empty `ACTION` / `DEVPATH` instead of
  silently returning 0 — a burst of these during an incident is
  a signal worth chasing.
- **[LOW-6] Threat model rewrite**. See Added section.

### Changed

- `disc_type_is_writable` now also returns true for
  `DT_DVD_WRITABLE_DL` so callers that gate burn UI behave
  correctly for dual-layer writable media.
- `disc_type_has_data` now covers every layered variant
  (DVD DL/DS, BD DL/XL) — previously missed the new variants.
- Roadmap stripped of completed items; CHANGELOG is the authoritative
  history. Remaining roadmap tracks Medium Term + Long Term only.

### Performance

Investigated the "targeted freelist" and "DeviceInfo pool for
enumerate" roadmap items. Findings:

- DeviceEvent (56 B) and UdevEvent (48 B) switched to `fl_alloc`
  with matching `_free` helpers. No bench regression in
  microsecond-resolution event paths; unlocks pool reuse for
  future consumers that track event lifecycle.
- DeviceInfo (168 B) kept on the bump allocator: matched bench
  showed a ~30% regression from fl_alloc overhead because the
  current call pattern (enumerate → cache → listener dispatch)
  has no `_free` call site to amortize against. Pool pays only
  under a churn workload that doesn't exist yet.
- `enumerate_devices` pooling deferred: same constraint —
  returned objects are consumed by long-lived callers. Will
  revisit when jalwa / argonaut expose a bulk-release API.

### Metrics

- **Tests**: 592 assertions (was 559, +33)
- **Source lines**: ~5270 (was ~5180)
- **Binary size**: ~350 KB static ELF (unchanged)
- **dist/yukti.cyr**: 5228 lines
- **dist/yukti-core.cyr**: 451 lines (unchanged — kernel-safe
  subset preserved through 2.x)
- **Fuzz targets**: 3 (unchanged from 2.0.0)

## [2.0.0] — 2026-04-19

First major version bump. 1.3.0 formalized the kernel-safe split
(`core.cyr` + `pci.cyr`) and multi-profile dist bundles; 2.0.0
follows up with a full P(-1) security audit pass, fixing every
HIGH and MEDIUM finding from `docs/audit/2026-04-19-audit.md`.

### Breaking

- **Stricter mount-path validation**. `validate_mount_point()` now
  rejects any path containing `..` or `//`, and the forbidden-root
  list matches both the root itself and everything under it
  (`/etc` + `/etc/foo`), plus new roots: `/var`, `/root`, `/home`,
  `/lib`, `/lib64`, `/srv`, `/opt`. Callers that previously relied
  on being able to mount under `/usr/local` or with un-canonical
  paths must pre-resolve.
- **GPT entry_size must be exactly 128 bytes**. `read_partition_table`
  now rejects GPT headers whose `entry_size` is not 128 (the
  single-size value produced by every real-world GPT writer). Disks
  with vendor extensions using larger entries will fail to parse —
  intentional; see HIGH-2.
- **`trigger_device` / `query_device` reject non-`/sys/` paths**.
  Previously the function accepted arbitrary paths and silently
  failed when udevadm rejected them; now returns `err_udev` on
  non-sysfs input before spawning any subprocess.
- **Udevadm wrappers now use absolute `/usr/bin/udevadm`**. Prior
  releases used a bare `"udevadm"` which `sys_execve` cannot resolve
  (no PATH lookup) — those code paths were effectively dead. Systems
  with udevadm only at `/sbin/udevadm` need to arrange for the
  `/usr/bin` symlink (modern distros already do).

### Security

All fixes below map 1:1 to findings in
`docs/audit/2026-04-19-audit.md`.

- **[HIGH-1] SQL injection via malicious USB descriptor fields** —
  `device_db.cyr` built every `patra_exec` / `patra_query` statement
  by string concatenation, allowing a USB stick advertising a
  crafted `ID_SERIAL` to tamper with the device-history DB.
  Introduced `_sql_escape_str` (doubles single quotes, drops NUL and
  newline bytes) and routed every user-influenced field (`key`,
  `vendor`, `model`, `dev_path`, `mount_point`, `fs_type`, `serial`)
  through it.
- **[HIGH-2] Stack buffer overflow via crafted GPT entry_size** —
  `_parse_gpt_entries` read `entry_size` bytes into a 128-byte stack
  buffer; a malicious disk setting `entry_size > 128` in the GPT
  header triggered stack corruption during partition scan. Parser
  now rejects any `entry_size != 128`.
- **[MED-1] Incomplete mount-point blacklist** — exact-match check
  missed `/var`, `/root`, `/home`, `/lib`, `/lib64`, `/srv`, `/opt`,
  and did not prefix-match (so `/etc/foo` was allowed). Replaced
  with `_starts_with_dir` prefix check over an extended list, plus
  a new `_path_has_traversal` gate that rejects `..` and `//`.
- **[MED-2] Mount TOCTOU (CVE-2026-27456 class)** — between
  `validate_mount_point` and `mount(2)` an attacker with write
  access to the mount parent could symlink the target. `storage_mount`
  now `newfstatat`s the final component with `AT_SYMLINK_NOFOLLOW`
  after `mkdir` and refuses to proceed if the target is a symlink
  or not a directory.
- **[MED-3] `/proc/mounts` truncation at 8 KB** — on container /
  btrfs / snap hosts, `/proc/mounts` exceeds 8 KB and
  `find_mount_point` silently returned false negatives.
  Reader now loops 4 KB chunks until EOF into a `str_builder`
  (capped at 1 MB as a DoS bound).
- **[MED-4] Netlink uevent spoofing (CVE-2009-1185 class)** —
  `udev_monitor_poll` called `recvfrom` with NULL `src_addr`, so
  kernel-origin was never verified. Now passes `sockaddr_nl`,
  checks `nl_pid == 0`, and drops messages with non-zero pid
  (defense-in-depth on pre-hardening kernels).
- **[MED-5] Broken `run("udevadm", ...)` pattern** — existing
  wrappers passed multi-token arg strings into a single argv slot
  and used a relative command name that `sys_execve` cannot
  resolve. Every udevadm caller now builds an argv vec with
  `/usr/bin/udevadm` as absolute cmd and one token per element,
  via `exec_vec` / `exec_capture`. Closes a latent command-injection
  surface that would have opened if `run()` ever grew shell support.

### Added

- `docs/audit/2026-04-19-audit.md` — full P(-1) audit report:
  methodology, 13 findings with file/line references, CVE sweep
  of 10 adjacent kernel/util-linux/udev classes, remediation plan.
- `fuzz/fuzz_partition_table.fcyr` — closes the audit-flagged
  coverage gap: MBR + GPT parser fuzzing via temp-file fixture,
  500 mutation rounds + truncation pass, explicit HIGH-2
  regression check (malicious entry_size must be rejected).
- 28 new test assertions for the security fixes:
  `test_validate_mount_point_blacklist_extended`,
  `test_validate_mount_point_rejects_traversal`,
  `test_sql_escape`, `test_udevadm_sysfs_path_gate`.

### Changed

- CI release and main workflows rewritten for 5.4.6 toolchain +
  multi-dist + kernel-safe tripwire (see 1.3.0 entry).
- `docs/development/roadmap.md` reorganized — LOW audit findings
  scheduled for 2.1.0; `Future` section retained verbatim.

### Metrics

- **Tests**: 559 assertions (was 531, +28 security regressions)
- **Fuzz targets**: 3 (was 2; added `fuzz_partition_table`)
- **Binary size**: ~348 KB static ELF (unchanged)
- **Source lines**: ~5180 (was 5067)
- **dist/yukti.cyr**: 5147 lines
- **dist/yukti-core.cyr**: 451 lines (unchanged — kernel-safe subset
  untouched by security fixes, which is by design)

### Non-findings (verified clean during audit)

- No memory-unsafe primitives in user code (Cyrius has no raw
  pointer arithmetic).
- No libc / FFI.
- No `sys_system()` in `src/`.
- No raw `execve(59)` / `fork(57)` in `src/` (only in audited
  `lib/process.cyr` stdlib).
- No writes to `/etc`, `/bin`, `/sbin`.
- Kernel-safe invariant verified — `dist/yukti-core.cyr` contains
  zero `alloc` / `syscall` / `sys_*` references.

## [1.3.0] — 2026-04-19

### Added
- **`core.cyr`** — kernel-safe core types extracted from `device.cyr`:
  `DeviceClass`, `DeviceState`, `DeviceCapabilities`, struct layouts,
  pure accessors/predicates. Zero alloc, zero syscalls, zero stdlib —
  safe for bare-metal consumption by the AGNOS kernel for PCI device
  identification.
- **`pci.cyr`** — kernel-safe PCI class/subclass/vendor/device tables
  and pure predicates (`pci_class_to_device_type`, `pci_is_storage`,
  `pci_is_nvme`, `pci_is_gpu`, `pci_is_network`, etc.). Same
  kernel-safe discipline as `core.cyr`.
- **`programs/core_smoke.cyr`** — invariant check for the kernel-safe
  subset. Links only `core.cyr` + `pci.cyr` (no `src/lib.cyr`,
  no stdlib) and asserts every exported predicate. Tripwire for
  accidental alloc/syscall additions to the kernel-safe modules.
- **Multi-dist profiles** (requires Cyrius 5.4.6+):
  - `cyrius distlib` → `dist/yukti.cyr` (full userland, 4929 lines)
  - `cyrius distlib core` → `dist/yukti-core.cyr` (kernel-safe, 451 lines)
  - `[lib.core]` section in `cyrius.cyml` declares the profile
- **`docs/development/cyrius-usage.md`** — single source of truth for
  toolchain commands (build, test, bench, fuzz, distlib, deps, release),
  multi-profile dist bundles, quality gates, and Yukti-relevant Cyrius
  conventions. Referenced from `CLAUDE.md`.
- PCI class/vendor lookup tests added to `tests/tcyr/yukti.tcyr`

### Changed
- **Toolchain pin**: `cyrius.cyml` now requires Cyrius 5.4.6+
  (was 5.2.1). Needed for multi-dist profile support (`[lib.PROFILE]`).
- **`CLAUDE.md` restructured** to match the agnosticos first-party
  application template (`docs/development/applications/example_claude.md`
  in the agnosticos repo). Sections now align across AGNOS projects:
  Project Identity, Goal, Current State, Consumers, Dependencies,
  Quick Start, Architecture, Key Constraints, Development Process
  (P(-1) + Work Loop + Security Hardening + Closeout), Key Principles,
  CI/Release, Key References, DO NOT.
- Toolchain-specific commands moved out of `CLAUDE.md` into
  `docs/development/cyrius-usage.md`; `CLAUDE.md` now links there
  instead of duplicating.

### Fixed
- `cyrius fmt --check` now diff-clean across `src/`, `programs/`,
  `tests/`, `fuzz/` (3 files re-formatted: `core_smoke.cyr`,
  `tests/tcyr/yukti.tcyr`, `tests/bcyr/yukti.bcyr`).
- `cyrius lint` now reports 0 warnings across the whole project.
  Previously silent byte-length overflows (Unicode box-drawing chars
  in bench section headers counted as 3 bytes each), duplicate blank
  lines in 7 domain modules, and long one-liner bench declarations.
- `cyrius vet src/main.cyr` clean (1 dep, 0 untrusted, 0 missing).

### Metrics
- **Modules**: 16 (was 14 — added `core.cyr`, `pci.cyr`)
- **Source lines**: 5067 (was 4573)
- **Tests**: 531 assertions (was 485)
- **Binary size**: ~348 KB static ELF
- **Full dist bundle**: 4929 lines (`dist/yukti.cyr`)
- **Kernel-safe dist bundle**: 451 lines (`dist/yukti-core.cyr`)

### Consumers
- AGNOS kernel now consumes `dist/yukti-core.cyr` for PCI device
  identification — same tables userland uses, zero runtime cost.

## [1.2.0] — 2026-04-11

### Added
- **`gpu.cyr`** — GPU device discovery via `/sys/class/drm/`. Enumerates GPU
  devices, reads PCI vendor/device IDs, driver name, and PCI slot from sysfs.
  Known vendors: AMD (0x1002), Intel (0x8086), NVIDIA (0x10DE), VirtIO (0x1AF4).
  API: `enumerate_gpus()`, `gpu_count()`, `gpu_info_report(g)`, plus accessors
  for card name, dev path, sys path, vendor/device ID, driver, PCI slot, and
  render node. Unblocks mabda GPU library port (pre-flight GPU detection).
- **`DC_GPU`** device class added to `DeviceClass` enum (value 7, `DC_UNKNOWN` → 8)

## [1.1.2] — 2026-04-11

### Fixed
- All source files pass `cyrfmt` (indentation, line wrapping)
- All source files pass `cyrlint` (0 warnings — no double blank lines, no lines >100 chars)
- Bundle script now strips consecutive blank lines automatically
- SQL string literals split to stay under 100-char line limit

## [1.1.1] — 2026-04-11

### Fixed
- All private helper functions consistently prefixed with `_` (storage, optical, udev, partition, device_db, network)
- Removed duplicate `str_to_hex()` and `str_to_int()` from udev.cyr (now provided by lib/str.cyr)
- Added inline doc comments to all accessor functions (partition, network, device_db)
- Zero compiler warnings on clean build

## [1.1.0] — 2026-04-11

### Added
- **`partition.cyr`** — MBR and GPT partition table reading
  - MBR: 4 primary entries, 15 known type IDs, boot flag (0x80)
  - GPT: header validation ("EFI PART"), 128-byte entries, mixed-endian GUID formatting
  - 4 known GPT type GUIDs: EFI System, Linux filesystem, Linux swap, Microsoft Basic Data
  - `read_partition_table(dev)`, `find_efi_partition()`, `find_bootable_partitions()`
  - `partition_count()`, `has_efi_partition()`, `read_partition_table_by_name()`
- **`device_db.cyr`** — device database persistence via patra
  - 3 tables: `devices` (known devices), `mount_history` (event log), `preferences` (per-device config)
  - `device_db_record_seen()`, `device_db_record_mount()`, `device_db_is_known()`
  - `device_db_set_preference()` / `device_db_get_preference()` — per-device mount config
  - `device_db_mount_count()`, `device_db_device_count()`
- **`network.cyr`** — network filesystem mount helpers
  - SMB/CIFS and NFS/NFS4 mount via direct syscall with credential and port support
  - `NetworkShare` struct — host, path, fs_type, port, username, password
  - `network_mount()`, `network_unmount()`, `network_list_mounted()`
  - `network_probe_smb()` / `network_probe_nfs()` — TCP connect probe on ports 445/2049
  - `network_mount_source()` — builds `//host/path` (SMB) or `host:/path` (NFS)
- **sakshi_full structured logging** — upgraded from minimal sakshi
  - Span-based instrumentation on mount/unmount/eject, tray control, TOC reading, enumeration, udev monitor
  - `sakshi_span_enter()` / `sakshi_span_exit()` with automatic duration tracking

### Changed
- Include chain (`lib.cyr`) now uses `sakshi_full.cyr` instead of `sakshi.cyr`
- Added `lib/patra.cyr` and `lib/freelist.cyr` as stdlib dependencies
- Bundle script updated to include partition, device_db, network modules
- CI/release workflows updated for Cyrius toolchain (matching patra/sakshi pattern)
- Makefile rewritten for Cyrius build/test/bench/fuzz targets

### Metrics
- **Modules**: 13 (was 10)
- **Source lines**: 4,573 (was 3,359)
- **Tests**: 470 assertions (was 407)
- **Binary size**: 307 KB (was 152 KB — includes patra SQL engine)
- **dist bundle**: 4,477 lines

## [1.0.0] — 2026-04-11

### Changed — **Cyrius Port**
- **Complete rewrite from Rust to Cyrius** — sovereign, zero-dependency implementation
- All 8 modules ported: error, device, event, storage, optical, udev, linux, udev_rules
- Direct Linux syscalls replace libc wrappers: mount(165), umount2(166), ioctl(16), socket(41), stat(4)
- Function pointer callbacks replace Rust trait objects for event listeners
- Manual struct layout with alloc/store64/load64 replaces Rust structs
- Enum integer constants replace Rust enums with derives
- Tagged union Ok/Err replaces Rust Result<T, E>
- sakshi structured logging replaces tracing crate
- Bump allocator replaces Rust ownership/borrowing

### Added
- `src/main.cyr` — CLI device enumeration demo (prints device table)
- `tests/yukti.tcyr` — **407 test assertions** (up from 229 in Rust)
- `benches/bench.bcyr` — 45 batch-timed benchmarks with nanosecond precision
- `fuzz/fuzz_parse_uevent.fcyr` — 1000 mutations + truncation fuzzing for uevent parser
- `fuzz/fuzz_mount_table.fcyr` — 500 mutations + truncation fuzzing for mount table parser
- `BENCHMARKS-rust-v-cyrius.md` — comprehensive Rust vs Cyrius performance comparison
- Extended `lib/str.cyr` with: `str_from_buf`, `str_eq_cstr`, `str_cstr`, `str_substr`, `str_last_index_of`, `str_builder_add_str`, `str_builder_add_byte`, `str_contains_cstr`, `str_index_of_cstr`, `str_to_hex`
- `WIFSIGNALED` and `WTERMSIG` macros to `lib/syscalls.cyr`

### Metrics
- **Binary size**: 152 KB static ELF (vs 449 KB Rust stripped)
- **Source**: 3,359 lines (vs 6,166 Rust)
- **Dependencies**: 0 (vs 47 Rust crates)
- **Tests**: 407 assertions, 0 failures
- **Benchmarks**: 45 operations, batch-timed
- **Fuzz targets**: 2 (parse_uevent, mount_table)

### Archived
- Original Rust source moved to `rust-old/`
- Cargo.toml, Cargo.lock, deny.toml, rust-toolchain.toml archived
- Criterion benchmarks archived as `rust-old/yukti_bench.rs`
- libfuzzer targets archived as `rust-old/fuzz/`

## [0.25.3] — 2026-03-25

### Added
- **`udev-rules` feature**: udev rule management via agnosys integration
  - `udev_rules` module with `render_rule()`, `validate_rule()`, `write_rule()`, `remove_rule()`, `reload_rules()`
  - `trigger_device()`, `query_device()`, `list_devices()` via udevadm
  - Feature-gated behind `dep:agnosys` (optional git dependency, not in `full` or `default`)
  - 13 unit tests
- `full` feature combining `udev`, `storage`, `optical`, `ai`

### Changed
- CI: `--all-features` replaced with `--features full` to avoid requiring private path dependencies
- `deny.toml`: switched to `features = ["full"]`, allow agnosys git source
- Release workflow: strip private deps before `cargo publish`

## [0.22.3] — 2026-03-22

### Added
- `device` module: `DeviceInfo`, `DeviceId`, `DeviceClass` (8 types), `DeviceState`, `Device` trait
- `DeviceCapabilities` bitflags (u16) replacing `Vec<DeviceCapability>` — O(1) membership checks with serde compatibility (serializes as array)
- `DeviceCapability` enum (10 variants) with `.flag()` conversion to bitflags
- `DeviceInfo::display_name()` returns `Cow<str>` (zero-alloc for label/model paths)
- `DeviceInfo::size_display()` returns `Cow<'static, str>` (zero-alloc for "unknown")
- `event` module: `DeviceEvent`, `DeviceEventKind`, `EventListener` trait, `EventCollector` (thread-safe)
- `EventCollector::with_events()` — zero-copy event access via closure
- `storage` module: `Filesystem` enum (12 types) with zero-allocation case-insensitive parsing via `eq_ignore_ascii_case`
- `MountOptions` with builder pattern: `new()`, `mount_point()`, `read_only()`, `fs_type()`, `option()`
- `MountResult`, mount point validation (direct `Path` comparison, no string allocation)
- `find_mount_point()` — parses `/proc/mounts` with octal unescape, testable via internal `find_mount_in()` helper
- `mount()` — `libc::mount()` with auto-detect filesystem, already-mounted check
- `unmount()` — `libc::umount2()` with mount point cleanup under `/run/media/`
- `eject()` — optical via `CDROMEJECT` ioctl (RAII fd guard), USB via sysfs `device/delete`, nvme/mmcblk-aware
- `optical` module: `DiscType` (10 types), `TrayState`, `DiscToc`, `TocEntry`, `TrackType`
- `detect_disc_type()` — zero-allocation case-insensitive media type classification
- `open_tray()`, `close_tray()`, `drive_status()` — optical drive ioctl wrappers
- `read_toc()` — reads CD TOC via `CDROMREADTOCHDR`/`CDROMREADTOCENTRY`, computes track lengths and durations (75 frames/sec)
- `udev` module: `UdevEvent` parsing, `classify_device()`, `extract_capabilities()`, `classify_and_extract()` (single-pass)
- `device_info_from_udev()` — builds `DeviceInfo` from udev properties
- `enumerate_devices()` — walks sysfs, builds `DeviceInfo` for disks and partitions
- `UdevMonitor` — netlink socket (`AF_NETLINK`/`NETLINK_KOBJECT_UEVENT`), `poll()`, `run_with_listener()`, `subscribe()` channel API
- `parse_uevent()` — kernel uevent message parser (null-separated key=value)
- `linux` module: `LinuxDeviceManager` implementing `Device` trait with `Arc<DeviceInfo>` cache
- `LinuxDeviceManager::mount()`, `unmount()`, `eject()` by device ID with state tracking
- `LinuxDeviceManager::start_monitor()` / `stop_monitor()` — background hotplug monitoring
- `LinuxDeviceManager::dispatch_event()` — listener dispatch with class-based filtering
- `error` module: `YuktiError` with 15 variants including `AlreadyMounted`, `Timeout`, `UdevSocket`, `UdevParse`
- `From<&str>` and `From<String>` for `DeviceId` and `Filesystem`
- `#[non_exhaustive]` on all 9 public enums
- `tracing` instrumentation on all I/O operations (mount, unmount, eject, tray, monitor, enumerate)
- RAII `OwnedFd` guard for fd management in ioctl paths, named `ENOMEDIUM` constant
- Safe errno access via `std::io::Error::last_os_error()` (no unsafe errno)
- Feature gates: `udev`, `storage`, `optical` (all require `libc`), `ai` (requires `reqwest`, `tokio`)
- Criterion benchmarks: 45 benchmarks across 9 groups with 3-point history tracking
- `scripts/bench-history.sh`, `scripts/version-bump.sh`
- GitHub Actions CI + release workflows, Makefile, deny.toml, codecov.yml
- `docs/`: architecture overview, threat model, roadmap, testing guide
- CONTRIBUTING.md, CODE_OF_CONDUCT.md, SECURITY.md
- `examples/detect.rs` — device detection, filesystem parsing, disc type detection
- 175 tests (12 hardware tests `#[ignore]`d), clippy clean with `-D warnings`

[Unreleased]: https://github.com/MacCracken/yukti/compare/v2.1.0...HEAD
[2.1.0]: https://github.com/MacCracken/yukti/releases/tag/v2.1.0
[2.0.0]: https://github.com/MacCracken/yukti/releases/tag/v2.0.0
[1.3.0]: https://github.com/MacCracken/yukti/releases/tag/v1.3.0
[1.2.0]: https://github.com/MacCracken/yukti/releases/tag/v1.2.0
[1.1.2]: https://github.com/MacCracken/yukti/releases/tag/v1.1.2
[1.1.1]: https://github.com/MacCracken/yukti/releases/tag/v1.1.1
[1.1.0]: https://github.com/MacCracken/yukti/releases/tag/v1.1.0
[1.0.0]: https://github.com/MacCracken/yukti/releases/tag/v1.0.0
[0.25.3]: https://github.com/MacCracken/yukti/releases/tag/v0.25.3
[0.22.3]: https://github.com/MacCracken/yukti/releases/tag/v0.22.3
