# Documentation

Reference for maintaining this NixOS configuration. The rules for changing
it are in [`CLAUDE.md`](../CLAUDE.md); these pages explain how it works and
why.

## Start here

- [Architecture](architecture.md): how flake-parts, import-tree and
  flake-file fit together, and how a host is composed from features.

## Features

One page per feature in `modules/features/`, named after it.

| Feature | What it does |
|---|---|
| [app-workspaces](features/app-workspaces.md) | Apps on named workspaces of their own, toggled with `Mod+Alt+<letter>` |
| [calculator](features/calculator.md) | GNOME Calculator, pinned on top and toggled with `Mod+C` |
| [claude-desktop](features/claude-desktop.md) | Claude Desktop: Chat, Claude Code and Cowork |
| [desktop](features/desktop.md) | Umbriel compositor, Noctalia shell, greeter and audio |
| [direnv](features/direnv.md) | Loads a repo's dev shell on `cd` |
| [element](features/element.md) | Element Matrix client, with its key in the keyring |
| [flatpak](features/flatpak.md) | Flatpak with Flathub, apps declared with nix-flatpak |
| [fwupd](features/fwupd.md) | Firmware and `dbx` updates from LVFS |
| [gaming](features/gaming.md) | Steam, Proton-GE, gamemode and Path of Exile tools |
| [home-manager](features/home-manager.md) | home-manager as a NixOS module |
| [immutable-users](features/immutable-users.md) | Declarative accounts and passwords |
| [keyring](features/keyring.md) | gnome-keyring as the Secret Service, unlocked at login |
| [impermanence](features/impermanence.md) | Wipes `/` and `/home` on boot |
| [lazygit](features/lazygit.md) | Terminal UI for git, with `lg` in fish |
| [librewolf](features/librewolf.md) | LibreWolf, the main browser, with Bitwarden, uBlock Origin and encrypted bookmark sync, opened with `Mod+B` |
| [locale](features/locale.md) | System locale |
| [losslesscut](features/losslesscut.md) | LosslessCut, for cutting long videos into clips without re-encoding |
| [lock-status](features/lock-status.md) | Reports the screen lock to browsers, so Teams goes Away on lock |
| [mic-noise-suppression](features/mic-noise-suppression.md) | A noise-suppressed mic source, through RNNoise |
| [networkmanager](features/networkmanager.md) | NetworkManager |
| [nordvpn](features/nordvpn.md) | NordVPN over WireGuard, one connection per country |
| [nix-settings](features/nix-settings.md) | Nix daemon settings, GC and store optimisation |
| [obsidian](features/obsidian.md) | Obsidian notes app, on the `Notes` workspace with `Mod+Alt+N` |
| [outlook](features/outlook.md) | Outlook in the Teams Chromium, on the `Work` workspace |
| [printing](features/printing.md) | Driverless printing to network printers, found automatically |
| [prun](features/prun.md) | Prosperous Universe extensions in LibreWolf |
| [roblox](features/roblox.md) | Roblox through Sober |
| [screenshot](features/screenshot.md) | Screenshots on `Print` and `Mod+Shift+S`, copied for pasting into Obsidian |
| [secrets](features/secrets.md) | sops-nix, keys, and wrapping tools with their tokens |
| [secure-boot](features/secure-boot.md) | Secure Boot keys and TPM unlock |
| [ssh](features/ssh.md) | OpenSSH, the host key, and GitHub's host key |
| [theme](features/theme.md) | Colours from the wallpaper, applied to the shell and apps |
| [thunar](features/thunar.md) | Thunar file manager, with phones and USB drives through gvfs, opened with `Mod+E` |
| [teams](features/teams.md) | Teams in its own Chromium, on the `Work` workspace with `Mod+Alt+W` |
| [tpm-unlock](features/tpm-unlock.md) | Unlocks the disk with the TPM |
| [unfree](features/unfree.md) | Allows unfree packages by name |
| [vesktop](features/vesktop.md) | Discord client with Vencord, on the `Chat` workspace with `Mod+Alt+C` |
| [wifi](features/wifi.md) | Wi-Fi networks with keys from sops |
| [workstation](features/workstation.md) | The feature set every host imports |
| [xdg-user-dirs](features/xdg-user-dirs.md) | Standard home folders, created on each boot |

## Hosts

| Host | Hardware |
|---|---|
| [surface-laptop](hosts/surface-laptop.md) | Microsoft Surface Pro (Intel) |
| [tiki-rig](hosts/tiki-rig.md) | Desktop PC (Ryzen 7 5800X, RTX 3080) |

