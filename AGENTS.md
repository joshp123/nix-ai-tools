---
written_by: ai
---

# nix-ai-tools

README.md explains how packages are added and how versions move. Read it first.

- `main` is installed every night on the machines that use it, so push only what
  builds.
- This repo is public: no usernames in paths, hostnames or secrets.
- `ai-stack` chooses which packages its tools bundle holds
  (`ai-tools/default.nix`). A package that no consumer uses doesn't belong here.
- Before pushing, build the bundle from the consuming repo against this checkout:

  ```bash
  cd ~/code/nix/nixos-config
  nix build .#ai-tools --override-input nix-ai-tools path:$HOME/code/nix/nix-ai-tools
  ```

  An override is for checking only. Never switch or install with one. The
  consumer's nightly job picks up `main` by itself.
