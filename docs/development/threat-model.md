# Threat Model — Yukti (Cyrius era, 2.5.3)

Yukti is a device-abstraction library. It reads kernel surfaces
(sysfs, `/proc/mounts`, netlink uevents, CDROM ioctls, raw block
devices for MBR/GPT), issues mount / umount / eject on behalf of
callers, and records device history in a `patra` store.

It runs in two modes:

- **Userland library** — linked into jalwa, argonaut, aethersafha,
  the AGNOS file manager. All syscalls direct; no libc.
- **Kernel-safe subset** — `dist/yukti-core.cyr` contains only
  `src/core.cyr` + `src/pci.cyr`: pure enums, struct layouts, PCI
  class/vendor tables. Zero alloc, zero syscalls, zero stdlib.
  The AGNOS kernel links this bundle bare-metal for PCI device
  identification.

For the full audit history see `docs/audit/`. This document
records the threats Yukti defends against, the assumptions we
make, and the surfaces where those defences are known to be
incomplete.

## Trust Boundaries

Yukti trusts the caller to:

- Hold `CAP_SYS_ADMIN` (or root) for mount / unmount / eject.
  Enumeration and classification require none.
- Manage its own listener lifecycle (avoid unbounded listener lists
  fed into `event_collector_push`).
- Configure sakshi (e.g. `sakshi_set_level`) if structured logging is
  wanted. Yukti emits spans and warn/info events; the sink is the caller's
  concern.
- Hold the sole reference to the patra DB file during a session
  (patra acquires its own `flock`; concurrent yukti processes
  sharing a DB must coordinate).

Yukti explicitly does **not** trust:

- Contents of `/proc/mounts` and `/proc/self/mountinfo` — streamed in
  64 KiB chunks with no total cap (2.4.1; the old 1 MB cap made a mount
  listed past it read as unmounted), matched in place with octal unescape.
  The SOURCE field is chosen by whoever mounted (`-o fsname=` on FUSE), so
  a block device is matched by its major:minor in mountinfo, not by that
  string (2.4.1); only btrfs, whose superblock is anonymous, is matched by
  its exact source (`/dev/<name>`, or a device-mapper device's
  `/dev/mapper/<name>` since 2.5.2).
- On Windows, anything at a `/`-rooted path. It is rooted on the current
  drive there (`/proc/mounts` is `C:\proc\mounts`), where any local user may
  create it, so since 2.5.1 a Windows build answers a path in `/proc`,
  `/sys`, `/run` or `/dev` as missing without opening it, and never starts
  `/usr/bin/udevadm`. A root the caller passes is still read.
- Sysfs attribute values — read as `Str`; no struct that consumes
  them dereferences a missing / zero value without a null check.
- Netlink uevent messages — parsed null-separated with `ACTION`
  and `DEVPATH` required; parser discards malformed messages with
  a `sakshi_warn`. Since 2.5.0 (audit I198) the monitor reads udevd's
  group (2) by default, the kernel's (1) on request, and takes a message
  only when it arrived whole, to the group it bound (not as unicast to its
  port), with `SCM_CREDENTIALS` saying uid 0; plus `nl_pid == 0` for the
  kernel group, and for the udev group the libudev header (prefix, magic,
  a properties offset and length inside the message).
- udevd's database records (`/run/udev/data/b<MAJ>:<MIN>`, read by
  enumeration since 2.5.0) — written by udevd as root, but a record can be a
  previous device's: one whose `disk/by-diskseq/` link names another
  sequence is refused. A record never supplies a key the kernel's uevent
  carries and never overrides a sysfs value, and only the real `/sys` reads
  it.
- Raw disk sectors for MBR / GPT — the GPT header and entry array are
  checked as the kernel's efi.c checks them (all 8 signature bytes,
  HeaderSize, both CRC32s, MyLBA, usable range; the backup header as the
  fallback; 2.4.1), the array is read once and capped at 1 MiB,
  `entry_size` must be exactly 128, `num_entries` parsed up to
  `GPT_MAX_ENTRIES=128`, EBR chains bounded (inside the container, no EBR
  twice, 128 hops), and integer fields widened to i64 before arithmetic.
