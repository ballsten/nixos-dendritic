# 0055: Looting Glass replaces Sidekick

- **Status:** Accepted, 2026-12-17
- **Issue:** #160
- **Supersedes:** [0053](0053-looting-glass.md), which put Looting Glass
  on trial alongside Sidekick, and [0035](0035-sidekick-web.md), which
  chose Sidekick's web variant

## Context

[0053](0053-looting-glass.md) installed
[Looting Glass](../features/gaming.md#looting-glass) next to Sidekick's
web variant. Sidekick was to stay until Looting Glass had proved itself
in play, and a later decision would remove one of them.

Looting Glass has now been used for price checks in Path of Exile on
`tiki-rig` and does the job: one key in game, with the price shown over
the game and focus left on it.

## Decision

Remove Sidekick from `gaming`: its AppImage package, the `sidekick` user
service, the `sidekick-open` launcher and its two launcher entries, the
persisted `~/.config/sidekick`, and its row in the pinned-packages check
of [Update flake inputs](../howto/update-inputs.md#5-check-pinned-packages).
Looting Glass is the only price checker.

## Consequences

- One price checker to keep current instead of two. Sidekick's AppImage
  and its `appimageTools` wrapper (with .NET's `icu` and `openssl`) are
  gone from the closure.
- Price checks rely on a single young app (v0.x) whose Umbriel support
  upstream still calls experimental. If a release breaks it, there's no
  fallback installed until one is added back.
- Sidekick's settings in `/persist/home/<user>/.config/sidekick` are no
  longer bind-mounted. They can be deleted by hand.
- The PoE trade site in LibreWolf, with Better Trading, is still there
  for searches Looting Glass doesn't cover.

## Alternatives considered

- **Keep both:** Sidekick would be a fallback, but it costs a pinned
  AppImage bumped in every input update, and it wasn't being used.
- **Keep Sidekick, remove Looting Glass:** brings back the window
  switching for every price check that 0053 set out to remove.
