# Update flake inputs

Input revisions are updated in their own PR, never as part of a feature.

## 1. Branch and update

```sh
git switch main && git pull
git switch -c chore/update-inputs
just update                # every input; or: just update nixpkgs umbriel
```

`just update` regenerates `flake.nix`, runs `nix flake update` and prints
a table of the inputs whose lock changed, with old and new revision and
date, ready to paste into the PR. Only `flake.lock` changes.

Inputs pinned to a tag (such as `lanzaboote`) stay on that tag; bump those
by editing the module, as in
[Add or change a flake input](add-input.md#change-an-input).

## 2. Build every host

```sh
just check
just build surface-laptop
```

`just check` also validates each host's generated Umbriel config with the
updated Umbriel ([desktop](../features/desktop.md#user-side)). If it
fails, the release changed the config syntax: fix the config in the
update PR, using the Umbriel docs for the new version (`docs/user` in the
`umbriel` input's source).

A nixpkgs update usually changes the linux-surface kernel, which isn't in
the binary cache and takes about two hours to build. Run that build in a
terminal rather than in the background of another task.

## 3. Compare closures

For each host:

```sh
old=$(nix build --no-link --print-out-paths "git+file://$PWD?ref=main#nixosConfigurations.<host>.config.system.build.toplevel")
new=$(nix build --no-link --print-out-paths ".#nixosConfigurations.<host>.config.system.build.toplevel")
nvd diff "$old" "$new"
```

## 4. Check workarounds

Some features work around a missing upstream feature and can go once the
upstream catches up. Check each one against the updated build, and note
the result in the PR:

| Workaround | Check | Redundant when |
|---|---|---|
| [lock-status](../features/lock-status.md) | `strings $(nix eval --raw .#nixosConfigurations.tiki-rig.pkgs.noctalia)/bin/.noctalia-wrapped \| grep -cx GetActive` | the count is above 0 (`-x`, so `GetActivePlayer` doesn't match): Noctalia's `org.freedesktop.ScreenSaver` has `GetActive` |

When a check passes, remove the workaround in its own PR, not in the
update PR.

A new workaround adds a row here.

## 5. Check pinned packages

Some packages aren't in nixpkgs or a flake input, so `nix flake update`
doesn't move them: the feature's module fetches a release by `version`
and `hash`. Check each one for a newer release:

| Package | Module | Latest release |
|---|---|---|
| [Looting Glass](../features/gaming.md#looting-glass) | `modules/features/gaming.nix` | `gh release view -R looting-glass/desktop --json tagName -q .tagName` |
| [Claude Desktop](../features/claude-desktop.md) | `modules/features/claude-desktop.nix` | `curl -fsSL https://downloads.claude.ai/claude-desktop/apt/stable/dists/stable/main/binary-amd64/Packages \| grep "^Version:" \| sort -V \| tail -1` |

If there's a newer one, set `version` to it, then get the new `hash`:

```sh
nix store prefetch-file --json <url with the new version> | jq -r .hash
```

Looting Glass is built from source, so it has a `cargoHash` too. Set
`hash` and `cargoHash` to `lib.fakeHash`, build, and copy each `got:`
hash from the errors (the source first, then the vendored crates).

Commit each bump separately from `flake.lock`, and list it with the
inputs in the PR description. The `nvd diff` in step 3 shows it too, so
build after bumping.

A new package pinned like this adds a row here.

Some flake inputs are pinned to a release tag instead, so `nix flake
update` keeps them where they are. Bump each to match:

| Input | Module | Bump when |
|---|---|---|
| `umbriel` | `modules/features/desktop.nix` | the `umbriel-input-<host>` checks fail: nixpkgs moved to another Umbriel. Set `umbrielVersion` to that version, then `nix run .#write-flake` and `nix flake lock` |

A new input pinned to a tag adds a row here.

## 6. Open the PR

Paste the table `just update` printed (`git diff flake.lock` has the same
revisions), and summarise the `nvd diff` output in "Manual testing":
kernel and systemd version changes, and anything removed, are the ones to
look at before switching.

Check the release notes of anything with breaking changes, such as the
nixos-unstable and home-manager changelogs, for options this repo sets.
