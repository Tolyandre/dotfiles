{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Read-only snapshot of the VM images subvolume, recreated by preStart
  # before each restic run. Running guests are fsfreeze-frozen via the QEMU
  # guest agent during the snapshot (application-consistent; crash-consistent
  # fallback when an agent is unreachable), so restic never sees a torn
  # image; the copy on the seagate is the real backup.
  # The latest snapshot also stays around between runs as a same-disk
  # point-in-time rollback (delete a VM by accident -> restore from
  # /mnt/data/.snapshots/vms-current without touching the seagate).
  snapshot = "/mnt/data/.snapshots/vms-current";
  repo = "/mnt/seagate/Backup/restic/vms";
  btrfs = "${pkgs.btrfs-progs}/bin/btrfs";
  restic = "${pkgs.restic}/bin/restic";

  # Passwordless repository: restic 0.18 supports unencrypted repos via
  # --insecure-no-password, which must be passed to EVERY command, so the
  # declarative services.restic.backups module (which insists on a password
  # file) cannot express this. Privacy comes from filesystem permissions
  # instead: the repo directory is root-only (0700, enforced in preStart),
  # same as the images in /mnt/data/vms (see vm.nix). This protects against
  # other local accounts, NOT against theft of the USB drive itself.
  flag = "--insecure-no-password --repo ${repo}";
in
{
  # VM images live on btrfs (see vm.nix), so each nightly backup is:
  #   fsfreeze guests -> btrfs snapshot (instant) -> thaw -> restic -> USB HDD.
  # The seagate is ext4; restic adds block-level incrementals, checksums and
  # retention on top of it. Only VM storage is covered here; the rsnapshot
  # backup in backup.nix keeps running for everything else and can be migrated
  # to restic later.
  systemd.services."restic-backups-vms" = {
    description = "Nightly restic backup of VM images to the seagate";
    # Seagate is a nofail mount: if it's unplugged the service fails cleanly
    # and the next timer run (or Persistent catch-up) retries.
    unitConfig.RequiresMountsFor = "/mnt/data /mnt/seagate";

    environment.RESTIC_CACHE_DIR = "/var/cache/restic-backups-vms";
    serviceConfig = {
      Type = "oneshot";
      CacheDirectory = "restic-backups-vms";
      CacheDirectoryMode = "0700";
    };

    preStart = ''
      # Drop the previous snapshot. It is read-only, so flip it back first;
      # both no-ops on the very first run.
      ${btrfs} property set ${snapshot} ro false 2>/dev/null || true
      ${btrfs} subvolume delete ${snapshot} 2>/dev/null || true

      # Freeze/thaw running guests via the QEMU guest agent so the snapshot
      # is application-consistent (NTFS flushed and quiesced) instead of
      # crash-consistent. Guests without a reachable agent (powered off, no
      # agent channel) are snapshotted crash-consistent as before.
      VIRSH="${pkgs.libvirt}/bin/virsh --connect qemu:///system"
      thaw_all() {
        # Idempotent and status-driven: only thaws guests whose agent
        # reports "frozen". Covers guests frozen by this run AND by any
        # previously aborted run (self-heals on the next nightly pass).
        for dom in $($VIRSH list --state-running --name 2>/dev/null | grep -v '^$'); do
          st=$($VIRSH qemu-agent-command --timeout 10 "$dom" \
            '{"execute":"guest-fsfreeze-status"}' 2>/dev/null || true)
          case "$st" in
            *'"frozen"'*)
              for i in 1 2 3 4 5; do
                if $VIRSH qemu-agent-command --timeout 10 "$dom" \
                     '{"execute":"guest-fsfreeze-thaw"}' >/dev/null 2>&1; then
                  break
                fi
                sleep 2
              done
              st=$($VIRSH qemu-agent-command --timeout 10 "$dom" \
                '{"execute":"guest-fsfreeze-status"}' 2>/dev/null || true)
              case "$st" in
                *'"frozen"'*)
                  echo "WARNING: $dom still FROZEN - guest writes stall until thawed" >&2 ;;
              esac
              ;;
          esac
        done
      }
      # Even if anything below aborts, never leave a guest frozen.
      trap thaw_all EXIT

      # Windows fsfreeze flushes volumes before answering, so the reply can
      # legitimately exceed 10 s even though the guest is only frozen for
      # the sub-second snapshot below. Hence the generous freeze timeout -
      # and why thaw never trusts the freeze call's exit status, only the
      # on-guest "frozen" state.
      for dom in $($VIRSH list --state-running --name 2>/dev/null | grep -v '^$'); do
        if ! $VIRSH qemu-agent-command --timeout 60 "$dom" \
             '{"execute":"guest-fsfreeze-freeze"}' >/dev/null 2>&1; then
          echo "fsfreeze unavailable for $dom: crash-consistent snapshot" >&2
        fi
      done

      ${btrfs} subvolume snapshot -r /mnt/data/vms ${snapshot}
      thaw_all

      # Keep the repo root-only regardless of the seagate's default perms.
      mkdir -p ${repo}
      chmod 700 ${repo}
      ${restic} ${flag} cat config > /dev/null 2>&1 || ${restic} ${flag} init
    '';

    script = ''
      # don't let a suspend interrupt a long backup
      INH() {
        ${pkgs.systemd}/bin/systemd-inhibit --mode=block --who=restic --what=sleep --why="Scheduled VM backup" "$@"
      }
      INH ${restic} ${flag} backup ${snapshot}
      INH ${restic} ${flag} unlock
      INH ${restic} ${flag} forget --prune --keep-daily 7 --keep-weekly 4 --keep-monthly 6
      INH ${restic} ${flag} check
    '';
  };

  systemd.timers."restic-backups-vms" = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      # after rsnapshot's daily (02:50), before the 06:00-07:00 reboot window
      OnCalendar = "04:00";
      Persistent = true;
    };
  };

  # Wrapper for manual restic use against the VM repo (runs as root only).
  #
  #   sudo systemctl start restic-backups-vms                # run a backup now
  #   sudo restic-vms snapshots                              # list backup sets
  #   sudo restic-vms restore latest --target /tmp/restore   # restore everything
  #   sudo restic-vms restore latest \
  #     --include /mnt/data/.snapshots/vms-current/win.qcow2 --target /tmp/restore
  #   sudo restic-vms mount /mnt/tmp                         # browse as a filesystem
  #                                                          # (Ctrl-C to exit)
  #   sudo restic-vms check --read-data                      # full integrity scan (slow)
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "restic-vms" ''
      exec ${restic} ${flag} "$@"
    '')
  ];
}
