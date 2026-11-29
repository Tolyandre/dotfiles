{
  pkgs,
  llm-agents,
  ...
}:
{
  imports = [
    ./dosbox.nix
    ./firefox-russian-cert.nix
    ./git.nix
    ./packages.nix
    ./podman.nix
  ];

  # home-manager собирает собственный экземпляр nixpkgs, на который системный
  # nixpkgs.config.allowUnfree не распространяется. Нужно для unfree-пакетов в
  # home.packages (например jetbrains.idea).
  nixpkgs.config.allowUnfree = true;

  # kimi-code (llm-agents.nix) собирается pnpm_10, который nixpkgs помечает
  # insecure (список CVE). pnpm используется только на этапе сборки
  # хэш-зафиксированных исходников и не попадает в runtime-closure kimi.
  nixpkgs.config.permittedInsecurePackages = [ "pnpm-10.34.0" ];

  # Пакеты llm-agents.nix (zcode и др.) собираются против ЭТОГО же nixpkgs
  # (overlays.shared-nixpkgs), а не против собственного пина numtide —
  # библиотечные зависимости (gtk3, nss, ...) шарятся с системой и не тянут
  # второй экземпляр nixpkgs в closure. Сам Electron всё равно внутри .deb
  # (см. комментарий в packages.nix), pkgs.electron из nixpkgs не используется.
  nixpkgs.overlays = [ llm-agents.overlays.shared-nixpkgs ];

  home.stateVersion = "25.05";
}
