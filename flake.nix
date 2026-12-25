{
  description = "Nix packages for fast-moving AI tools";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    bun2nix.url = "github:nix-community/bun2nix";
  };

  outputs = { self, nixpkgs, bun2nix }:
    let
      lib = nixpkgs.lib;
      forAllSystems = lib.genAttrs [ "aarch64-darwin" "x86_64-linux" "aarch64-linux" ];

      mkPackageSet = final: prev: {
        claude-code = prev.callPackage ./pkgs/claude-code.nix {};
        codex = prev.callPackage ./pkgs/codex.nix {};
        pi-coding-agent = prev.callPackage ./pkgs/pi-coding-agent.nix { inherit (prev) path; };
        pi-autoresearch = prev.callPackage ./pkgs/pi-autoresearch.nix {};
        dash-mcp-server = prev.callPackage ./pkgs/dash-mcp-server.nix {};
        markit = prev.callPackage ./pkgs/markit.nix {};
        markitdown = prev.callPackage ./pkgs/markitdown.nix {
          python3Packages = import ./pkgs/markitdown-python-packages.nix {
            inherit (prev) ffmpeg-headless python3Packages;
          };
        };
        xcodebuildmcp = prev.callPackage ./pkgs/xcodebuildmcp.nix { nodejs = prev.nodejs_22; };
        qmd = prev.callPackage ./pkgs/qmd.nix {
          bun2nix = (nixpkgs.legacyPackages.${prev.stdenv.hostPlatform.system}.extend bun2nix.overlays.default).bun2nix;
        };
        herdr = prev.callPackage ./pkgs/herdr.nix {};
        cua-driver = prev.callPackage ./pkgs/cua-driver.nix {};
        pi-web-search = prev.callPackage ./pkgs/pi-web-search.nix {
          pi-coding-agent = final.pi-coding-agent;
        };
      };

      packagesFor = system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfreePredicate = pkg: lib.getName pkg == "claude-code";
          };
        in
        lib.filterAttrs (_: lib.meta.availableOn pkgs.stdenv.hostPlatform)
          (lib.fix (self: mkPackageSet self pkgs));
    in {
      packages = forAllSystems packagesFor;

      overlays.default = mkPackageSet;

      checks = self.packages;
    };
}
