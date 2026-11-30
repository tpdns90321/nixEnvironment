{ inputs, ... }:

{
  nixpkgs = let config = { allowUnfree = true; }; in {
    inherit config;
    overlays = [
      (final: prev: let
        unstablePkgs = (import inputs.nixpkgs_unstable {
          inherit config;
          system = final.stdenv.hostPlatform.system;
        });
      in {
        vscode-with-extensions = unstablePkgs.vscode-with-extensions;
        # coding agents track unstable; everything else stays on stable to keep binary-cache hits
        codex = unstablePkgs.codex;
        claude-code = unstablePkgs.claude-code;
        pi-coding-agent = unstablePkgs.pi-coding-agent;
      })
      inputs.nix-vscode-extensions.overlays.default
    ];
  };
}
