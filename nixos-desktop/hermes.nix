{ hermes-agent, pkgs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
in
{
  # https://hermes-agent.nousresearch.com/docs/getting-started/nix-setup#minimal-configuration
  services.hermes-agent = {
    enable = false;
    # No-op while enable = false (the whole module is `mkIf cfg.enable`). Left
    # off on purpose: when active it also exports HERMES_HOME=/var/lib/hermes/.hermes
    # system-wide, which would point interactive shells away from ~/.hermes
    # (the state dir the desktop app uses).
    addToSystemPackages = true;
  };

  environment.systemPackages = [
    # `hermes` / `hermes-acp` CLI (packages.default = "full"). The desktop
    # package ships only the `hermes-desktop` launcher; the agent runtime it
    # spawns lives in a private hermes-agent-env that is prepended to PATH only
    # for the desktop's own child processes, so interactive shells never see
    # `hermes` unless it is listed here. Same store path the desktop already
    # depends on, so this adds no build.
    hermes-agent.packages.${system}.default

    # hermes-desktop
    # you can also run without install:
    # nix run github:NousResearch/hermes-agent#desktop
    hermes-agent.packages.${system}.desktop
  ];
}
