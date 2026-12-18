# A native Windows (PE) build reads the drive-relative `/proc/self/mountinfo`, `/proc/mounts` and `/sys/…` — another local user's plant answers the mount and block-device queries

**Status:** ✅ **RESOLVED in 2.5.1** (2026-12-18), cyrius 6.7.21. Measured 2026-12-13 against yukti 2.5.0 (`f375fea`), on cass with the files planted. See [Resolution](#resolution-251). Archived.
**Placement:** yukti's next patch release (after 2.5.0) — the user places it.
**Discovered:** 2026-12-13, by cyrius 6.7.20's review of its Windows path rule (its w4lib lane, wine's file trace); the plant
measured on cass (Windows 11). Reported to this repo by the cyrius session; cyrius vendors this repo's release byte-identical
and refolds the fix once it is released here.
**Severity:** Medium — a silent wrong value: another local user's files become a Windows program's mount and block-device
data. On Windows a `/`-rooted path is rooted on the CURRENT drive, and `C:\` lets any local user create `C:\proc`,
`C:\sys`, `C:\run`; the native PE build reads them as Linux kernel files.

## Resolution (2.5.1)

Every path in `src/` goes to the stdlib through a `_yk_*` call in
`src/syscalls.cyr` (`_yk_open`, `_yk_read_file`, `_yk_stat`, `_yk_lstat`,
`_yk_readlink`, `_yk_mkdir`, `_yk_is_dir`, `_yk_file_exists`,
`_yk_dir_list`, `_yk_dir_list_checked`). Their `CYRIUS_TARGET_WIN` arm
answers a path in `/proc`, `/sys`, `/run` or `/dev` as Linux answers a
missing file and opens nothing. That covers the sites below and the same
shape in audio, device, gpu, linux, optical and partition.

- **The program too.** `/usr/bin/udevadm` was started the same way: on cass a
  program planted at `C:\usr\bin\udevadm` ran. Those calls are compiled out
  of a Windows build.
- **One seam, not an arm per site.** The readers also take a caller's own
  root, which must keep working on Windows, so they stay in the PE build and
  refuse the system trees at run time. The path strings are therefore still
  in the PE image; nothing opens them.
- **Measured.** The repro below on cass, same plant: 2.5.0 prints
  `mount point: /planted-by-another-user`, 2.5.1 `mount point: none`.
  `tests/tcyr/yukti_system_paths.tcyr` with `/proc`, `/sys`, `/run`, `/dev`
  and `/usr` all planted there: 2.5.0 18 passed, 22 failed; 2.5.1 40 passed.
  Under wine's file and process trace 2.5.0 names a `/`-rooted path 1,346
  times, 2.5.1 never. CI runs both checks.

The row in cyrius's own gate and its guide text are cyrius's, at the refold.

## Repro

Built from the 6.7.20 w4lib lane tree (the vendored yukti 2.5.0, `lib/yukti.cyr` == yukti `2.5.0` @ `f375fea`; the
same lines are in upstream `src/storage.cyr` :968 / :970 / :973 / :1784 / :1825, `src/network.cyr` :405,
`src/udev.cyr` :709):

```cyr
include "lib/yukti.cyr"
alloc_init();
var r = find_mount_point("/dev/sda1");
if (r == 0) { syscall(SYS_WRITE, 1, "mount point: none\n", 18); }
else {
    syscall(SYS_WRITE, 1, "mount point: ", 13);
    syscall(SYS_WRITE, 1, str_data(r), str_len(r));
    syscall(SYS_WRITE, 1, "\n", 1);
}
syscall(SYS_EXIT, 0);
```

`CYRIUS_TARGET_WIN=1 build/cycc < yk2.cyr > yk2.exe` (probe copy:
`/home/macro/.cache/c6/s6720/w4lib/fix/fold/yk2.cyr`). On cass (real Windows 11, run from `C:\cyrius-tests\w4lib_fix`):

```
(no plant)                                                   mount point: none
(planted C:\sys\class\block\sda1\dev = "8:1" and
 C:\proc\self\mountinfo = "36 25 8:1 / /planted-by-another-user rw,relatime shared:1 - ext4 /dev/sda1 rw")
                                                             mount point: /planted-by-another-user
```

(the plant removed and checked gone). Under `WINEDEBUG=trace+file wine yk.exe` the review's probe
(`/home/macro/.cache/c6/s6720/w4lib/review/rev/yk/yk.cyr`) makes `CreateFileW L"/proc/self/mountinfo"` and
`CreateFileW L"/sys/class/block/sda1/dev"` — wine maps those to the Linux HOST's own files, so under wine a Windows
program reads the Linux host's mount table.

## Where

lib/yukti.cyr (upstream `src/storage.cyr`, `src/network.cyr`, `src/udev.cyr`): `_mountinfo_scan("/proc/self/mountinfo",
…)` (find_mount_point, the udev path, the eject plan), `_mount_stream("/proc/mounts", …)` (find_mount_point's
fallback, network_list_mounted), `_blk_majmin("/sys", …)` (`/sys/class/block/<name>/dev`), `_eject_plan("/sys",
"/proc/self/mountinfo", disk)`, `/run/udev/data`, `/proc/self/fd/`. yukti has one `CYRIUS_TARGET_WIN` guard, in its
partition code; none of these has one.

## Acceptance

Upstream yukti gives each of these sites a `CYRIUS_TARGET_WIN` arm that answers what a missing file answers on
Linux (no mount found / no device number / an empty list), opening nothing, with the Linux body compiled out of PE
(a12's rule, `docs/guides/cyrius-guide.md` "Accounts and the other Linux system files"); a yukti patch release is
re-vendored byte-identical into `lib/yukti.cyr` (`docs/ecosystem.md` row). A PE build of the repro above prints
`mount point: none` on cass with the plant in place, and `WINEDEBUG=trace+file` shows no `/`-rooted CreateFileW;
a row in `tests/gates/platform/pe_no_drive_root_system_files.sh` (its R7 trace probe gains yukti's entries) and the
guide / platform-status text drops yukti from its "except" clause.
