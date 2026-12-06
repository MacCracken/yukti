# `DH_SIZE` collides with goonj's in a shared namespace

**Status:** ✅ **RESOLVED upstream by goonj 2.3.2** (2026-11-15). No yukti change. Verified at yukti 2.4.0 (2026-12-06). See [Resolution](#resolution). Archived.
**Placement:** 2.4.0 (verification only).
**Discovered:** 2026-11-08, during dhvani 2.3.1's dependency audit, from the compiler's duplicate-symbol warning.
**Severity:** Low for yukti itself. The corruption lands in goonj: see the companion filing.
**Affects:** yukti 2.3.18 (tag `2.3.18`, `3efbba9`, also `main`) with goonj 2.3.1 (`3de2e3c`), built with cyrius 6.7.18. yukti 2.3.11 and goonj 2.0.5 carry the same two values.
**Companion filing:** goonj `docs/development/issues/2026-11-08-dh-size-collides-with-yukti-heap-overrun.md`. One rename closes both.

## Summary

`src/core.cyr:207` sets `DH_SIZE = 24` in `enum DeviceHealthField`. goonj's `src/dhvani.cyr` sets `DH_SIZE = 88` in `enum DhvaniLayout`. Cyrius bundles share one flat namespace, and a redefined enum member takes the last definition at every use, so whichever bundle is included last sets the value for both.

```
warning:lib/yukti.cyr:713:17: duplicate symbol 'DH_SIZE' redefined with conflicting value (last definition wins)
```

## What each include order does

| Include order | Bytes reserved for the `DhvaniIr` (gap to the next `alloc`) | Unrelated write changes `rt60[7]` |
|---|---|---|
| dhvani 2.3.1 unit (all deps) | **24** | **yes** |
| goonj, then yukti | **24** | **yes** |
| goonj alone | 88 | no |
| yukti, then goonj | 88 | no |

- **goonj first, yukti last (dhvani's order):** yukti's `alloc(DH_SIZE)` at `src/device.cyr:193` is correct at 24. goonj's constructor gets 24 where it needs 88 and overruns by 64 bytes.
- **yukti first, goonj last:** goonj is correct. yukti reserves 88 bytes for its 24-byte `DeviceHealth`, which wastes 64 bytes and is otherwise harmless.

## What is asked of yukti

Probably nothing, if goonj takes the rename, which is the recommended fix: yukti ships inside the cyrius stdlib snapshot, so a change here reaches consumers only after a toolchain re-vendor.

It is filed here so the collision is on record on both sides. `DH_` is a short, generic prefix for a public layout enum in a flat namespace. If goonj's rename does not land, renaming this family (for example to `YK_DH_*`, 10 uses in `src/core.cyr` and `src/device.cyr`) also closes it.

The repro is in the companion filing.

## Resolution

goonj took the rename, so yukti changes nothing. goonj 2.3.2 (tagged, 2026-11-15) renamed its layout enum to `DHVANI_IR_*` (`DHVANI_IR_SIZE = 88`) and marked the companion filing fixed. yukti's `DH_*` family stays as it is: it lives in `src/core.cyr`, the kernel-safe subset the AGNOS kernel reads through `dist/yukti-core.cyr`, so a rename would be a breaking change for the kernel and every userland consumer, made to fix a collision the other side has already removed.

Verified at yukti 2.4.0, cyrius 6.7.18:

- **Compiled in dhvani's include order** (hisab 3.5.0, goonj, then the yukti 2.4.0 bundle, in one unit):
  - goonj 2.3.1: `warning:lib/yukti.cyr:713:17: duplicate symbol 'DH_SIZE' redefined with conflicting value (last definition wins)`. That is the filed warning, reproduced.
  - goonj 2.3.2: no warning of any kind. `alloc(DH_SIZE)` leaves a 24-byte gap to the next `alloc`, yukti's `DeviceHealth` size.
- **Name scan.** yukti's `src/` declarations (enum members, top-level `var` / `fn` / `const`) against goonj's `dist/goonj.cyr`:
  - goonj 2.3.1 shares exactly one name with yukti, `DH_SIZE`.
  - goonj 2.3.2 shares none.

The structural point stands: `DH_` is a short prefix in a flat namespace. yukti's guard against this class is CI's stdlib-name gate, but that gate covers the stdlib folds only, not every first-party bundle a consumer might pair yukti with. goonj is not a cyrius stdlib fold.