- CDROM TOC ioctl output — track lengths and lead-out LBA clamped
  to 128 M sectors before any multiplication.
- Filesystem-type strings — case-insensitive compare against a
  fixed set of 17 known types; no allocation for known variants.
- USB descriptor fields (`ID_SERIAL`, `ID_VENDOR`, `ID_MODEL`,
  `ID_FS_LABEL`) — these flow into mount paths and the device DB. Since
  2.5.0 the device DB binds every value (prepared statements), so no
  value is ever parsed as SQL; a USB audio serial is `%XX`-escaped before
  it becomes part of a key.
- `/proc/asound/cards` — a USB device names itself and the kernel prints
  the name unfiltered. A card header is taken only in the kernel's exact
  layout, with a printable driver, and an index seen twice reports no
  driver (2.5.0).

## Attack Surface

| Module            | Risk                                          | Mitigation                                                                                            |
|-------------------|-----------------------------------------------|-------------------------------------------------------------------------------------------------------|
| `storage` (mount) | Mounting over system directories              | `_is_forbidden_mount` prefix-matches `/` `/bin` `/sbin` `/lib` `/lib64` `/usr` `/etc` `/boot` `/sys` `/proc` `/dev` `/root` `/var` `/home` `/srv` `/opt` |
| `storage` (mount) | Path traversal via `..` / `//`                | `_path_has_traversal` rejects both in `validate_mount_point`                                          |
| `storage` / `network` (mount) | Symlink TOCTOU (CVE-2026-27456 class) | The target is pinned (2.4.1, audit I163): the parent is opened component by component with `O_NOFOLLOW`, the leaf made and opened relative to it, and mount(2) / umount2(2) get `/proc/self/fd/<fd>`. A symlinked component or a non-directory target is refused; `storage_mount`, `network_mount`, `storage_unmount` |
| `storage` (mount) | FS-type auto-detect probing                   | Bounded list of 10 known types; stops on first success                                                |
| `storage` (unmount) | Unmounting arbitrary paths                  | Caller-supplied path; consumers are expected to restrict what they unmount. The post-unmount `rmdir` runs only for a path under `/run/media/` with no `..` / `//` (`_unmount_rmdir_allowed`, 2.3.16) |
| `storage` (eject) | Sysfs write to crafted device name           | `base_name` validated as `[a-zA-Z0-9_-]{1,32}` before composing `/sys/block/<name>/device/delete`     |
| `storage` (/proc/mounts) | Crafted mount entries                 | Streamed in 64 KiB chunks, no total cap (2.4.1); a block device matched by major:minor in mountinfo; octal unescape handles `\NNN` only; unknown escapes pass through |
| `storage` (labels)| Pathological USB label bloats mount path      | Sanitized label capped at 64 chars in `default_mount_point`                                           |
| `optical` (ioctl) | Privilege escalation via crafted disc         | All ioctls use `O_RDONLY \| O_NONBLOCK`; EPERM/EACCES mapped to `PermissionDenied`                    |
| `optical` (TOC)   | Malformed TOC, overflow on track lengths      | Track count bounded by `CDROMREADTOCHDR`; length + leadout_lba clamped to 128 M sectors               |
| `udev` (netlink)  | Spoofed uevents (CVE-2009-1185 class)         | `SO_PASSCRED` + `recvmsg`: a message is taken only whole, multicast to the bound group, with uid-0 `SCM_CREDENTIALS`; kernel group also `nl_pid == 0`, udev group also the libudev header (2.5.0). Without `CAP_NET_ADMIN` the kernel refuses any explicit destination on this family, unicast included |
| `udev` (parse_uevent) | Malformed uevent buffer                  | Null-byte split; `ACTION`/`DEVPATH` required; fuzzed (`fuzz/fuzz_parse_uevent.fcyr`)                 |
| `udev` (sysfs)    | Path traversal via device name                | Attributes read under a fixed `/sys` root; `_is_sysfs_path` gate on `trigger_device` / `query_device`|
| `udev_rules`      | Command injection via crafted syspath         | `exec_vec` with absolute `/usr/bin/udevadm` + one argv element per token; sysfs-prefix gate          |
| `device`          | USB fields reflected into paths / DB          | Sanitized before mount path composition; bound, never interpolated, in every patra statement (2.5.0) |
| `partition`       | GPT stack overflow via crafted `entry_size`   | `read_partition_table` rejects `entry_size != 128`; `num_entries` clamped at 128; fuzzed (`fuzz/fuzz_partition_table.fcyr`) |
| `partition`       | MBR out-of-bounds reads                       | Fixed 4 primary entries × 16-byte stride over sector 0                                                |
| `device_db`       | SQL injection via USB metadata                | Prepared statements: every value bound with `patra_bind_text` / `patra_bind_int`, never parsed as SQL (2.5.0; escaped with `_sql_escape_str` before) |
| `linux`           | Stale device info                             | `refresh()` re-enumerates from sysfs; `enumerate()` clears cache                                      |
| `event`           | Unbounded listener dispatch                   | Consumer controls listener count; class-based filtering                                               |
| `network`         | SMB credential injection into the mount data  | The cifs data is one `,`-separated list parsed as root: `,` `=` NUL refused in the username, `,` NUL in the password (not `,,`-escaped — SELinux splits on single commas first); refused before `mkdir` / `mount(2)` (2.3.16). Never logged by sakshi at `info` level |

