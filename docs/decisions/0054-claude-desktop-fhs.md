# 0054: Claude Desktop from Anthropic's .deb, in an FHS environment

- **Status:** Accepted, 2026-12-08

## Context

Anthropic released Claude Desktop for Linux as a beta in mid-2026. It's
distributed only as a `.deb` through an apt repository for Debian and
Ubuntu. It isn't in nixpkgs.

The `.deb` is an Electron app with several native parts: Node addons, a
Go helper and a bundled `virtiofsd` for Cowork's VM, and a native
messaging host. Cowork also looks for QEMU at `/usr/bin/qemu-system-x86_64`
and OVMF firmware under `/usr/share/OVMF`. Both paths are hard-coded in
the minified app, with no setting or environment variable to change them.

## Decision

Fetch the `.deb` by version and hash, unpack it as-is, and run it in a
`buildFHSEnv` built on `appimageTools.defaultFhsEnvArgs`. Add `qemu_kvm`
and nixpkgs' OVMF to the environment at Debian's paths. Bump the version
by hand in `chore/update-inputs` PRs, like the other pinned packages.

## Consequences

- The app's binaries, and the Claude Code binary it downloads, run as
  shipped, with no `patchelf` to keep up with the bundle's contents.
- Cowork works where the CPU has hardware virtualisation, with no patch
  to the app's JavaScript.
- Updates wait for an input update PR rather than arriving with the
  vendor's releases.
- The FHS environment and QEMU add to the closure of every host.

## Alternatives considered

- **`autoPatchelfHook` and `makeWrapper`, without an FHS environment:**
  smaller, but Cowork couldn't find QEMU or the firmware without editing
  the paths in `app.asar`, and the Claude Code binary the app downloads
  at run time would need patching too.
- **Edit the paths in `app.asar`:** fragile in minified, bundled code
  that changes with every release.
- **Community repackages** (claude-desktop-linux-flake,
  claude-desktop-debian): built from the Windows release, from before the
  official Linux build existed. They may lag behind it or be dropped.
- **Use claude.ai in LibreWolf:** no Claude Code sessions or Cowork.
