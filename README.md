<p align="center">
  <a href="https://nixos.org">
    <img src="https://img.shields.io/badge/NixOS-26.11-7EBAE4?logo=nixos&logoColor=white" alt="NixOS 26.11">
  </a>
  <img src="https://img.shields.io/badge/Flakes-enabled-blue" alt="Flakes enabled">
  <img src="https://img.shields.io/badge/flake--parts-enabled-9cf" alt="flake-parts enabled">
  <img src="https://img.shields.io/badge/Disko-enabled-6CC24A" alt="Disko enabled">
  <img src="https://img.shields.io/badge/SOPS--nix-enabled-FF6B6B" alt="SOPS-nix enabled">
  <img src="https://img.shields.io/badge/Stylix-enabled-FF8C66" alt="Stylix enabled">
  <img src="https://img.shields.io/badge/Lanzaboote-1.2.0-9B59B6" alt="Lanzaboote 1.2.0">
  <img src="https://img.shields.io/badge/pre--commit-nixfmt%20nil%20deadnix%20statix-orange" alt="pre-commit hooks">
  <img src="https://img.shields.io/badge/platform-x86__64%20%26%20aarch64-lightgrey" alt="platform x86_64 & aarch64">
</p>

<h1 align="center">Valen's Dots</h1>

<p align="center"><b>A declarative NixOS flake for gaming, VMs and daily driving.</b></p>

---

## Philosophy / About

This repository contains my personal NixOS dotfiles, shared for reference and educational purposes rather than for direct reuse. The goal is a fully declarative, reproducible system that can be installed from scratch with a single flake.

The configuration is organized around three focus areas:

- **Gaming** -- Steam with library isolation, Moonlight client, and PrismLauncher.
- **Virtual Machines** -- libvirtd with virt-manager and a ZFS dataset dedicated to VM images, plus Kubernetes client tooling.
- **Daily Driving** -- a Sway + Quickshell desktop with Stylix theming, a greetd/tuigreet login, and Pipewire audio.

Security is treated as a first-class concern: `sudo` is disabled in favor of `doas`, secrets are managed with SOPS-nix, thinkpad uses LUKS full-disk encryption with Lanzaboote Secure Boot, and OpenSSH is key-only on every host. Self-hosting is provided by a Raspberry Pi 4 running Garage S3 object storage and the CUPS print server.

---

## Showcase

<p align="center">
  <figure>
    <img src="assets/desktop.png" alt="Desktop environment preview" width="45%">
    <figcaption><b>desktop</b> -- Sway + Quickshell + Stylix</figcaption>
  </figure>
  &nbsp;&nbsp;
  <figure>
    <img src="assets/thinkpad.png" alt="Thinkpad environment preview" width="45%">
    <figcaption><b>thinkpad</b> -- mobile daily driver</figcaption>
  </figure>
</p>

---

## Features

**Gaming**
- Steam with `/data/Games` bind mount and firewall rules for Remote Play and dedicated server.
- Moonlight client; a Sunshine host profile (`profiles.gaming.sunshine`) is available but not enabled.
- PrismLauncher for modded Minecraft.

**Desktop**
- Sway (Wayland) with XWayland support, TR keyboard layout, and PiP sticky windows. Home Manager owns the Sway installation, so its config is validated at build time.
- Custom Quickshell panel: status bar, system tray, notifications, and OCR screenshots.
- Vicinae launcher (`Super+D`) for application search, and its native clipboard history for text and images (`Super+C`, one-week retention).
- Stylix system-wide theming: Fira fonts, Papirus icons, Catppuccin cursors, dark polarity, terminal opacity 0.7.
- greetd with a Stylix-themed tuigreet login and GNOME keyring.
- v4l2loopback virtual camera on both desktop hosts.

