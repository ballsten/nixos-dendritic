# 0053: Looting Glass on trial as the PoE price checker

- **Status:** Superseded by
  [0055](0055-looting-glass-replaces-sidekick.md), which ends the trial
  and removes Sidekick.

## Context

[Sidekick](../features/gaming.md#sidekick)'s web variant price-checks
items in the browser: hover an item, <kbd>Ctrl</kbd>+<kbd>C</kbd>, switch
to the browser, paste, switch back. That takes several steps per item,
and the switching causes #115 (a modifier held while switching back
doesn't count in the game). Path of Exile runs as a native Wayland window
(`PROTON_ENABLE_WAYLAND=1`), and the overlays tried before (Sidekick's
desktop build, Awakened PoE Trade) rely on X11 hooks that can't see it.

Umbriel has the protocols a Wayland-native overlay needs: wlr-layer-shell,
a virtual keyboard, data-control for the clipboard, and a GlobalShortcuts
portal. #160 surveyed the tools that use them.

## Decision

Install [Looting Glass](https://github.com/looting-glass/desktop) in
`gaming`, built from source, alongside Sidekick. Its price-check shortcut
is <kbd>Mod</kbd>+<kbd>D</kbd>, set through Umbriel's `global_shortcuts`
table. Sidekick stays until Looting Glass has proved itself in play; a
later decision removes one of them.

## Consequences

- A price check is one key in game, and focus stays on the game, so the
  window switching behind #115 goes away for price checks.
- Covers PoE 1 and PoE 2.
- Umbriel support arrived in v0.10.0 and upstream calls it experimental;
  nobody had run it with the game before this trial.
- It's young (v0.x, frequent releases), so every input update checks it
  for a new release, and a bump needs both `hash` and `cargoHash`.
- Umbriel's shortcut approvals are now persisted, for this and any later
  app that uses the portal.
- <kbd>Ctrl</kbd>+<kbd>D</kbd>, the key every PoE trade tool uses, isn't
  used, so muscle memory from Windows doesn't carry over.

## Alternatives considered

- **Keep only Sidekick's web variant:** works, but keeps the switching
  and #115.
- **Sidekick's desktop build:** its Wayland support targets KDE (Remote
  Control portal, `xsel` clipboard), and its Linux hotkey blocking is off
  for now.
- **Divvy:** a generic `divvy --trigger` bind would work on Umbriel, but
  it's PoE 2 only and was two days old.
- **Exiled Exchange 2 and its forks, poe2-overlay:** upstream EE2 doesn't
  support Linux; the forks and poe2-overlay only target KDE or Hyprland.
- **<kbd>Ctrl</kbd>+<kbd>D</kbd> as the key:** Umbriel binds are global,
  so it would stop working in every other app (EOF in terminals, bookmark
  in LibreWolf) while Looting Glass runs.
- **A `spawn lootingglass trigger` keybind:** the app only listens on its
  trigger socket when no GlobalShortcuts portal is found, and Umbriel has
  one.
