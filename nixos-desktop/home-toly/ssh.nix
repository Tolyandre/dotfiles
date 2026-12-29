{ config, ... }:
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    # Home router (RouterOS), key-only: once a key is assigned, RouterOS
    # refuses SSH passwords. Host key pinned system-wide, see configuration.nix.
    settings."router" = {
      HostName = "192.168.89.1";
      User = "admin";
      IdentityFile = "~/.ssh/id_ed25519";
      IdentitiesOnly = "yes";
      PreferredAuthentications = "publickey";
    };
    settings."toly.is-cool.dev" = {
      HostName = "toly.is-cool.dev";
      User = "toly";
      Port = 12022;
    };
  };

  # make ssh config a regular file owned by toly,
  # readable by OpenSSH both inside and outside the VS Code FHS environment
  home.file.".ssh/config".force = true;
  home.activation.copySshConfig = config.lib.dag.entryAfter [ "linkGeneration" ] ''
    run install -m 600 "$HOME/.ssh/config" "$HOME/.ssh/config.hm-tmp"
    run mv -f "$HOME/.ssh/config.hm-tmp" "$HOME/.ssh/config"
  '';
}
