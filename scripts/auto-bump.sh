#!/usr/bin/env bash
# Bump every package, or the ones named, with one commit each. A package that
# cannot be updated or built goes back to its last good version and the rest
# carry on; the script then exits non-zero so that someone looks.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! git diff --quiet HEAD --; then
  echo "error: commit or undo your changes first; a failed bump resets the files" >&2
  exit 2
fi

system=$(nix eval --raw --impure --expr builtins.currentSystem)
if [[ $# -gt 0 ]]; then
  packages=("$@")
else
  IFS=' ' read -r -a packages <<<"$(nix eval --raw ".#packages.$system" --apply 'p: toString (builtins.attrNames p)')"
fi

failed=()
for package in "${packages[@]}"; do
  echo "==> $package"
  # bump.sh needs inherit_errexit, which macOS's Bash 3.2 lacks.
  if nix shell --inputs-from . nixpkgs#coreutils nixpkgs#bash -c timeout 10m ./scripts/bump.sh "$package"; then
    if ! git diff --quiet; then
      git commit --quiet --all -m "chore: bump $package to $(nix eval --raw ".#$package.version")"
    fi
  else
    echo "warn: $package could not be updated; it stays at $(git show "HEAD:pkgs/$package.nix" | grep -m 1 -oE '"[0-9][^"]*"')" >&2
    git checkout --quiet -- .
    failed+=("$package")
  fi
done

if [[ ${#failed[@]} -gt 0 ]]; then
  echo "error: not updated: ${failed[*]}" >&2
  exit 1
fi
