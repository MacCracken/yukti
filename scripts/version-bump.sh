#!/usr/bin/env bash
# Bump VERSION, regenerate the dist bundles, and list what is left of a
# release. 2.4.1 (audit I042): it printed "Tag and push" while leaving a tree
# the version and dist gates fail, and it accepted any string.
set -euo pipefail
[ $# -ne 1 ] && echo "Usage: $0 <major.minor.patch>" && exit 1
NEW_VERSION="$1"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if ! echo "$NEW_VERSION" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$'; then
    echo "ERROR: '$NEW_VERSION' is not major.minor.patch"; exit 1
fi
# The CHANGELOG's NEWEST heading must be this version: matching any heading
# accepted a historic one (version-bump.sh 2.3.2 exited 0).
TOP=$(grep -m1 -oE '^## \[[0-9]+\.[0-9]+\.[0-9]+\]' "$REPO_ROOT/CHANGELOG.md" | tr -d '#[] ')
if [ "$TOP" != "$NEW_VERSION" ]; then
    echo "ERROR: CHANGELOG.md's newest heading is [${TOP:-none}], not [$NEW_VERSION]. Write the entry first."
    exit 1
fi
# cyrius.cyml carries version = "${file:VERSION}" — VERSION is the only file to write.
echo "$NEW_VERSION" > "$REPO_ROOT/VERSION"
( cd "$REPO_ROOT" && cyrius distlib >/dev/null && cyrius distlib core >/dev/null )
echo "Bumped to ${NEW_VERSION}; dist/ regenerated with the new stamp."
echo "Before tagging: run the CI gates (dist sync, version consistency, tests) and commit VERSION + dist/."
