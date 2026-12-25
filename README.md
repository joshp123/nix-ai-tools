---
written_by: ai
---

# nix-ai-tools

AI command-line tools as Nix packages, moved to upstream's newest version every
hour. Built versions are in the public binary cache
`joshp123-nix-ai-tools.cachix.org`.

## Use

```bash
nix run github:joshp123/nix-ai-tools#pi-coding-agent
nix flake show github:joshp123/nix-ai-tools   # every package, per platform
```

From another flake, take `packages.<system>.<name>`, or add `overlays.default`
to your nixpkgs overlays.

## Add a package

1. Create `pkgs/<name>.nix`, with `meta.platforms` for the platforms it runs on.
2. Add it to `mkPackageSet` in `flake.nix`.
3. Run `./scripts/bump.sh <name>`. If nix-update can't find the newest version
   itself, add a case to that script.

CI and the hourly job then include it without further changes.

## How versions move

The hourly job (`.github/workflows/auto-bump.yml`) runs `scripts/auto-bump.sh`,
which runs `scripts/bump.sh` for each package: find the newest version, update
the hashes, build it. A bump that builds gets its own commit. One that doesn't is
undone, the package stays at its last good version, and the job ends red with a
`warn: <package> could not be updated` line. The other bumps are still pushed.

To move one package by hand, run `./scripts/bump.sh <name>` and commit. A new pi
is only taken if the current pi-web-search loads in it. If a pi release needs a
pi-web-search release that needs it back, run the script for `pi-coding-agent`,
let its last build fail, run it for `pi-web-search`, and commit both.

A push to `main` builds every package and uploads it to the cache
(`.github/workflows/ci.yml`).

---

[For AI agents](https://jjpcodes.com/agents/nix-ai-tools/)
