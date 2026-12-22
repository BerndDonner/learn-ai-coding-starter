{
  description = "Boot.dev Sloperator development environment";

  inputs = {
    nixos-config.url = "github:BerndDonner/NixOS-Config";
    nixpkgs.follows = "nixos-config/nixpkgs";
    opencode.url = "github:anomalyco/opencode/v2.2.5";
  };

  outputs = { nixpkgs, nixos-config, opencode, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      python = pkgs.python313;

      # Work around the incorrect node_modules hash in the pinned OpenCode tag.
      # Remove this override when updating to an upstream fixed version.
      opencodeFixed = opencode.packages.${system}.default.overrideAttrs (old: {
        node_modules = old.node_modules.override {
          hash = "sha256-+GgLX4lq8fPOJVoDGp220uiCTLB0ZwrBkcNo36q9MZU=";
        };
      });

      # Keep uv as the Python package manager, but repair Linux wheels with
      # native ELF executables (Ruff and ty) for NixOS after each uv sync.
      uvSync = pkgs.writeShellScriptBin "uv-sync" ''
        set -euo pipefail

        if [ ! -f pyproject.toml ]; then
          echo "uv-sync: run this command from the project root (pyproject.toml missing)." >&2
          exit 1
        fi

        # Copy wheels instead of hardlinking them from the shared uv cache:
        # patchelf must never modify files that may be shared with the cache.
        export UV_LINK_MODE=copy
        "${pkgs.uv}/bin/uv" sync "$@"

        loader="$("${pkgs.patchelf}/bin/patchelf" --print-interpreter \
          "$("${pkgs.coreutils}/bin/readlink" -f "${python}/bin/python3.13")")"
        libdir="$("${pkgs.coreutils}/bin/dirname" "$loader")"

        for tool in ruff ty; do
          exe=".venv/bin/$tool"
          if [ ! -x "$exe" ]; then
            echo "uv-sync: $tool is not installed; skipping." >&2
            continue
          fi

          # Skip non-ELF wrappers and static executables: no ELF loader to fix.
          if ! current_loader="$("${pkgs.patchelf}/bin/patchelf" --print-interpreter "$exe" 2>/dev/null)"; then
            echo "uv-sync: $tool has no ELF interpreter; skipping."
            continue
          fi

          if [ "$current_loader" = "$loader" ]; then
            echo "uv-sync: $tool already uses the NixOS ELF loader."
            continue
          fi

          "${pkgs.patchelf}/bin/patchelf" \
            --set-interpreter "$loader" \
            --add-rpath "$libdir" \
            "$exe"
          echo "uv-sync: fixed NixOS ELF loader for $tool."
        done
      '';

      baseShell = nixos-config.lib.mkPythonDevShell {
        inherit pkgs;
        inputs = { inherit nixos-config nixpkgs; };
        checkInputs = [ "nixos-config" ];
        flakeLockPath = ./flake.lock;

        extraPackages = [
          python
          pkgs.git
          pkgs.uv
          pkgs.bun
          uvSync
          opencodeFixed
          nixos-config.packages.${system}.bootdev-cli
        ];

        # pytest, ruff and ty are installed from the project's uv.lock by
        # `uv-sync` (uv sync + NixOS ELF fix), not duplicated as Nix packages.
        message = "Boot.dev Sloperator development shell ready";
      };
    in {
      apps.${system}.smoke-test = nixos-config.lib.mkSmokeTest {
        inherit pkgs;
        command = [ "bash" "-ec" ''
          uv-sync --locked
          uv run --no-sync pytest
          uv run --no-sync ruff --version
          uv run --no-sync ty --version
          opencode --version
        '' ];
      };

      devShells.${system}.default = baseShell.overrideAttrs (old: {
        shellHook = (old.shellHook or "") + ''
          # Keep uv on the Nix-provided Python 3.13 interpreter.
          export UV_PYTHON="${python}/bin/python3.13"
          export UV_PYTHON_DOWNLOADS=never
          export UV_PYTHON_PREFERENCE=only-system
        '';
      });
    };
}
