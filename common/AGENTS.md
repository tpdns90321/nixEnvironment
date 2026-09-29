# COMMON KNOWLEDGE BASE

## OVERVIEW

Shared package lists and Home Manager program settings consumed by Darwin, NixOS, and standalone outputs.

Existing domain guidance retained: package composition and program attrsets have different caller contracts.

## WHERE TO LOOK

| Task | Location | Notes |
| --- | --- | --- |
| Add base CLI/dev tools | `packages.nix` | Imported by desktop package layer and NixOS system packages. |
| Add desktop apps/tools | `packages_desktop.nix` | Wrap with `isDesktop`; imports `packages.nix` first. |
| Change shared shell/editor behavior | `home-manager.nix` | Merged into Darwin, NixOS, and standalone home configs. |
| Maintain custom Python package | `customPythonPackages.nix` | Keep overrides local to Python packaging. |
| Maintain custom Vim plugin | `customVimPlugins.nix` | Fed by flake inputs such as `copilot-vim` and `vim-rzip`. |
| Maintain pi coding agent package | `pi-coding-agent.nix`, `pi-coding-agent.json`, `pi-coding-agent-package-lock.json` | Prefer `../update-pi-coding-agent.sh`. |
| Adjust sandbox JSON | `pi-sandbox-json.nix` | Treat as agent/runtime config, not system package policy. |

## CONVENTIONS

- `packages_desktop.nix` always composes `packages.nix`; its non-desktop branch adds `qemu-utils`.
- Desktop packages include wrapped Helm and Helmfile sharing the helm-diff/helm-secrets plugin directory.
- `home-manager.nix` returns a programs attrset, not a complete Home Manager module.
- Darwin passes `isDesktop = true`; NixOS forwards the host flag into the shared program settings.
- Shell initialization uses `zsh.initContent` with `mkBefore`; Neovim config mixes Vimscript and Lua.
- Custom Vim plugins are enabled only for desktop configurations.
- Shared files should accept only the arguments already used by callers unless every import site is updated together.

## ANTI-PATTERNS

- Do not put macOS-only Homebrew, casks, or App Store apps here; those belong under `darwin/` and flake special args.
- Do not manually drift `pi-coding-agent.json` from its lock file.
- Do not treat commented coding-agent package entries as enabled installations.

## CHECKS

```bash
nix flake check
./update-pi-coding-agent.sh
```

The updater changes package metadata and builds the package; it is not a read-only lint command.
