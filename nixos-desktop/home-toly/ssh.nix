{
  programs.ssh = {
    enable = true;
    matchBlocks."toly.is-cool.dev" = {
      hostname = "toly.is-cool.dev";
      user = "toly";
      port = 12022;
    };
  };
}
