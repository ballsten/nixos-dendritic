# claude-desktop

[Claude Desktop](https://claude.ai/download), Anthropic's desktop app:
Chat, Claude Code and Cowork. The Linux build is in beta.

| | |
|---|---|
| Module | `modules/features/claude-desktop.nix` |
| Aspects | `nixos.claude-desktop`, `homeManager.claude-desktop` |
| Hosts | All, through `workstation` |
| Inputs | None |
| Unfree | `claude-desktop` |
| Persists | `~/.config/Claude` (login, settings, Code sessions, and the Cowork VM image in `vm_bundles`, several GB) |
| Secrets | None |

Every home-manager user on the host gets it through
`home-manager.sharedModules`.

## Packaging

Anthropic only ships Linux builds as a `.deb` for Debian and Ubuntu, and
it isn't in nixpkgs. The module fetches the `.deb` from Anthropic's apt
repository by version and hash, unpacks it, and runs it in a
`buildFHSEnv` with the libraries from `appimageTools`, so the bundled
binaries run without patching. [0054](../decisions/0054-claude-desktop-fhs.md)
explains why. The app doesn't update itself on Linux; new versions come
from bumping the pin (see
[Update flake inputs](../howto/update-inputs.md#5-check-pinned-packages)).

The `.deb`'s `chrome-sandbox` is setuid, which the store can't hold. It's
unpacked without the bit, and Electron uses its user-namespace sandbox
instead.

The `.deb`'s post-install script registers an apt source, an AppArmor
profile, a GNOME Shell search provider and a `ccd` launcher. None of that
applies here and none of it is done. The MIME types for `.mcpb`, `.dxt`
and `.skill` files are installed.

## Login and the keyring

The app is started with `--password-store=gnome-libsecret`, so it keeps
its secrets in gnome-keyring from the [keyring](keyring.md) feature.
Without the flag it falls back to a plaintext store and logs that the
session won't persist.

Sign-in starts in the browser. At start the app narrows its own `PATH` to
system directories (`/usr/bin`, `/run/current-system/sw/bin` and a few
others), and opens links with `xdg-open` under that `PATH`. LibreWolf is
a home-manager package in `/etc/profiles/per-user/<user>/bin`, so
`xdg-open` couldn't find it, and clicking **Continue with Google** did
nothing. The FHS environment's `xdg-open` instead passes the link to the
real one through `systemd-run --user`, which has the full `PATH`, as
Sidekick does in [gaming](gaming.md). The browser then runs outside the
sandbox and stays open when Claude closes. Claude Code sessions in the
app get the login shell's `PATH` back, so this only affects opening
links and files.

Sign-in comes back to the app through a `claude://` link. The app
registers itself as the handler by writing `mimeapps.list`, which
home-manager takes back on a switch, so the handler is also declared in
the module.

The `CLAUDE_CONFIG_DIR` set by [ballsten](../users/ballsten.md) reaches
the app too, so its Claude Code sessions share `~/.claude` with the CLI.

## Cowork

Cowork runs its agent in a QEMU virtual machine. The app looks for
`/usr/bin/qemu-system-x86_64` and OVMF firmware under `/usr/share/OVMF`
only, so the FHS environment puts `qemu_kvm` and nixpkgs' OVMF at those
paths. It uses its own bundled `virtiofsd`.

It also needs `/dev/kvm` and `/dev/vhost-vsock`, which NixOS creates
world-writable, so no `kvm` group membership is needed. `/dev/kvm` only
exists when the CPU's virtualisation extensions are on in the firmware
setup (SVM on AMD, VT-x on Intel). Without it the app says Cowork is
unsupported; Chat and Code still work.

Cowork downloads its VM image into `~/.config/Claude/vm_bundles` on first
use. That's several gigabytes in `/persist`, and the app wants about
25 GB free.

Computer use and dictation aren't available in the Linux beta.
