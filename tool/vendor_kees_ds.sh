#!/usr/bin/env bash
# Re-vendor the kees-ds Flutter package into packages/kees_ds at a release tag.
#   tool/vendor_kees_ds.sh v0.4.0
# Never edit packages/kees_ds by hand: change kees-ds, release it, then run this with the new tag.
set -euo pipefail
tag=${1:?usage: tool/vendor_kees_ds.sh <tag, e.g. v0.4.0>}
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$tag" git@github.com:KeesTucker/kees-ds.git "$tmp/kees-ds"
"$tmp/kees-ds/scripts/vendor.sh" flutter "$root/packages/kees_ds"