**Storage / Disko**
- Desktop: ZFS dual-pool layout -- `zroot` (zstd, system datasets) and `storage` (lz4/zstd, dataset-specific recordsize: Games 1M, VMs 64K no-compression, Backups 1M), scrubbed monthly.
- Thinkpad: LUKS full-disk encryption with btrfs subvolumes (root, home, nix-store, all zstd-compressed).
- Randomly encrypted swap on both desktop and thinkpad.
- Raspberry Pi: declarative Disko partitioning on the MMC block device.
- Weekly Nix garbage collection (generations older than 30 days), store optimisation, and at most 8 boot entries on the 1 GiB ESP.

**Audio**
- Pipewire with ALSA (including 32-bit libraries) and PulseAudio. JACK applications run through `pw-jack`.
- Wireplumber session manager and easyeffects.

**Networking & VPN**
- AmneziaWG (obfuscated WireGuard) client on desktop and thinkpad, with keys and obfuscation parameters in SOPS-encrypted secrets.
- Tailscale with client or server routing features per host; DNS and Tailscale SSH are enabled with `tailscale set`.
- Mullvad VPN with its GUI on desktop hosts.
- systemd-networkd with nftables firewall, opportunistic DNS-over-TLS to Quad9 (encrypted when port 853 is reachable, plain DNS otherwise), and BBR + fq congestion control.

**Printing**
- The Pi runs CUPS in a container (`pantum-cups`, 10.10.20.30) that shares a USB Pantum P2500W through ipp-usb.
- Desktop hosts add that queue automatically when the print server is reachable and keep their existing queues when it is not.

**Security**
- `sudo` disabled, `doas` enabled across all hosts.
- SOPS-nix encrypted secrets with age keys derived from SSH host keys; `.sops.yaml` scopes files per host (the legacy shared files are pending a split, see "Secrets").
- Lanzaboote Secure Boot on thinkpad with sbctl-managed PKI.
- LUKS full-disk encryption on thinkpad.
- Hardened OpenSSH on every host (keys only: no password or keyboard-interactive auth, no root login).

**VMs & Kubernetes**
- libvirtd with virt-manager and spice USB redirection.
- ZFS dataset `/data/VMs` with tuned recordsize and ownership for qemu-libvirtd.
- Kubernetes client tooling: k3s, k0sctl, Helm, k9s, and flux9s.

**Self-host**
- Garage S3 object storage on the Raspberry Pi. The S3, web, and K2V APIs listen on the network; the RPC and admin APIs only on loopback (`ssh -L 3903:127.0.0.1:3903 pi` for admin access).
- SOPS-templated credentials for RPC, admin, and metrics tokens.
- Private Attic binary cache (pull-only token) for steam-tui builds on desktop.

**Performance**
- sched_ext schedulers through `scx_loader`: `scx_bpfland` on desktop, `scx_lavd` on thinkpad.
- Linux kernel 6.18 on desktop hosts.
- Desktop build limits: Nix builds at idle CPU priority with 2 jobs × 4 cores, Cargo at 6 jobs, and the ZFS ARC capped at 4 GiB.
- Per-host CPU governor: performance (desktop), powersave (thinkpad), or ondemand (pi).

**Quality**
- flake-parts modular flake structure.
- Pre-commit hooks: nixfmt, nil, deadnix, statix.
- `nix flake check --no-build` evaluates every host completely, along with the Quickshell QML check.

---

## Hosts

| Name | Arch | User | Role | Disk | Security | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| [desktop](./hosts/desktop) | x86_64 | valentinus | daily-driver + gaming | ZFS dual-pool (zroot + storage) | systemd-boot, Wake-on-LAN | AMD Ryzen 5 5600 / RX 6600XT, Steam, Attic cache, AWG client, scx_bpfland |
| [thinkpad](./hosts/thinkpad) | x86_64 | valentinus | mobile daily | LUKS + btrfs | Lanzaboote Secure Boot, fprintd, tlp | AMD Ryzen 5 7530U (Barcelo), AWG client, Tailscale client, scx_lavd |
| [pi](./hosts/pi) | aarch64 | berry | self-host node | Disko (MMC) | Tailscale server | Raspberry Pi 4, Garage S3, CUPS print server, SOPS-managed passwords |

