{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    lm_sensors
    mission-center
    nethogs
  ];

  # Keep nethogs' broad capabilities and power-counter access away from other
  # local users. Group membership takes effect at the next login.
  users.groups.mission-center = { };
  users.users.toly.extraGroups = [ "mission-center" ];

  security.wrappers.nethogs = {
    source = "${pkgs.nethogs}/bin/nethogs";
    owner = "root";
    group = "mission-center";
    permissions = "u+rx,g+x";
    capabilities = "cap_net_admin,cap_net_raw,cap_dac_read_search,cap_sys_ptrace+pe";
  };

  # Kernel power counters are root-only by default because their readings can
  # leak information about CPU activity. Expose them only to the group above.
  services.udev.extraRules = ''
    SUBSYSTEM=="powercap", KERNEL=="intel-rapl*", RUN+="${pkgs.coreutils}/bin/chgrp mission-center /sys/%p/energy_uj", RUN+="${pkgs.coreutils}/bin/chmod 0440 /sys/%p/energy_uj"
  '';
}
