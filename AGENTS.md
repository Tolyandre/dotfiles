# Repository Guidelines

## Project Structure & Module Organization

This repository is a NixOS + home-manager flake for the single host `nixos-desktop`.

- `flake.nix` is the entry point and defines `nixosConfigurations.nixos-desktop`.
- `flake.lock` is tracked; update it only through Nix flake commands.
- `nixos-desktop/` contains active NixOS modules. Add services as focused module files and import them from `nixos-desktop/configuration.nix`.
- `nixos-desktop/home-toly/` contains the home-manager profile for user `toly`; `default.nix` aggregates the per-topic files.
- `nixos-desktop/caddy/`, `dotnet/`, and `happ/` group related service or tool configuration.
- `snippets/` contains standalone scripts.
- `mikrotik/` holds the RouterOS configuration of the home router as secret-free `/export` snapshots (refresh with `snippets/mikrotik-export.sh`), the archived export of the replaced router, and migration scripts. It is reference material, not part of the build; router secrets never go here (see `mikrotik/README.md`).
- `obsolete/` is retained for reference only; do not extend it.

## Build, Test, and Development Commands

- `nix flake check` evaluates flake outputs.
- `sudo nixos-rebuild build --flake /dotfiles-repo#nixos-desktop` builds without activating.
- `sudo nixos-rebuild test --flake /dotfiles-repo#nixos-desktop` activates temporarily without changing the default boot entry.
- `sudo nixos-rebuild switch --flake /dotfiles-repo#nixos-desktop` applies changes to the live machine.
- `nix flake update --flake /dotfiles-repo` updates all inputs.
- `nix flake update elo --flake /dotfiles-repo` updates one input.
- `nixfmt <file.nix>` formats Nix files.

`.envrc` uses `use flake`; the dev shell provides `python3`.

## Coding Style & Naming Conventions

Use `nixfmt` for `.nix` files. Keep modules small and topic-oriented, named after the service or concern, for example `navidrome.nix` or `postgresql.nix`. Prefer standard module arguments such as `{ config, pkgs, ... }`; add `unstable` or `secrets` only where needed. Comments should explain non-obvious reasons or operational procedures.

Never hand-edit `nixos-desktop/hardware-configuration.nix`; regenerate it with `nixos-generate-config` when hardware changes.

## Testing Guidelines

There is no separate test suite. Treat successful evaluation and rebuilds as validation. After editing Nix modules, run `nix flake check` or `sudo nixos-rebuild build --flake /dotfiles-repo#nixos-desktop`. Use `test` before `switch` for risky service or boot changes.

## Agent sudo bridge

For privileged host work, agents use a FIFO bridge so the user types the sudo password once per session instead of per command. The user starts it and keeps it running:

- `sudo bash /dotfiles-repo/snippets/zcode-bridge.sh` (or the detached variant: `sudo systemd-run --unit=zcode-bridge bash /dotfiles-repo/snippets/zcode-bridge.sh "/run/user/$(id -u)/zcode-bridge"`, watched via `journalctl -u zcode-bridge -f`, stopped via `sudo systemctl stop zcode-bridge`).

At startup it prints the FIFO path and the log path (runtime dir defaults to `$XDG_RUNTIME_DIR/zcode-bridge`, override as first argument). Agent side, as the calling user without root:

- send a command: `printf '%s\n' '<command>' > "$fifo"`
- read results: `tail "$runtime/out.log"` — every command ends with a `=== EXIT n ===` marker; wait for the marker before reading
- stop: send the marker line `__EXIT__`

Commands run as root, so send only what is needed and say nothing sensitive on the command line. The bridge executes anything written to the FIFO as root; the runtime dir is user-scoped 700 and session-only. Do not start a second bridge on the same runtime dir (a session lock rejects it).

## Commit & Pull Request Guidelines

Recent history uses short, imperative subjects, often conventional prefixes such as `feat:` and scoped fixes such as `fix(git): ...`; simple `update` commits also appear. Prefer descriptive subjects like `feat: add navidrome backup` or `fix(caddy): correct proxy target`.

Pull requests should describe the affected module, the validation command run, and any activation or migration steps. Include screenshots only for visible UI or web content changes.

## Security & Configuration Tips

Do not commit plaintext secrets. Secret references should use the `secrets` flake and `sops-nix`. Be careful with commands that activate the live system; this repo is used directly from `/dotfiles-repo` on the target machine.
