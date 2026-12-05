{
  description = "Flake for NixOS + home-manager from this repo";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Last revision with popcorntime 0.5.1, isolated so no other package is
    # downgraded. Its Electron 6 exception is scoped to this package set.
    nixpkgs-popcorntime.url = "github:NixOS/nixpkgs/42c32c95bf7aba84e28626448999fabe0dd18b44";
    # git+https instead of `github:` so the source is fetched via the git
    # protocol: `github:` downloads a tarball through codeload.github.com,
    # where Nix cannot send the access token on redirect and shared VPN
    # exit IPs get 429ed.
    hermes-agent.url = "git+https://github.com/NousResearch/hermes-agent";
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    flake-utils.url = "github:numtide/flake-utils";
    sops-nix.url = "github:Mic92/sops-nix";
    secrets.url = "git+ssh://git@github.com/Tolyandre/dotfiles-secrets.git";
    elo.url = "github:tolyandre/elo";
    # Stage is pinned to the git tag `stage`; move the tag and
    # `nix flake update elo-stage` to deploy a different commit to stage.
    elo-stage.url = "github:tolyandre/elo/stage";
    # AI agent tools (zcode etc). Consumed via overlays.shared-nixpkgs in
    # home-toly so packages build against our nixpkgs instead of theirs.
    llm-agents.url = "github:numtide/llm-agents.nix";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      nixpkgs-popcorntime,
      home-manager,
      flake-utils,
      sops-nix,
      secrets,
      elo,
      elo-stage,
      hermes-agent,
      llm-agents,
      ...
    }:
    let
      system = "x86_64-linux";

      # Inject CONTAINER_HOST into FHS environments (vscode.fhs,
      # appimage-run/agents) so the `docker`/`podman` CLIs route to the host
      # rootless podman socket instead of running podman locally (which can't
      # work — /run/wrappers is nosuid inside FHS envs). See
      # nixos-desktop/podman.nix for the full rationale. Applied to BOTH the
      # stable system nixpkgs (via the nixpkgs.overlays in that module) and to
      # the `unstable` import here, so unstable.vscode.fhs is covered too.
      fhsContainerHostOverlay = _: prev: {
        buildFHSEnv =
          args:
          prev.buildFHSEnv (
            args
            // {
              extraBwrapArgs = (args.extraBwrapArgs or [ ]) ++ [
                "--setenv CONTAINER_HOST unix:///run/user/1000/podman/podman.sock"
              ];
            }
          );
      };
    in
    {
      devShells.${system}.default = nixpkgs.legacyPackages.${system}.mkShell {
        packages = [ nixpkgs.legacyPackages.${system}.python3 ];
      };

      nixosConfigurations = {
        nixos-desktop = nixpkgs.lib.nixosSystem {
          modules = [
            { nixpkgs.hostPlatform = system; }

            # make sops available for configuration and modules
            sops-nix.nixosModules.default

            # main system configuration (will be called with module args)
            ./nixos-desktop/configuration.nix

            #elo-web-service backend module (multi-instance) + static frontend builder
            elo.nixosModules.default
            elo.nixosModules.frontend

            hermes-agent.nixosModules.default

            # home-manager provided module
            home-manager.nixosModules.home-manager
          ];

          specialArgs = {
            secrets = secrets;
            inherit
              elo
              elo-stage
              hermes-agent
              llm-agents
              ;
            unstable = import nixpkgs-unstable {
              localSystem = system;
              config.allowUnfree = true;
              overlays = [ fhsContainerHostOverlay ];
            };
            popcorntime =
              (import nixpkgs-popcorntime {
                localSystem = system;
                config.permittedInsecurePackages = [ "popcorntime-0.5.1" ];
              }).popcorntime;
          };
        };
      };
    };
}
