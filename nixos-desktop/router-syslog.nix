# Receives the MikroTik router's log (192.168.88.1) over syslog/UDP.
#
# The router (hAP lite, 32 MB RAM) keeps its log in memory only and resets itself
# when it locks up, so whatever it wrote right before a lockup is lost unless the
# lines leave the box. Router side (/system logging):
#   action add name=to-desktop target=remote remote=192.168.88.2 remote-port=514
#   add topics=info action=to-desktop   (same for error, warning, critical)
{
  ...
}:
{
  services.rsyslogd = {
    enable = true;
    defaultConfig = ''
      module(load="imudp")
      input(type="imudp" port="514" ruleset="mikrotik")

      template(name="mikrotikLine" type="string" string="%timegenerated:::date-rfc3339% %fromhost-ip% %syslogtag%%msg:::sp-if-no-1st-sp%%msg:::drop-last-lf%\n")
      # One file per day, named by the receive time: the router's clock is wrong
      # until MikroTik Cloud corrects it after each boot.
      template(name="mikrotikFile" type="list") {
        constant(value="/var/log/mikrotik/router-")
        property(name="timegenerated" dateformat="year" securepath="replace")
        constant(value="-")
        property(name="timegenerated" dateformat="month" securepath="replace")
        constant(value="-")
        property(name="timegenerated" dateformat="day" securepath="replace")
        constant(value=".log")
      }

      # The queue decouples the UDP input from disk writes, so a slow disk makes
      # rsyslogd buffer instead of dropping datagrams.
      ruleset(name="mikrotik" queue.type="FixedArray" queue.size="20000") {
        if $fromhost-ip != '192.168.88.1' then stop
        action(
            type="omfile"
            dynaFile="mikrotikFile"
            template="mikrotikLine"
            dirOwner="toly"
            dirGroup="users"
            dirCreateMode="0750"
            fileOwner="toly"
            fileGroup="users"
            fileCreateMode="0640"
        )
        stop
      }

      # Local syslog() messages already land in the journal; don't duplicate them into files.
      *.* stop
    '';
  };

  # The NixOS module gives rsyslogd no restart policy, so a failed start would
  # leave the router log unreceived until the next reboot.
  systemd.services.syslog.serviceConfig = {
    Restart = "on-failure";
    RestartSec = "5s";
  };

  # Open the syslog port on the LAN interface only; the ruleset above additionally
  # drops anything not sent by the router.
  networking.firewall.interfaces.eno1.allowedUDPPorts = [ 514 ];

  # Daily files are deleted by systemd-tmpfiles once older than 60 days.
  systemd.tmpfiles.rules = [ "d /var/log/mikrotik 0750 toly users 60d -" ];
}
