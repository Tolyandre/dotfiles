# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  config,
  pkgs,
  unstable,
  popcorntime,
  secrets,
  llm-agents,
  ...
}:
{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./appimage.nix
    ./amnezia/desktop.nix
    ./amnezia/netns.nix
    ./backup.nix
    ./caddy/caddy.nix
    ./camera.nix
    ./codex.nix
    ./dotnet/dotnet.nix
    ./elo-web-service.nix
    ./elo-stage.nix
    ./github-access-tokens.nix
    ./guacamole.nix
    ./hermes.nix
    ./immich.nix
    ./mission-center.nix
    ./navidrome.nix
    ./networking.nix
    ./nix-ld.nix
    ./ocis.nix
    ./opencode.nix
    ./open-webui.nix
    ./pay-respects.nix
    ./pipewire.nix
    ./podman.nix
    ./postgresql.nix
    ./router-syslog.nix
    ./shell.nix
    ./vm.nix
    ./vm-backup.nix
    ./happ/happ-module.nix
  ];

  # Bootloader.
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.grub = {
    enable = true;
    devices = [ "nodev" ];
    efiSupport = true;
    useOSProber = true;
    gfxmodeEfi = "1600x1200,auto";
    theme = pkgs.catppuccin-grub;
    extraEntries = ''
      menuentry "UEFI" {
        fwsetup
      }
    '';
  };

  boot.kernelParams = [
    "nvme_core.default_ps_max_latency_us=0"
    "quiet"
    "splash"
    # Fix Hogwarts Legacy
    "clearcpuid=umip"
  ];

  # Set your time zone.
  time.timeZone = "Europe/Samara";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "ru_RU.UTF-8";
    LC_IDENTIFICATION = "ru_RU.UTF-8";
    LC_MEASUREMENT = "ru_RU.UTF-8";
    LC_MONETARY = "ru_RU.UTF-8";
    LC_NAME = "ru_RU.UTF-8";
    LC_NUMERIC = "ru_RU.UTF-8";
    LC_PAPER = "ru_RU.UTF-8";
    LC_TELEPHONE = "ru_RU.UTF-8";
    LC_TIME = "ru_RU.UTF-8";
  };

  # Enable the X11 windowing system.
  # You can disable this if you're only using the Wayland session.
  services.xserver.enable = true;

  # Enable the KDE Plasma Desktop Environment.
  services.displayManager = {
    sddm.enable = true;
    autoLogin.enable = false;
    # autoLogin.user = "game";
  };
  services.desktopManager.plasma6.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us,ru";
    variant = "";
    # options = "grp:alt_shift_toggle";
    options = "grp:win_space_toggle";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  services.openssh = {
    enable = true;
    ports = [ 22 ];
    startWhenNeeded = true;
    settings = {
      PasswordAuthentication = false;
      AllowUsers = [ "toly" ];
      PermitRootLogin = "no";
    };
  };
  # SSH host key of the home router, pinned system-wide: a changed key is an
  # error instead of a prompt. Fingerprint and key are in mikrotik/README.md.
  programs.ssh.knownHosts."192.168.89.1".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFi21kAbRav5miJzuAhHTgoKvcOd+CyI5N09j4GFbSPV";
  services.fail2ban.enable = true;

  services.happ.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.toly = {
    isNormalUser = true;
    description = "Anatoley";
    extraGroups = [
      "networkmanager"
      "wheel"
      "pipewire"
    ];
    packages = with pkgs; [
      kdePackages.kate
      kdePackages.sddm-kcm # Configuration module for SDDM
    ];
  };

  users.users.game = {
    isNormalUser = true;
    description = "Game";
    extraGroups = [
      "pipewire"
    ];
    packages = with pkgs; [
      lutris
    ];
  };

  programs.firefox.enable = true;

  # Fix small cursor in Steam and games on 4K/HiDPI.
  # XCURSOR_SIZE alone often doesn't help (XWayland scaling quirks, games with
  # their own software cursor, the SDL2 HiDPI cursor bug). The reliable per-game
  # fix is gamescope: add to a game's Properties → Launch Options:
  #   gamescope -W 3840 -H 2160 -f -- %command%
  # XCURSOR_SIZE is still set inside Steam's FHS env (not globally) as a
  # baseline, so other apps keep their 24px cursor.
  programs.steam = {
    enable = true;
    package = pkgs.steam.override {
      extraProfile = ''
        export XCURSOR_SIZE=48
      '';
    };
    extraPackages = [ pkgs.gamescope ];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages =
    with pkgs;
    [
      age
      bitwarden-desktop
      dbeaver-bin
      dig
      dust
      dysk
      go
      google-chrome
      gws # Google Workspace (Gmail, Docs, Drive, etc.) CLI
      htop
      imagemagick
      jami
      jq
      kdePackages.filelight
      kdePackages.krdc
      kdePackages.partitionmanager
      libreoffice
      # lmstudio
      lsof
      mc
      mpv
      fastfetch
      nil
      nix-search-cli
      nix-tree
      nixfmt
      unixtools.netstat
      nodejs
      nvd
      nvme-cli
      nvtopPackages.amd
      obsidian
      partclone
      pciutils
      pnpm
      podman
      qbittorrent
      qdirstat
      qwen-code
      sops
      traceroute
      vlc
      winbox
      wineWow64Packages.stable
    ]
    ++ [
      popcorntime
      unstable.vscode.fhs
      unstable.claude-code
      unstable.irori
      unstable.mangohud # for irori
      unstable.telegram-desktop
    ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.05"; # Did you read the comment?

  system.autoUpgrade = {
    enable = true;
    # Explicit, so the nightly rebuild doesn't depend on nixos-rebuild-ng
    # auto-detecting /etc/nixos/flake.nix (a symlink into this repo). The
    # flake stays locked: --upgrade never updates flake.lock for flake
    # systems, it only updates root's nixos channel (which the flake build
    # ignores anyway).
    flake = "/dotfiles-repo";
    # Run inside the 06:00-07:00 reboot window: the service only reboots when
    # the script itself runs within the window, so a 04:40 (default) run would
    # build a new generation and never reboot it.
    dates = "06:10";
    allowReboot = true;
    rebootWindow = {
      lower = "06:00";
      upper = "07:00";
    };
  };

  # fix "repository path '/dotfiles-repo' is not owned by current user" for `nixos-upgrade-start`
  # `enable` is required: the NixOS git module only generates /etc/gitconfig
  # (which nix's libgit2 consults for safe.directory) when programs.git.enable
  # is true. Without it the safe.directory below never got activated and the
  # nightly nixos-upgrade service failed every run (the repo is owned by toly,
  # the service runs as root).
  programs.git = {
    enable = true;
    config.safe.directory = [ "/dotfiles-repo" ];
  };

  nix = {
    # Automatic Garbage Collection. `persistent` resumes a missed run (e.g. when
    # the machine is off) at the next activation instead of skipping it.
    gc = {
      automatic = true;
      dates = "daily";
      options = "--delete-older-than 14d";
      persistent = true;
    };
    settings = {
      # Fail fast on unreachable substituters: cache.numtide.com (needed for
      # llm-agents/zcode builds) sometimes times out from this network, and
      # the default behavior stalls 15s x 5 retries per narinfo.
      connect-timeout = 5;
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      # Кэш numtide отдаёт готовые сборки llm-agents.nix (zcode и его ~200МБ .deb
      # fetch). FOD-хэш .deb одинаков независимо от пина nixpkgs, поэтому кэш
      # попадает даже при сборке через overlays.shared-nixpkgs. Без этого каждая
      # новая версия zcode качалась бы с cdn-zcode.z.ai при autoUpgrade.
      substituters = [
        "https://cache.nixos.org"
        "https://cache.numtide.com"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];
      # Hardlink identical files across store paths, so old and new generations
      # of a package share byte-identical blobs instead of duplicating them.
      auto-optimise-store = true;
      # Keep build sandboxes on the tmpfs mounted at /nix/var/nix/builds (see
      # the fileSystems entry below) instead of the root disk (sda2). This
      # cannot be /tmp: Nix refuses world-writable build dirs and /tmp is 1777.
      # A build that outgrows the tmpfs fails with "No space left on device"
      # and must be retried after raising the mount's size option.
      build-dir = "/nix/var/nix/builds";
    };
  };

  # Limit how many generations GRUB keeps as boot entries. The nix store copies
  # for the rest are still subject to `nix.gc` above, but capping boot entries
  # keeps the GRUB menu short.
  boot.loader.grub.configurationLimit = 10;

  # Cap the systemd journal so it can't grow unbounded (was ~3.9G before).
  services.journald.settings.Journal = {
    SystemMaxUse = "500M";
    MaxRetentionSec = "1month";
  };

  # nh provides `nh os switch` and `nh clean`. We keep `nix.gc` (above) as the
  # automatic garbage collector and leave nh.clean disabled: NixOS warns that
  # enabling both at once conflicts, and `nix.gc` runs on a schedule whereas
  # nh.clean is on-demand only.
  programs.nh = {
    enable = true;
    # clean.enable = true;
    clean.extraArgs = "--keep-since 4d --keep 3";
    flake = "/dotfiles-repo"; # sets NH_OS_FLAKE variable
  };

  # home-manager
  home-manager.users.toly = import ./home-toly;
  # NixOS specialArgs не попадают в модули home-manager автоматически;
  # прокидываем llm-agents для подключения оверлея в home-toly.
  home-manager.extraSpecialArgs = {
    inherit llm-agents unstable;
  };

  security.sudo = {
    enable = true;
    extraConfig = "Defaults        timestamp_timeout=120";
    extraRules = [
      {
        users = [ "toly" ];
        commands = [
          {
            command = "/run/current-system/sw/bin/df";
            options = [ "NOPASSWD" ];
          }
          {
            command = "/run/current-system/sw/bin/du";
            options = [ "NOPASSWD" ];
          }
          {
            command = "/run/current-system/sw/bin/lsblk";
            options = [ "NOPASSWD" ];
          }
          {
            command = "/run/current-system/sw/bin/blkid";
            options = [ "NOPASSWD" ];
          }
          {
            command = "/run/current-system/sw/bin/fdisk";
            options = [ "NOPASSWD" ];
          }
          {
            command = "/run/current-system/sw/bin/smartctl";
            options = [ "NOPASSWD" ];
          }
          {
            command = "/run/current-system/sw/bin/nvme";
            options = [ "NOPASSWD" ];
          }
          {
            command = "/run/current-system/sw/bin/iostat";
            options = [ "NOPASSWD" ];
          }
          {
            command = "/run/current-system/sw/bin/hdparm";
            options = [ "NOPASSWD" ];
          }
        ];
      }
    ];
  };

  fileSystems."/mnt/win11" = {
    device = "/dev/disk/by-label/win11";
    fsType = "ntfs";
    options = [ "nofail" ];
  };

  fileSystems."/mnt/data" = {
    # for some reason this btrfs partition does not exists by-label, but exists by-uuid
    device = "/dev/disk/by-uuid/6831b904-2714-4940-bdf9-f4147cbdd6f5";
    fsType = "btrfs";
    options = [
      "rw"
      "exec"
    ];
  };

  fileSystems."/home" = {
    depends = [ "/mnt/data" ];
    device = "/mnt/data/home";
    fsType = "none";
    options = [
      "bind"
      "exec"
    ];
  };

  # /tmp is a RAM-backed tmpfs, capped well below the 64G of RAM so a runaway
  # writer fails with ENOSPC instead of triggering the OOM killer (there is no
  # swap). Contents are lost on reboot. The old disk-backed bind mount pointed
  # at /mnt/data/tmp and is no longer used.
  boot.tmp.useTmpfs = true;
  boot.tmp.tmpfsSize = "24G";

  # RAM-backed home for Nix build sandboxes (Nix's default build-dir). Keeps
  # the heavy sda I/O of locally built derivations (immich/elo node_modules)
  # off the root disk. /tmp can't serve this role: Nix rejects world-writable
  # build dirs, and /tmp is mode 1777.
  fileSystems."/nix/var/nix/builds" = {
    device = "tmpfs";
    fsType = "tmpfs";
    options = [
      "nosuid"
      "nodev"
      "mode=0755"
      "size=24G"
    ];
  };

  # Nix removes /nix/var/nix/builds/nix-* itself when a build finishes, but Nix
  # 2.35.6 has also skipped that cleanup for builds cut off mid-run, and on
  # tmpfs a leaked directory is RAM held until reboot (a 9.8G leftover once
  # starved a later build into ENOSPC). Let tmpfiles remove entries untouched
  # for a day. A build that writes nothing for over a day would lose files, so
  # raise the age before running multi-day builds.
  systemd.tmpfiles.rules = [ "d /nix/var/nix/builds - - - 1d -" ];

  fileSystems."/mnt/seagate" = {
    device = "/dev/disk/by-label/seagate";
    fsType = "ext4";
    options = [
      "rw"
      "exec"
      "user"
      "nofail"
    ];
  };

  hardware.bluetooth.enable = true;

  sops = {
    age.keyFile = "/my-secrets/sops-nix/key.txt";
  };
}