---

## Flake Inputs

| Input | Source | Purpose |
| --- | --- | --- |
| nixpkgs | `github:NixOS/nixpkgs/nixos-26.11` | Primary package set |
| unixpkgs | `github:NixOS/nixpkgs/nixos-unstable` | Unstable packages (exposed as `unixpkgs` specialArg) |
| valenpkgs | `git+https://git.valentinus.dev/valeninki/nixpkgs` | Custom package set (follows nixpkgs) |
| steam-tui | `git+https://git.valentinus.dev/valeninki/steam-tui` | Steam terminal client |
| home-manager | `github:nix-community/home-manager/release-26.11` | User-level configuration (follows nixpkgs) |
| flake-parts | `github:hercules-ci/flake-parts` | Modular flake structure (nixpkgs-lib follows unixpkgs) |
| sops-nix | `github:Mic92/sops-nix` | Encrypted secrets management (follows nixpkgs) |
| pre-commit-hooks | `github:cachix/git-hooks.nix` | Code quality: nixfmt, nil, deadnix, statix (follows unixpkgs) |
| lanzaboote | `github:nix-community/lanzaboote/v1.2.0` | Secure Boot support (follows nixpkgs) |
| nixos-hardware | `github:NixOS/nixos-hardware` | Hardware-specific tweaks for Raspberry Pi 4 (follows nixpkgs) |
| disko | `github:nix-community/disko/latest` | Declarative disk partitioning (follows nixpkgs) |
| stylix | `github:nix-community/stylix/release-26.11` | System-wide theming (follows nixpkgs) |
| yazi-agent | `git+https://src.krea.to/kreato/yazi` | yazi-agent Home Manager module (follows nixpkgs and home-manager) |

---

## Directory Structure

```
.dots/
├── flake.nix                # Flake root (flake-parts)
├── flake.lock
├── .sops.yaml               # SOPS age recipients, rules per secrets file
├── .gitignore               # Secret-protecting patterns
├── assets/                  # Wallpapers + host screenshots
│   ├── desktop.png
│   ├── thinkpad.png
│   └── Wallpapers/          # 1920x1080/ and 1920x1200/
├── hosts/                   # Per-host configuration
│   ├── flake-module.nix     # mkHost / mkDesktopHost, nixos-hosts check
│   ├── desktop/             # ZFS, gaming, AWG client, Attic cache
│   ├── thinkpad/            # LUKS, Secure Boot, tlp, fprintd
│   └── pi/                  # Raspberry Pi 4, Garage S3, CUPS container (aarch64)
├── modules/
│   ├── nixos/               # System modules
│   │   ├── base.nix         # Base: i18n, nftables, doas, OpenSSH, tailscale, resolved, Nix GC
│   │   ├── base-desktop.nix # Desktop base: kernel, greetd, pipewire, libvirtd, scx
│   │   ├── base-server.nix  # Server base: tailscale server routing
│   │   ├── valenpkgs.nix    # Custom nixpkgs overlay
│   │   ├── disko/           # zfs.nix & luks.nix (declarative disk layouts)
│   │   ├── gaming/          # steam.nix, sunshine.nix (profiles.gaming)
│   │   └── services/        # awg-client, garage, print, stylix
│   └── home-manager/        # homeModules: cli / apps / desktop / full-desktop
│       ├── flake-module.nix
│       ├── apps/            # kitty, zed, cloud, obsidian
│       ├── cli/             # fish, neovim, tmux, k9s, eza, ai, yt-dlp
│       └── desktop/         # sway, qshell, vicinae, flameshot, lock, qt
├── secrets/                 # SOPS-encrypted secrets (see "Secrets")
│   ├── default.nix          # sops-nix module + defaults
│   ├── secrets.yaml         # Legacy: AWG keys, Garage tokens
│   ├── host-secrets.yaml    # Legacy: Pi password hashes, AWG obfuscation params
│   ├── attic.yaml           # Attic pull token
│   ├── pi-cups.yaml         # CUPS admin password for the Pi container
│   └── migrate-host-scoped.sh
├── users/
│   └── valentinus/          # desktop + thinkpad (full-desktop home-manager)
└── README.md
```

