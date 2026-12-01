# PROJECT KNOWLEDGE BASE

**Generated:** 2026-09-28
**Commit:** 5394931
**Branch:** main

## OVERVIEW

Personal Nix flake for macOS, NixOS, WSL, Raspberry Pi, containers, and a k3s self-hosting cluster. Core stack: Nix flakes, nix-darwin, Home Manager, sops-nix, Helmfile, and local Helm charts.

## STRUCTURE

```
nixEnvironment/
|-- flake.nix                  # all darwin, nixos, and home-manager outputs
|-- common/                    # shared packages and Home Manager programs
|-- hosts/                     # machine-specific modules and hardware files
|-- darwin/                    # nix-darwin system and Homebrew/App Store glue
|-- nixos/                     # shared NixOS desktop/server baseline
|-- linux_desktop/             # shared Linux desktop settings and Sway VNC helper
|-- standalone/                # Home Manager for WSL and non-NixOS users
|-- containers/                # Podman and compose service helpers
|-- k3sCluster/                # k3s, DRBD/NFS, Helmfile, and service charts
\-- tasks/                     # agent lessons
```

## WHERE TO LOOK

| Task | Location | Notes |
| --- | --- | --- |
| Add or rename a flake output | `flake.nix` | Keep host names aligned with `hosts/<name>/` modules. |
| Add shared CLI tools | `common/packages.nix` | Read `common/AGENTS.md` for package/program contracts. |
| Add desktop GUI tools | `common/packages_desktop.nix` | Desktop-only layer gated by `isDesktop`. |
| Change common shell/editor config | `common/home-manager.nix` | Imported by Darwin, NixOS, and standalone flows. |
| Add macOS system behavior | `darwin/` | Homebrew casks/brews/App Store values come through flake special args. |
| Add NixOS baseline behavior | `nixos/` | Shared OS services, Sway, PipeWire, packages, users. |
| Add a host | `hosts/<host>/`, `flake.nix` | Pair `default.nix` with hardware config when NixOS. |
| Work on k3s services | `k3sCluster/` | Read its child AGENTS.md first. |
| Change service chart templates | `k3sCluster/charts/AGENTS.md` | Maps local and upstream split releases. |
| Change coding-agent package source | `common/default.nix` | Coding agents (`codex`, `claude-code`, `pi-coding-agent`) come from the `nixpkgs_unstable` overlay; other packages stay on stable. |
| Record durable corrections | `tasks/lessons.md` | Only record concrete repeat-prone lessons. |

## CODE MAP

| Symbol | Type | Location | Refs | Role |
| --- | --- | --- | --- | --- |
| `darwinConfigurations.kang-macbook-air` | flake output | `flake.nix:45` | unmeasured | Apple Silicon nix-darwin system. |
| `homeConfigurations` | flake output | `flake.nix:73` | unmeasured | `kang-x86_64-linux` and `kang-aarch64-linux` standalone homes. |
| `nixosConfigurations` | flake outputs | `flake.nix:85` | unmeasured | Explicit x86_64 and aarch64 hosts. |
| `packages` | flake output | `flake.nix:188` | unmeasured | Per-Linux-system images and home activation package. |
| `tui-only` | image output | `flake.nix:193` | unmeasured | Terminal-only NixOS image. |
| `microvm-nixos` | image output | `flake.nix:213` | unmeasured | Disk image from a NixOS evaluation. |
| `kang-homemanager` | package output | `flake.nix:232` | unmeasured | Standalone activation package. |

## CONVENTIONS

- This repo passes host-specific knobs through flake `specialArgs` / `extraSpecialArgs`: `inputs`, `additionalPackages`, `isDesktop`, `user`, and platform-specific app lists.
- Package additions are strings only when they flow through `additionalPackages` and are resolved as `pkgs.${name}`; direct package expressions belong in the package list file.
- Host directories generally use underscores while flake IDs use hyphens; consult imports rather than deriving names (`stay_GMK` differs in case).
- `CLAUDE.md` delegates to `AGENTS.md`; keep root guidance complete enough for Claude-compatible agents.
- Secret-like files exist in-tree. Do not print, normalize, or replace secret contents while doing unrelated work.

## ANTI-PATTERNS (THIS PROJECT)

- Do not move host-specific settings into `common/` unless every consuming platform should inherit them.
- Do not add desktop packages to the base package layer; keep GUI-heavy packages behind `isDesktop`.
- Do not add Rust-heavy tools to the unstable overlay; uncached unstable builds compile from source.
- Do not remove sops-nix wiring when touching hosts or k3s modules.
- Do not flatten `k3sCluster/charts/` values/secrets into `helmfile.yaml`; release-local files are intentional.

## UNIQUE STYLES

- Nix modules are small and import-oriented; `flake.nix` is the composition hub.
- Infrastructure is personal but multi-platform: prefer explicit host entries over clever discovery.
- Kubernetes services mix local Helm charts and upstream releases with release-local configuration.
- Lessons are dated one-line issue-to-fix entries.

## COMMANDS

```bash
nix flake check
nix flake show
./setup_mac.sh
sudo nixos-rebuild switch --flake .#<hostname>
home-manager switch --flake .#kang-x86_64-linux
cd k3sCluster && helmfile sync
```

## NOTES

- Flake inputs currently follow Nixpkgs, nix-darwin, and Home Manager 26.05 release branches.
- Code map comes from Nix LSP document symbols; reference lookup failed and workspace-symbol lookup exited. Reference centrality is unmeasured; ast-grep was unavailable.
- `tasks/` is checkout-local guidance, excluded from Git here.
- The Hermes chart under `k3sCluster/charts/hermes-agent/chart` is also a nested Git boundary.
