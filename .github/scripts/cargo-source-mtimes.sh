#!/usr/bin/env bash
# Lets a restored cargo cache count as fresh for the DeepFilterNet shim's
# path dependencies.
#
# Cargo decides whether a path crate (dfshim's mute_df, and libDF from the
# DeepFilterNet submodule) is up to date by comparing its source files' mtimes
# with the build it has. A fresh checkout gives every file a new mtime, so
# after a cache restore cargo always recompiled libDF and then mute_df (thin
# LTO over the whole dependency tree), which took most of a cold build.
#
#   record <target-dir>  after a successful build: save the git blob of every
#                        tracked source file with the build it produced.
#   restore <target-dir> after the cache is restored: give each file whose blob
#                        still matches that record an old mtime, so cargo sees
#                        it as unchanged. Files that changed (or are new) keep
#                        the checkout's mtime, so cargo rebuilds what they feed.
#                        The record is then removed: a run that doesn't finish
#                        the build must not leave one describing it.
#
# Blobs come from the git index (`git ls-files -s`), so nothing is hashed and
# it works on shallow clones. Run from the repository root.
set -euo pipefail

mode=${1:?usage: $0 record|restore <cargo-target-dir>}
target_dir=${2:?usage: $0 record|restore <cargo-target-dir>}
# Inside mute_df's own build folder: rust-cache deletes loose files elsewhere
# in the target dir, but keeps this folder (cache-workspace-crates: true).
# The shim is built for the host triple (hook/build.dart's _rustTarget).
host=$(rustc -vV | sed -n 's/^host: //p')
record_dir="$target_dir/$host/release/build/mute_df"
record="$record_dir/source-blobs.txt"

# "<blob> <path>" for every file the shim's build can read.
list_sources() {
  local submodule=native/engine/third_party/deepfilternet
  git -c core.quotePath=false ls-files -s native/engine/dfshim |
    awk -F'\t' '{ split($1, f, " "); print f[2] " " $2 }'
  git -c core.quotePath=false -C "$submodule" ls-files -s |
    awk -F'\t' -v dir="$submodule/" '{ split($1, f, " "); print f[2] " " dir $2 }'
}

case "$mode" in
  record)
    mkdir -p "$record_dir"
    list_sources | LC_ALL=C sort > "$record"
    echo "Recorded $(wc -l < "$record") source blobs in $record"
    ;;
  restore)
    if [ ! -f "$record" ]; then
      echo "No source record in $record_dir; cargo will rebuild the path crates."
      exit 0
    fi
    unchanged=$(LC_ALL=C comm -12 "$record" <(list_sources | LC_ALL=C sort) | cut -d' ' -f2-)
    total=$(list_sources | wc -l)
    # Older than any cached build, so cargo treats these files as unchanged.
    if [ -n "$unchanged" ]; then
      printf '%s\n' "$unchanged" | tr '\n' '\0' | xargs -0 touch -t 200001010000
    fi
    echo "Unchanged since the cached build: $(printf '%s' "$unchanged" | grep -c . || true) of $total files"
    rm -f "$record"
    ;;
  *)
    echo "unknown mode: $mode (expected record or restore)" >&2
    exit 64
    ;;
esac