---

## Installation

### Prerequisites

- A machine or VM running NixOS with flakes enabled.
- Root access to the target machine.
- The target disk identifier(s) confirmed before proceeding.

### Clone the repository

```bash
git clone https://git.valentinus.dev/valeninki/dotfiles.nix.git ~/.dots
cd ~/.dots
```

### Apply an existing host

To apply the configuration to an already-installed NixOS system (`sudo` is
disabled; use `doas`):

```bash
doas nixos-rebuild switch --flake ~/.dots#desktop
```

Substitute `desktop` with any host name: `thinkpad` or `pi`.

The flake only sees files that git tracks: `git add` a new file before
evaluating or rebuilding.

### Validate without building

```bash
nix flake check --no-build
```

This evaluates every host completely (the `nixos-hosts` check forces each
`system.build.toplevel` derivation), the pre-commit check, and the Quickshell
QML check, without building or activating anything.

### Fresh install -- desktop (ZFS)

> **WARNING: Disko will DESTROY ALL DATA on target disks.**
> The desktop profile operates on `/dev/nvme0n1` and the SATA SSD at
> `/dev/disk/by-id/ata-TOSHIBA-TR200_498B63LYKBSN`. Verify these identifiers
> match your hardware by inspecting `modules/nixos/disko/zfs.nix` before
> proceeding. Disko does not prompt for confirmation. This action is
> irreversible. Back up all data first.

```bash
# Review the disk configuration first
cat ~/.dots/modules/nixos/disko/zfs.nix

# Partition, format, and mount all disks
sudo nix run github:nix-community/disko -- \
  --flake ~/.dots#desktop --mode disk,format,mount

# Install NixOS onto the prepared disks
sudo nixos-install --flake ~/.dots#desktop
```

### Fresh install -- thinkpad (LUKS + btrfs)

> **WARNING: Disko will DESTROY ALL DATA on target disks.**
> The thinkpad profile operates on `/dev/nvme0n1`. LUKS full-disk encryption
> will be configured, but the entire disk will be wiped during partitioning.
> Verify the disk identifier by inspecting `modules/nixos/disko/luks.nix`
> before proceeding. Disko does not prompt for confirmation. This action is
> irreversible. Back up all data first.

```bash
# Review the disk configuration first
cat ~/.dots/modules/nixos/disko/luks.nix

# Partition, format, and mount all disks
sudo nix run github:nix-community/disko -- \
  --flake ~/.dots#thinkpad --mode disk,format,mount

# Install NixOS onto the prepared disks
sudo nixos-install --flake ~/.dots#thinkpad
```

(`sudo` is used here because the commands run from the NixOS installer.)

---

## Secrets

SOPS-nix decrypts secrets with an age key derived from each host's SSH ed25519
host key. The files in `secrets/` today:

| File | Encrypted to | Contents |
| --- | --- | --- |
| `secrets.yaml` | desktop, thinkpad, pi, retired key | AWG private keys, Garage tokens |
| `host-secrets.yaml` | desktop, thinkpad, pi, retired key | Pi password hashes, AWG obfuscation parameters |
| `attic.yaml` | desktop, thinkpad, pi, retired key | Attic pull token |
| `pi-cups.yaml` | pi | CUPS admin password and its yescrypt hash |