## Users

| User | |
|---|---|
| [ballsten](users/ballsten.md) | Andrew |

## How-to guides

| Guide | When |
|---|---|
| [Add a feature](howto/add-feature.md) | A new feature module, from branch to PR |
| [Add or change a flake input](howto/add-input.md) | A feature needs a new flake, or an input changes |
| [Allow an unfree package](howto/allow-unfree.md) | Evaluation fails with an unfree license |
| [Persist state](howto/persist-state.md) | A program loses its state on reboot |
| [Add a secret](howto/add-secret.md) | A feature needs a password, key or token |
| [Update flake inputs](howto/update-inputs.md) | A `chore/update-inputs` PR |
| [Add a host](howto/add-host.md) | A new machine, such as `tiki-rig` |
| [Install or reinstall a host](howto/install-host.md) | Wiping and installing a machine |
| [Update firmware](howto/update-firmware.md) | Applying firmware or `dbx` updates with fwupd |
| [Turn on Secure Boot](howto/enable-secure-boot.md) | An installed host with Secure Boot off |
| [Enrol the TPM](howto/enroll-tpm.md) | After install, or when it asks for the passphrase again |
| [Recover a host that won't boot](howto/recover-boot.md) | Boot, unlock or login problems |

## Decisions

Why things are the way they are. See [0001](decisions/0001-record-decisions.md)
for the format.

| Record | Decision |
|---|---|
| [0001](decisions/0001-record-decisions.md) | Record design decisions |
| [0002](decisions/0002-dendritic-pattern.md) | The Dendritic pattern with flake-file |
| [0003](decisions/0003-nixos-unstable.md) | Follow nixos-unstable |
| [0004](decisions/0004-format-and-lint.md) | nixfmt-tree, statix and deadnix, enforced in CI |
| [0005](decisions/0005-sops-nix.md) | sops-nix with age keys |
| [0006](decisions/0006-immutable-users.md) | Declarative users, with passwords from sops |
| [0007](decisions/0007-declarative-wifi.md) | Wi-Fi networks are declared, not saved |
| [0008](decisions/0008-wrap-cli-secrets.md) | Command-line tools get their secrets by wrapping |
| [0009](decisions/0009-dev-shell.md) | A complete dev shell, loaded by direnv |
| [0010](decisions/0010-unfree-by-name.md) | Allow unfree packages by name |
| [0011](decisions/0011-linux-surface-kernel.md) | The linux-surface kernel, built locally |
| [0012](decisions/0012-single-purpose-features.md) | Single-purpose features, composed by workstation |
| [0013](decisions/0013-passwordless-sudo.md) | Passwordless sudo for ballsten |
| [0014](decisions/0014-noctalia-desktop.md) | Umbriel and Noctalia from nixpkgs |
| [0015](decisions/0015-user-ssh-key-in-sops.md) | The user's SSH key lives in sops |
| [0016](decisions/0016-impermanence.md) | Impermanence with a btrfs root rollback |
| [0017](decisions/0017-secure-boot.md) | Secure Boot with lanzaboote and our own keys |
| [0018](decisions/0018-tpm-unlock.md) | TPM unlock bound to PCR 7 and PCR 15, without a PIN |
| [0019](decisions/0019-nix-gc.md) | Weekly garbage collection and store optimisation |
| [0020](decisions/0020-fwupd.md) | fwupd on every host, for dbx and firmware updates |
| [0021](decisions/0021-noctalia-theming.md) | Desktop styling with Noctalia, coloured from the wallpaper |
| [0022](decisions/0022-fonts-and-icons.md) | Inter, Fira Code and Tela-dark for fonts and icons |
| [0023](decisions/0023-cursor.md) | graphite-dark cursor at size 24 |
| [0024](decisions/0024-terminal-colours.md) | Fixed terminal hues, blended with the wallpaper |
| [0025](decisions/0025-greeter-theme.md) | The login screen's look is declared, from the default wallpaper |
| [0026](decisions/0026-games-subvolume.md) | The Steam library on its own `/games` subvolume |
| [0027](decisions/0027-tiki-rig-windows.md) | Windows stays on tiki-rig's second disk, with Secure Boot on |
| [0028](decisions/0028-nvidia-driver.md) | NVIDIA's open kernel modules from the stable branch |
| [0029](decisions/0029-host-keys-before-install.md) | Host keys are generated before install, onto the installer stick |
| [0030](decisions/0030-keys-partition-fat32.md) | The installer stick's `KEYS` partition is FAT32 |
| [0031](decisions/0031-prun-feature.md) | Prosperous Universe extensions in their own feature, force-installed |
| [0032](decisions/0032-git-push-over-ssh.md) | git pushes to GitHub over SSH, whatever the remote URL |
| [0033](decisions/0033-noctalia-idle.md) | Noctalia handles idle lock and screen-off |
| [0034](decisions/0034-teams-idle-detection.md) | Teams gets the Idle Detection API through a Brave policy (superseded by 0047) |
| [0035](decisions/0035-sidekick-web.md) | Sidekick Web replaces Awakened PoE Trade (superseded by 0055) |
| [0036](decisions/0036-no-vrr-on-tiki-rig.md) | No variable refresh rate on tiki-rig |
| [0037](decisions/0037-nordvpn-wireguard.md) | NordVPN over WireGuard in NetworkManager |
| [0038](decisions/0038-nordvpn-block-ipv6.md) | Block IPv6 while NordVPN is up |
| [0039](decisions/0039-gnome-keyring.md) | gnome-keyring as the Secret Service |
| [0040](decisions/0040-roblox-sober-flatpak.md) | Roblox through Sober, installed with nix-flatpak |
| [0041](decisions/0041-surface-kernel-rust-patch.md) | Backport the Rust softfloat fix to the Surface kernel |
| [0042](decisions/0042-calculator-pinned-toggle.md) | A pinned calculator, opened and closed with `Mod+C` |
| [0043](decisions/0043-steam-launcher-entries.md) | Launcher entries for Steam games are generated from the library |
| [0044](decisions/0044-mic-noise-suppression.md) | Mic noise suppression with RNNoise in a PipeWire filter-chain |
| [0045](decisions/0045-app-workspaces.md) | Apps on their own named workspaces, toggled with `Mod+Alt+<letter>` |
| [0046](decisions/0046-lock-status.md) | Teams goes Away on lock, through our own `org.gnome.ScreenSaver` |
| [0047](decisions/0047-librewolf-and-teams-chromium.md) | LibreWolf as the browser, with a Chromium only for Teams |
| [0048](decisions/0048-outlook-on-the-work-workspace.md) | Outlook in the Teams Chromium, on the `Work` workspace |
| [0049](decisions/0049-librewolf-bookmark-sync.md) | LibreWolf bookmarks sync through floccus, encrypted, to Google Drive |
| [0050](decisions/0050-losslesscut.md) | LosslessCut on tiki-rig for cutting squash footage, not a full editor |
| [0051](decisions/0051-librewolf-real-time-zone.md) | LibreWolf tells every site the real time zone, not UTC |
| [0052](decisions/0052-librewolf-canvas-extraction.md) | LibreWolf lets pages read back their canvases |
| [0053](decisions/0053-looting-glass.md) | Looting Glass on trial as the PoE price checker, alongside Sidekick (superseded by 0055) |
| [0054](decisions/0054-claude-desktop-fhs.md) | Claude Desktop from Anthropic's .deb, in an FHS environment |
| [0055](decisions/0055-looting-glass-replaces-sidekick.md) | Looting Glass replaces Sidekick as the PoE price checker |
| [0056](decisions/0056-driverless-printing.md) | Driverless printing, with printers discovered over mDNS |

## Writing a page

Each feature, host and user page starts with a short description and a
summary table:

| Row | Contents |
|---|---|
| Module / Directory | The file or directory it documents |
| Aspects | The `flake.modules` names it defines |
| Hosts | Which hosts get it (usually "All, through `workstation`") |
| Inputs | Flake inputs it declares |
| Unfree | Unfree packages it allows (omit if none) |
| Persists | What it keeps under `/persist` |
| Secrets | sops keys it uses |
| Recipes | `just` recipes it relates to (omit if none) |

Then a few sections on anything not obvious from the module: how it fits
with other features, what to do by hand, and known caveats. Don't repeat
what the module's comments already say in full; link to the module or
summarise.

## Layout

| Folder | Contents |
|---|---|
| `features/` | One page per `modules/features/<name>.nix` |
| `hosts/` | One page per `modules/hosts/<host>/` |
| `users/` | One page per `modules/users/<user>/` |
| `howto/` | Step-by-step guides for common tasks |
| `decisions/` | Records of design decisions, numbered `NNNN-<slug>.md` |

`check-docs` (part of `just lint` and `nix flake check`) fails when a
feature, host or user has no page here, or a page has no matching module.
