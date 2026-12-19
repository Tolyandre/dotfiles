{ config, ... }:
{
  programs.ssh = {
    enable = true;
    matchBlocks."toly.is-cool.dev" = {
      hostname = "toly.is-cool.dev";
      user = "toly";
      port = 12022;
    };
  };

  # make ssh config a regular file owned by toly,
  # readable by OpenSSH both inside and outside the VS Code FHS environment
  home.activation.copySshConfig = config.lib.dag.entryAfter [ "linkGeneration" ] ''
    run install -m 600 "$HOME/.ssh/config" "$HOME/.ssh/config.hm-tmp"
    run mv -f "$HOME/.ssh/config.hm-tmp" "$HOME/.ssh/config"
  '';
}
