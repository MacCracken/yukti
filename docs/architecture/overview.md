# Architecture Overview

## Module Map

```
yukti (Cyrius)
├── syscalls.cyr    — _yk_* bridges over the stdlib syscall wrappers (agnos
│                     ABI splits + fail-closed arms); no raw syscall since 2.3.17
├── error.cyr       — 16 error kinds, heap-allocated error structs, errno mapping
├── core.cyr        — Kernel-safe types: DeviceClass (10), DeviceState (6),
│                     DeviceCapabilities (bitflags), DeviceInfo (168 bytes,
│                     21 fields) and DeviceHealth layouts, accessors, predicates
├── pci.cyr         — Kernel-safe PCI class/subclass + vendor/device lookup
│                     tables, pure predicates (storage, nvme, sata, gpu, network)
├── device.cyr      — Userland constructors and serializers, DeviceId,
│                     query_permissions (stat), query_device_health (sysfs)
├── event.cyr       — DeviceEvent, DeviceEventKind (6), EventCollector,
│                     function pointer listener dispatch
├── storage.cyr     — Filesystem (17 types), mount/unmount/eject via syscalls,
│                     /proc/mounts parsing with octal unescape
├── optical.cyr     — DiscType (15), TrayState, DiscToc, tray control via ioctl,
│                     TOC reading, disc type detection
├── udev.cyr        — UdevEvent, UdevMonitor (netlink: udevd's group 2 by
│                     default, the kernel's group 1 on request; sender checked
│                     by SCM_CREDENTIALS), device classification, sysfs
│                     enumeration merged with udevd's database, uevent and
│                     libudev-header parsing, partition discovery
├── linux.cyr       — LinuxDeviceManager (a cache of its own DeviceInfo copies,
│                     listener dispatch, linux_dm_run_monitor / handle_event,
│                     mount/unmount/eject delegation with EK_MOUNTED /
│                     EK_UNMOUNTED events)
├── udev_rules.cyr  — Rule rendering/validation, udevadm integration
├── partition.cyr   — MBR + GPT table reading, EFI System Partition detection,
│                     boot flag queries
├── device_db.cyr   — Persistent device history via patra (devices, mount_history,
│                     preferences, audio_devices tables) — gated off on agnos
├── network.cyr     — SMB/CIFS and NFS mount helpers, share detection via
│                     /proc/mounts and probing
├── gpu.cyr         — GPU discovery via /sys/class/drm/, GpuInfo (64 bytes),
│                     vendor/device/driver identification
├── audio.cyr       — ALSA PCM enumeration via /dev/snd/ + /proc/asound/,
│                     AudioDeviceInfo (72 bytes), vani descriptor adapter
├── lib.cyr         — Include chain (library entry point)
└── main.cyr        — CLI device enumeration demo
```

## Design Principles

1. **Zero dependencies** — all operations via direct Linux syscalls
2. **Bump + freelist allocation** — `alloc()` for long-lived data,
   `fl_alloc()`/`fl_free()` for DeviceEvent / UdevEvent lifetimes. What
   yukti itself keeps between calls is never `alloc()` memory, which a
   program's `alloc_reset()` takes back: static storage or a freelist block
   (2.5.3). One exception: freed DeviceInfo blocks wait on a list, and one is
   used again only while its owner word says the list still has it
