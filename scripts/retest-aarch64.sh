#!/usr/bin/env bash
# retest-aarch64.sh — reproducer + regression guard for the
# cc5_aarch64 SIGILL bug documented in
#   docs/development/issues/archive/2026-04-19-cc5-aarch64-repro.md
#
# Cross-build every yukti target for aarch64, copy to a real
# aarch64 host, run each, report pass/fail. Every target first
# returned 0 on a Cortex-A72 Pi 4 at 2.4.0 (cyrius 6.7.18), which
# is when yukti began claiming native aarch64 Linux; run it before
# each release as the hardware regression guard.
#
# Usage:
#   scripts/retest-aarch64.sh [SSH_TARGET]
#
# Environment:
#   SSH_TARGET    default: pi (expects an alias in ~/.ssh/config
#                 pointing at an aarch64 Linux host with scp/bash).
#                 Override with any ssh-reachable target, e.g.
#                   scripts/retest-aarch64.sh runner@agnosarm.local
#   SSHPASS       if set + `sshpass` on PATH, used for password auth
#                 (do NOT export a real password into a shell rc;
#                 pass inline: `SSHPASS=... scripts/retest-aarch64.sh`)
#
# Exit codes:
#   0   every target ran and exited 0 on the aarch64 host
#   1   one or more targets crashed (SIGILL or other)
#   2   prerequisites missing (cc5_aarch64, ssh/scp, host unreachable)

set -e

SSH_TARGET="${1:-${SSH_TARGET:-pi}}"
REMOTE_DIR="/tmp/yukti-aarch64-retest-$$"

# SSH_OPTS: only relax host-key checking in the SSHPASS path. Under key
# auth we trust the user's ~/.ssh/config + known_hosts and keep the
# output clean (the "Permanently added" warning otherwise poisons the
# `uname -m` arch check below).
if [ -n "$SSHPASS" ]; then
    # LogLevel=ERROR (2.4.1, audit I041): the "Permanently added ... to the
    # list of known hosts" notice went to stderr, into the captured `uname -m`
    # output, so the SSHPASS path always failed its arch check.
    SSH_OPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=no -o LogLevel=ERROR"
else
    SSH_OPTS="-o BatchMode=yes"
fi

ssh_cmd() {
    if [ -n "$SSHPASS" ] && command -v sshpass >/dev/null 2>&1; then
        sshpass -e ssh $SSH_OPTS "$@"
    else
        ssh $SSH_OPTS "$@"
    fi
}
scp_cmd() {
    if [ -n "$SSHPASS" ] && command -v sshpass >/dev/null 2>&1; then
        sshpass -e scp $SSH_OPTS "$@"
    else
        scp $SSH_OPTS "$@"
    fi
}

echo "=== yukti aarch64 retest ==="
echo "  target: $SSH_TARGET"

# 1. Prerequisites
# The aarch64 backend was renamed cc5_aarch64 -> cycc_aarch64 in Cyrius 6.0.
# Accept either name, matching the same dual-name probe CI uses (see the
# "Cross-build aarch64" step in .github/workflows/ci.yml). Checking only the
# pre-6.0 name made this script exit 2 on every 6.x toolchain.
if [ ! -x "$HOME/.cyrius/bin/cycc_aarch64" ] && [ ! -x "$HOME/.cyrius/bin/cc5_aarch64" ]; then
    echo "  FAIL: no aarch64 backend in ~/.cyrius/bin"
    echo "         (looked for cycc_aarch64 (Cyrius 6.0+) and cc5_aarch64 (pre-6.0))"
    echo "  Install it (or copy from a cyrius source build) then retry."
    exit 2
fi

if ! ssh_cmd "$SSH_TARGET" 'uname -m' > /tmp/remote_arch.txt 2>&1; then
    echo "  FAIL: can't ssh to $SSH_TARGET"
    cat /tmp/remote_arch.txt
    exit 2
fi
remote_arch=$(cat /tmp/remote_arch.txt | tr -d '\r\n' | tail -c 20)
if [ "$remote_arch" != "aarch64" ]; then
    echo "  FAIL: $SSH_TARGET is $remote_arch, need aarch64"
    exit 2
fi
echo "  remote: aarch64 ok"

# 2. Cross-build every target
echo ""
echo "=== cross-build ==="
mkdir -p build
targets=()
for spec in \
    "src/main.cyr build/yukti-aarch64" \
    "programs/core_smoke.cyr build/core_smoke-aarch64" \
    "tests/tcyr/yukti.tcyr build/yukti-test-aarch64" \
    "tests/tcyr/yukti_alloc_reset.tcyr build/yukti-reset-test-aarch64" \
    "fuzz/fuzz_mount_table.fcyr build/fuzz_mount_table-aarch64" \
    "fuzz/fuzz_parse_uevent.fcyr build/fuzz_parse_uevent-aarch64" \
    "fuzz/fuzz_partition_table.fcyr build/fuzz_partition_table-aarch64"
do
    src=${spec% *}
    out=${spec#* }
    printf "  %-40s " "$out"
    if cyrius build --aarch64 "$src" "$out" > /tmp/build.log 2>&1; then
        echo "ok"
        targets+=("$out")
    else
        echo "BUILD FAIL"
        cat /tmp/build.log
        exit 1
    fi
done

# 3. Transfer + run
echo ""
echo "=== remote run ==="
ssh_cmd "$SSH_TARGET" "mkdir -p $REMOTE_DIR"
scp_cmd "${targets[@]}" "$SSH_TARGET:$REMOTE_DIR/" > /dev/null

fail=0
for bin in "${targets[@]}"; do
    name=$(basename "$bin")
    printf "  %-40s " "$name"
    # In REMOTE_DIR: the alloc_reset tests keep a database in the current
    # directory, and one that dies leaves it there.
    out=$(ssh_cmd "$SSH_TARGET" "cd $REMOTE_DIR && ./$name; echo __rc=\$?" 2>&1)
    rc=$(echo "$out" | sed -n 's/^__rc=//p' | tail -1)
    rc=${rc:-1}
    # 2.4.1 (audit I041): a test file must also REPORT a clean run, not only
    # exit 0: "N passed, 0 failed".
    is_test=0
    case "$name" in *-test-aarch64) is_test=1 ;; esac
    if [ "$rc" = "0" ] && [ $is_test -eq 1 ]; then
        if ! echo "$out" | grep -aqE '[0-9]+ passed, 0 failed'; then rc="no-summary"; fi
    fi
    if [ "$rc" = "0" ]; then
        if [ $is_test -eq 1 ]; then
            echo "ok ($(echo "$out" | grep -aoE '[0-9]+ passed, 0 failed' | tail -1))"
        else
            echo "ok"
        fi
    else
        echo "FAIL (exit=$rc)"
        echo "$out" | tail -3 | sed 's/^/      /'
        fail=1
    fi
done

# 4. Cleanup
ssh_cmd "$SSH_TARGET" "rm -rf $REMOTE_DIR" 2>/dev/null || true

echo ""
if [ $fail -eq 0 ]; then
    echo "=== PASS: every aarch64 target ran green on $SSH_TARGET ==="
    echo "  aarch64 Linux ships (since 2.4.0); this run is its hardware regression guard."
    exit 0
else
    echo "=== FAIL: aarch64 regression on $SSH_TARGET ==="
    echo "  aarch64 Linux ships since 2.4.0, so this is a release blocker. History:"
    echo "  docs/development/issues/archive/2026-04-19-aarch64-syscall-portability.md"
    echo "  docs/development/issues/archive/2026-04-19-cc5-aarch64-repro.md"
    exit 1
fi
