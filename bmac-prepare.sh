#!/usr/bin/env bash
# Checks out the submodules from their upstream repositories and applies the patches under patches/.
# Run it in a fresh clone before configuring the build. Running it again changes nothing.
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"

# .gitmodules keeps upstream's relative URLs. Git resolves them against this fork's owner, where the submodule
# repositories do not exist, so they are pointed at the owners they are relative to upstream.
git submodule init
git config -f .gitmodules --get-regexp '^submodule\..*\.url$' | while read -r key url; do
  case "$url" in
    ../../*) git config "$key" "https://github.com/${url#../../}" ;;
    ../*) git config "$key" "https://github.com/minecraft-linux/${url#../}" ;;
  esac
done
git submodule update --init --recursive

# A patch lives at patches/<submodule path>/<nn>-<name>.patch and is applied inside that submodule, in name order.
# One that reverses cleanly is already applied.
find patches -name '*.patch' | sort | while IFS= read -r patch; do
  dir="$(dirname "${patch#patches/}")"
  # In a folder that is not a submodule's root, git would apply the patch to whichever repository contains it.
  top="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null || true)"
  if [ -z "$top" ] || [ "$top" != "$(cd "$dir" && pwd -P)" ]; then
    echo "$patch: $dir is not the root of a submodule" >&2
    exit 1
  fi
  if git -C "$dir" apply --reverse --check "$root/$patch" 2>/dev/null; then
    continue
  fi
  git -C "$dir" apply "$root/$patch"
  echo "applied $patch"
done