3. **Manual struct layout** — fixed offsets, `store64`/`load64` accessors
4. **Enums as constants** — zero gvar_toks cost, compile-time values
5. **Function pointers** — replace trait objects for polymorphic dispatch
6. **Tagged unions** — `Ok(value)` / `Err(error)` for error handling
7. **Stdlib syscall wrappers only** — `sys_*` / `x*` / `_yk_*` bridges; no
   raw `syscall()` anywhere (CI's raw-syscall gate, since 2.3.17)
8. **sakshi logging** — structured logging on all operations

## Data Flow

### Device Enumeration
```
/sys/block/* → read_sysfs_attr() → synthetic UdevEvent properties
  → merge /run/udev/data/b<MAJ>:<MIN> E: lines (real /sys only; sysfs keys
    first, no kernel keys, a record for another diskseq refused; 2.5.0)
  → classify_and_extract() → (DeviceClass, Capabilities)
  → device_info_from_udev() → DeviceInfo (caller-owned)
  → LinuxDeviceManager caches its own copy of each (2.5.0)
```

### Hotplug Monitoring
```
AF_NETLINK socket (group 2 = udevd, or 1 = kernel; SO_PASSCRED)
  → ppoll() → recvmsg() → _udev_msg_trusted() (whole, multicast to the
    bound group, uid-0 SCM_CREDENTIALS; kernel: nl_pid 0)
  → _udev_msg_payload() (udev group: libudev header) → parse into the
    scratch arena (one 512 KiB freelist block) → dropped for free unless
    a listener will get it
  → UdevEvent → udev_event_to_device_event() → DeviceEvent
  → udev_monitor_run: listener fn(event)
    linux_dm_run_monitor: linux_dm_handle_event(mgr, event) → cache
    update, with the mount state from /proc/self/mountinfo (2.5.2) → the
    manager's listeners
```

### Mount Operation
```
validate_mount_point() → pin the target (parent opened O_NOFOLLOW per
  component, leaf made and opened under it) → mount(165, source,
  /proc/self/fd/<fd>, fstype, flags, data)
  → auto-detect: try ext4, vfat, ntfs, iso9660, udf, exfat, btrfs, xfs, f2fs, erofs
  → EACCES / EROFS: retry read-only
  → update the manager's DeviceInfo (state=Mounted, mount_point=path)
    and send EK_MOUNTED to its listeners
```

## Struct Layouts

### DeviceInfo (168 bytes) — `src/core.cyr`
```
 0: id              8: dev_path        16: sys_path
24: class           32: state           40: label
48: vendor          56: model           64: serial
72: fs_type         80: mount_point     88: size_bytes
96: capabilities   104: detected_at    112: uid
120: gid           128: mode           136: usb_vendor_id
144: usb_product_id 152: partition_table 160: properties
```

### DeviceEvent (56 bytes) — `src/event.cyr`
```
 0: device_id       8: device_class    16: kind
24: dev_path        32: timestamp       40: extra
48: device_info
```

### UdevEvent (48 bytes) — `src/udev.cyr`
```
 0: action           8: sys_path        16: dev_path
24: subsystem       32: dev_type        40: properties
```

## Syscall Map

yukti issues no raw syscall numbers. Every kernel call goes through one of
three routes, and each resolves the number per target at compile time:

- a stdlib `sys_*` wrapper (`lib/syscalls*.cyr`);
- a portable `x*` / `file_*` helper (`lib/io.cyr`);
- a `_yk_*` bridge in `src/syscalls.cyr`, used where agnos lacks the
  wrapper or has a different ABI.

There is no exception: `_yk_ppoll`, the last raw call, became the stdlib's
`sys_ppoll` in 2.3.17, and CI allows no `syscall()` site.

The x86_64 column below is for auditing (strace, seccomp allowlists). On
aarch64, cycc renumbers each call through ESYSXLAT.

| Operation | yukti calls | Linux wrapper | x86_64 | agnos |
|-----------|-------------|---------------|--------|-------|
| mount | `_yk_mount` | `sys_mount` | 165 | -ENOSYS (agnos `sys_mount` is a 0-arg stub) |
| unmount | `_yk_umount2` | `sys_umount2` | 166 | -ENOSYS |
| ioctl (optical, eject, BLKSSZGET) | `sys_ioctl` | `sys_ioctl` | 16 | -38 from the stdlib peer |
| socket (netlink, TCP probe) | `sys_socket` | `sys_socket` | 41 | -38 from the stdlib peer for netlink (TCP is real; the probe stops at `fd_set_nonblocking`, -38) |
| connect (TCP probe) | `sys_connect` | `sys_connect` | 42 | not reached |
| bind (netlink) | `sys_bind` | `sys_bind` | 49 | not reached |
| setsockopt (netlink: SO_PASSCRED, SO_RCVBUF) | `sys_setsockopt` | `sys_setsockopt` | 54 | -38 from the stdlib peer |
| recvmsg (netlink, with SCM_CREDENTIALS; 2.5.0) | `_yk_recvmsg` | `sys_recvmsg` | 47 | -ENOSYS (and on every non-Linux target) |
| ppoll (netlink) | `sys_ppoll` | `sys_ppoll` | 271 | -38 from the stdlib peer |
| statfs (usage) | `_yk_statfs` | `sys_statfs` | 137 | statfs #103 |
| lstat (existence checks) | `_yk_lstat` | `sys_fstatat(AT_FDCWD, …, AT_SYMLINK_NOFOLLOW)` | 262 | lstat #102 |
| open / mkdir / rmdir under a pinned dir (mount target, 2.4.1) | `_yk_open_dir` / `_yk_openat_dir_nofollow` / `_yk_mkdirat` / `_yk_rmdirat` | `sys_openat` / `sys_mkdirat` / `sys_unlinkat` | 257 / 258 / 263 | -ENOSYS |
| stat (permissions) | `_yk_stat` | `sys_stat` | 4 | stat #33 |
| mkdir / rmdir / unlink | `_yk_mkdir` / `xrmdir` / `xunlink` | `sys_mkdir` / `sys_rmdir` / `sys_unlink` | 83 / 84 / 87 | #9 / #10 / #30 |
| lseek (partition tables) | `xlseek` | — | 8 | #58 |
| open | `_yk_open` / `_yk_read_file` | `sys_open` | 2 | #7 (O_* → AO_*) |
| close / read / write | `sys_close` / `sys_read` / `sys_write` | same | 3 / 0 / 1 | #6 / #5 / #1 |
| clock_gettime | `clock_epoch_secs` (`lib/chrono.cyr`) | — | 228 | time_unix #46 |
| getdents64 | `_yk_dir_list` (`dir_list`, `lib/fs.cyr`) | — | 217 | getdents #29 |

On Windows a `/`-rooted path is rooted on the current drive, so the `_yk_*`
path calls (2.5.1: open, read, stat, readlink, mkdir, list, is-a-directory)
answer one in `/proc`, `/sys`, `/run` or `/dev` as a missing file, without
opening it. Any other path, such as a fixture root, is passed on.

On agnos, the `x*` helpers and the statfs / lstat bridges pass an explicit
path length, because agnos path syscalls are `(path, pathlen, …)`.
