{
  config,
  lib,
  pkgs,
  ...
}:
{
  environment.systemPackages = [
    config.services.ocis.package
    pkgs.owncloud-client
  ];

  # maintainance note:

  # Before init or reset password, stop the service:
  # sudo systemctl stop ocis.service

  # init
  # sudo rm /var/lib/ocis/config/ocis.yaml
  # sudo -u ocis OCIS_CONFIG_DIR=/var/lib/ocis/config OCIS_BASE_DATA_PATH=/var/lib/ocis ocis init

  # Reset admin password:
  # sudo -u ocis OCIS_CONFIG_DIR=/var/lib/ocis/config OCIS_BASE_DATA_PATH=/var/lib/ocis ocis idm resetpassword

  services.ocis = {
    enable = true;
    address = "localhost";
    port = 9200;
    stateDir = "/var/lib/ocis";
    configDir = "/var/lib/ocis/config";
    environment = {
      PROXY_TLS = "false";
      OCIS_URL = "https://nextcloud.toly.is-cool.dev";
      OCIS_EXCLUDE_RUN_SERVICES = "notifications";
    };
  };

  # The idm service generates a self-signed LDAP certificate (/var/lib/ocis/idm/ldap.crt)
  # on first start with a hardcoded 12-month validity and never renews it. Once it expires,
  # the idp rejects the LDAP connection and every login fails. oCIS 5.x has no setting for
  # the validity period, so before each start we replace the pair with an equivalent
  # certificate valid for 10 years, renewing when fewer than 30 days remain.
  # writeShellScript is a plain file, so it is referenced directly rather than via getExe.
  systemd.services.ocis.serviceConfig.ExecStartPre = pkgs.writeShellScript "ocis-ensure-ldap-cert" ''
    set -eu
    umask 077
    dir="${config.services.ocis.stateDir}/idm"
    crt="$dir/ldap.crt"
    key="$dir/ldap.key"

    # -checkend exits 0 while the certificate is valid for at least the given seconds.
    if [ -s "$crt" ] && [ -s "$key" ] && ${lib.getExe pkgs.openssl} x509 -checkend $((30 * 24 * 3600)) -noout -in "$crt" 2>/dev/null; then
      exit 0
    fi

    ${lib.getExe pkgs.openssl} req -x509 -newkey rsa:2048 -sha256 -nodes -days 3650 \
      -subj "/O=Acme Corp/CN=OCIS" \
      -addext "subjectAltName=DNS:localhost,IP:127.0.0.1" \
      -addext "keyUsage=critical,digitalSignature,keyEncipherment" \
      -addext "extendedKeyUsage=serverAuth" \
      -addext "basicConstraints=critical,CA:FALSE" \
      -keyout "$key.new" -out "$crt.new" 2>/dev/null
    chmod 600 "$key.new"
    chmod 644 "$crt.new"
    mv -f "$key.new" "$key"
    mv -f "$crt.new" "$crt"
  '';
}