`.sops.yaml` (first matching rule wins) already encrypts new or re-keyed files
per host: `desktop.yaml` and `attic.yaml` to desktop, `thinkpad.yaml` to
thinkpad, `awg-client.yaml` to both clients, `pi.yaml` and `pi-*.yaml` to pi.
Its legacy rule keeps `secrets.yaml` and `host-secrets.yaml` editable, without
the retired key, until they are split as described below.

Edit a file with `sops secrets/<file>.yaml` on a host that is a recipient,
using the host key as root:

```bash
doas env PATH="$PATH" \
  SOPS_AGE_KEY_CMD="ssh-to-age -private-key -i /etc/ssh/ssh_host_ed25519_key" \
  sops secrets/<file>.yaml
```

The CUPS admin password (user `cupsadmin`) is read the same way on the Pi with
`sops decrypt --extract '["cups"]["admin_password"]' secrets/pi-cups.yaml`.

### Migrating to host-scoped files

`secrets.yaml`, `host-secrets.yaml`, and `attic.yaml` are encrypted to every
host and to a retired key (`age12dhwdqp8…`). To split them:

1. On desktop, which can decrypt all three, from the repository root:

   ```bash
   doas env PATH="$PATH" \
     SOPS_AGE_KEY_CMD="ssh-to-age -private-key -i /etc/ssh/ssh_host_ed25519_key" \
     bash secrets/migrate-host-scoped.sh
   ```

   It writes `desktop.yaml` (desktop AWG key), `thinkpad.yaml` (thinkpad AWG
   key), `awg-client.yaml` (obfuscation parameters), and `pi.yaml` (Pi
   password hashes, Garage tokens), re-keys `attic.yaml` to desktop only, and
   checks every file's recipients against `.sops.yaml`, that desktop's files
   match the legacy values, and that desktop cannot read the thinkpad and pi
   files. No plaintext touches the disk. Check the thinkpad and pi files on
   those hosts with `sops decrypt secrets/<host>.yaml >/dev/null`.
2. Point the configuration at the new files:
   - `secrets/default.nix`: take `config` as an argument and set
     `defaultSopsFile = ./. + "/${config.networking.hostName}.yaml";`
   - `modules/nixos/services/awg-client.nix`: `sopsFile = ../../../secrets/awg-client.yaml;`
   - `hosts/pi/configuration.nix`: remove both
     `sopsFile = ../../secrets/host-secrets.yaml;` lines.
   - `.sops.yaml`: remove the legacy rule.
3. `git rm secrets/secrets.yaml secrets/host-secrets.yaml secrets/migrate-host-scoped.sh`,
   `git add` the new files, and run `nix flake check --no-build`.
4. Rotate what the retired key could read, since the old ciphertext stays in git history:
   the desktop and thinkpad AWG keys and the obfuscation parameters (on the AWG
   server and its peers), the Garage RPC secret and tokens, the Pi password
   hashes, and the Attic pull token.

### Fresh installs and host keys

A fresh install generates a new SSH host key. Derive its age key, replace the
host's entry in `.sops.yaml`, and re-key that host's files from a machine that
can still decrypt them:

```bash
ssh-to-age < /etc/ssh/ssh_host_ed25519_key.pub
sops updatekeys secrets/<file>.yaml
```

A file with a single recipient (`pi-cups.yaml` now; after the migration also
`desktop.yaml`, `thinkpad.yaml`, `pi.yaml`, and `attic.yaml`) can only be
re-keyed with that host's old key.
Back up `/etc/ssh/ssh_host_ed25519_key` before reinstalling, or add an offline
administrative age key to every rule in `.sops.yaml`.

---

## Special Thanks

- [Taha](https://github.com/mt190502) - Gave me inspiration to use NixOS and explained a lot of things.
- [Kreato](https://github.com/kreatoo) - Helped for troubleshooting Nix Flakes.
- [Yağız](https://github.com/saveside) - Referenced for host specific settings.

---

## License

Provided as-is for reference purposes.