## Unsafe Operations (Cyrius)

Cyrius has no `unsafe` keyword — all memory access is through
`load8`/`load16`/`load32`/`load64` and `store*` primitives with
compiler-tracked widths. There is no pointer arithmetic that the
compiler can't see. Yukti adds no FFI and no libc. The trust
surfaces that matter:

1. **Raw syscalls** — every syscall whose result is *actionable* has its
   return checked at the call site, and destructive syscalls (mount,
   umount2, ioctl, socket, execve, write to sysfs) are reviewed
   individually. Returns are deliberately discarded in four places, none
   of which gate a security decision: `sys_close` on a descriptor about
   to go out of scope (26 sites), `sys_write`/`sys_exit` on stdout and
   stderr in `main.cyr`, `xmkdir`/`xrmdir` on mount points where
   `EEXIST`/`ENOENT` is the expected case, and the best-effort
   `SO_RCVBUF` hint (`sys_setsockopt`) in `udev_monitor_with_source`. The
   file-descriptor writes that decide something (`write_rule`'s rule body,
   `storage_eject`'s sysfs `delete`) have been checked since 2.3.2; a short
   write there is an error.

   No `syscall(` appears anywhere in `src/`, `programs/`, `tests/` or
   `fuzz/` (CI's raw-syscall gate, with no allowed site since 2.3.17), and
   `src/` declares no `SYS_*` or `O_*` of its own: every kernel call goes
   through a stdlib `sys_*` / `x*` wrapper or a `_yk_*` bridge in
   `src/syscalls.cyr`. Compiler warnings fail CI on every target (2.4.1).
2. **Struct layout** — `alloc(N)` + `store64` with named offset
   constants. Offsets are declared as enum values per-module,
   not reused across modules.
3. **Stack buffers** — `var buf[N]` allocates N bytes on the
   frame. CI security scan rejects any declaration ≥ 64 KB
   (`.github/workflows/ci.yml` security job).

## Privilege Model

| Operation                    | Privilege Required                        |
|------------------------------|-------------------------------------------|
| Device enumeration (sysfs)   | None                                      |
| Mount point lookup (/proc/mounts) | None                                 |
| Filesystem type detection    | None                                      |
| Device classification        | None                                      |
| PCI class/vendor lookup      | None (kernel-safe subset)                 |
| Mount / unmount              | Root or `CAP_SYS_ADMIN`                   |
| Eject (optical, CDROMEJECT)  | Root or device group membership           |
| Eject (USB sysfs)            | Root (sysfs write requires uid=0)         |
| Tray control / TOC           | Root or device group membership           |
| Udev monitor (netlink group 2, or 1) | None: the uevent family allows unprivileged receive. Sending to it, unicast included, needs `CAP_NET_ADMIN` |

## Supply Chain

- No external runtime dependencies. No libc, no FFI, no dynamic
  link surface.
- `cyrius.lock` records SHA-256 hashes of every resolved
  `lib/*.cyr`. CI runs `cyrius deps --verify` on every build.
- First-party deps only — `sakshi 2.7.1` (logging), `patra 1.17.3`
  (embedded store), the stdlib folds cyrius 6.8.0 ships (byte-identical
  to those tags' `dist/` bundles). Since 2.3.18 both are named in `[deps].stdlib` and come
  from the toolchain's `lib/`, SHA-pinned in `cyrius.lock` like every
  stdlib module (no git dep, no commit pin). Both share the Yukti
  threat model and are audited on the same cadence.
- Cyrius stdlib (`alloc`, `str`, `vec`, `hashmap`, `io`, `fs`,
  `process`, etc.) ships with the toolchain release (6.8.0) and
  is SHA-pinned by the toolchain installer, not by yukti.

## Audit Cadence

- **P(-1) pass before every major release** — fmt/lint/vet/test/
  bench + CVE sweep of kernel / util-linux / udev / GPT surfaces
  for the last 24 months. Findings filed under `docs/audit/YYYY-MM-DD-audit.md`.
- **Security gate on every CI run** — raw `execve` / `fork` /
  `sys_system` / writes to `/etc` `/bin` `/sbin` / stack buffers
  ≥ 64 KB fail the build.
- **Fuzz gate on every CI run** — `fuzz_parse_uevent`,
  `fuzz_mount_table`, `fuzz_partition_table` must run clean.
- **Kernel-safe tripwire on every CI run** — `programs/core_smoke.cyr`
  links only `core.cyr` + `pci.cyr` and asserts every exported
  kernel-safe constant/predicate. Any alloc/syscall that leaks
  into the kernel-safe subset fails the build.

## Out of Scope

- Offline decryption of LUKS-encrypted volumes.
- Firmware-level attacks (BadUSB HID injection, controller-level
  replay). Yukti runs on top of the kernel's USB stack and relies
  on it for device enumeration.
- Physical attacks that bypass `/sys/block/<name>/device/delete`
  (yanking the cable).
- Kernel CVEs themselves — yukti is a consumer of kernel
  interfaces; we defend against misuse of those interfaces, not
  against the kernel providing compromised data. If the kernel
  is owned, yukti is owned.

## Known Gaps

- **Mount targets must already be canonical.** We reject `..`, `//`, `.`
  components and a trailing `/` (the last two since 2.4.1), and since
  2.4.1 (audit I163) the target is pinned: `storage_mount`,
  `network_mount` and `storage_unmount` refuse a path with a symlinked
  component, and mount(2) reaches the target through `/proc/self/fd`. We
  do not resolve a symlink for the caller: a caller building the target
  from untrusted components gets a refusal, not a rewritten path.
- **The pin needs `/proc`.** Linux 5.2+'s `open_tree(2)` +
  `move_mount(2)` would pin the target without it. The stdlib wraps them
  since cyrius 6.7.20; the move is open in `roadmap.md` ("2.5.0"), since it
  changes the errnos callers see. With no `/proc` mounted, every mount is
  refused.
- **No `lib/` dep audit gate.** First-party deps are tag-pinned
  in `cyrius.cyml` and SHA-locked in `cyrius.lock`, but we do
  not re-audit sakshi or patra on the yukti cadence. Each
  library audits itself.
