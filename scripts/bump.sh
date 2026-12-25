#!/usr/bin/env bash
# Move one package to upstream's newest version, then build it and whatever is
# built on top of it. Changes nothing when it is already current. The hourly job
# runs this for every package; run it by hand the same way.
set -euo pipefail
cd "$(dirname "$0")/.."

package=${1:?usage: scripts/bump.sh <package>}
file=pkgs/$package.nix

nix_update() {
  nix run --inputs-from . nixpkgs#nix-update -- --flake --override-filename "$file" "$@" "$package"
}

npm_latest() {
  curl -fsSL "https://registry.npmjs.org/$1/latest" | jq -er .version
}

# cua-driver shares its repo with other products, and upstream tags versions it
# never publishes. So take the newest release that has both files this package
# needs and that upstream has not withdrawn.
cua_driver_latest() {
  local releases withdrawn
  releases=$(curl -fsSL ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} \
    "https://api.github.com/repos/trycua/cua/releases?per_page=100")
  withdrawn=$(curl -fsSL https://raw.githubusercontent.com/trycua/cua/main/.github/release-state/cua-driver-rs-withdrawn-versions)
  jq -er --arg withdrawn "$withdrawn" '
    [ .[]
      | select(any(.assets[].name; endswith("-darwin-arm64.tar.gz")))
      | select(any(.assets[].name; endswith("-skills.tar.gz")))
      | .tag_name | capture("^cua-driver-rs-v(?<version>[0-9.]+)$").version
    ]
    - ($withdrawn | split("\n") | map(split(" ")[0]))
    | max_by(split(".") | map(tonumber))
  ' <<<"$releases"
}

# nix-update moves the version and the hash of src. Some packages fetch a second
# file at the same version: refresh the hash of that attribute too.
refresh_hash() {
  local old_hash url new_hash content
  old_hash=$(nix eval --raw ".#$package.$1.outputHash")
  url=$(nix eval --raw ".#$package.$1.url")
  new_hash=$(nix hash convert --hash-algo sha256 --to sri "$(nix-prefetch-url "$url")")
  content=$(<"$file")
  printf '%s\n' "${content//"$old_hash"/$new_hash}" >"$file"
}

# Most packages follow their GitHub releases, which nix-update finds itself.
case $package in
  claude-code)
    version=$(curl -fsSL https://downloads.claude.ai/claude-code-releases/latest)
    nix_update --version "$version"
    ;;
  codex)
    version=$(npm_latest @openai/codex)
    nix_update --version "$version"
    ;;
  cua-driver)
    version=$(cua_driver_latest)
    nix_update --version "$version"
    ;;
  dash-mcp-server)
    nix_update --version branch
    ;;
  markit)
    nix_update --version-regex '^v([0-9].*)$'
    ;;
  markitdown)
    version=$(curl -fsSL https://pypi.org/pypi/markitdown/json | jq -er .info.version)
    nix_update --version "$version"
    ;;
  pi-coding-agent)
    version=$(npm_latest @earendil-works/pi-coding-agent)
    nix_update --version "$version" --src-only
    ;;
  *)
    nix_update
    ;;
esac

if git diff --quiet HEAD -- "$file"; then
  exit 0
fi

builds=(".#$package")
case $package in
  cua-driver)
    refresh_hash skills
    ;;
  herdr)
    refresh_hash piIntegration
    ;;
  pi-coding-agent)
    # The npm dependencies are fetched from the patched source, which contains
    # the pi-ai release, so their hash comes last.
    refresh_hash piAiRelease
    nix_update --version skip --no-src
    builds+=(".#pi-web-search")
    ;;
  qmd)
    # Its Bun dependencies are generated from the new version's bun.lock.
    src=$(nix build .#qmd.src --no-link --print-out-paths)
    nix run --inputs-from . bun2nix -- -l "$src/bun.lock" -o pkgs/generated/qmd-bun2nix.nix
    ;;
esac

nix build --no-link -L "${builds[@]}"
