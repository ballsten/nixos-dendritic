# gaming

Steam with Proton-GE and gamemode, plus Path of Exile tools. Only hosts
that game import it; it is never part of `workstation`.

| | |
|---|---|
| Module | `modules/features/gaming.nix` |
| Aspects | `nixos.gaming`, `homeManager.gaming` |
| Hosts | `tiki-rig` (#9) |
| Inputs | None |
| Unfree | `steam`, `steam-unwrapped` |
| Persists | `~/.local/share/Steam` on `/games`; `~/.config/unity3d`, `~/.local/share/RustyPathOfBuilding1`, `~/.local/share/RustyPathOfBuilding2` and `~/.config/lootingglass` on `/persist` |
| Secrets | None |

## System side

- `programs.steam`, with GE-Proton added as a compatibility tool. Steam
  also turns on 32-bit graphics and the udev rules for Steam controllers.
- `programs.gamemode`. It changes the CPU governor through polkit, which
  only allows members of the `gamemode` group without a password, so a
  user who games adds themselves to it (ballsten does whenever
  `programs.gamemode.enable` is set). Run a game with
  `gamemoderun %command%` in its Steam launch options.
- [Better Trading](#better-trading) in LibreWolf, for the PoE trade site.

## User side

Every home-manager user on the host gets `rusty-path-of-building` (Path of
Building for PoE 1 and 2), [`poe2-build`](#installing-poe-2-builds),
[Looting Glass](#looting-glass) and [launcher entries for Steam games](#steam-games-in-the-launcher) through
`home-manager.sharedModules`.

## Steam games in the launcher

Every installed Steam game has an entry in Noctalia's launcher, in the
Game category, so it can be started without opening Steam first
([0043](../decisions/0043-steam-launcher-entries.md)).

- **Generated, not persisted:** the `steam-launcher-entries` user service
  reads each library's `steamapps/appmanifest_*.acf` files. It writes
  `~/.local/share/applications/steam-game-<appid>.desktop` for each game,
  which runs `steam steam://rungameid/<appid>`. Those files are wiped on
  boot and written again at login, so nothing new is persisted.
- **Kept current:** a path unit runs the service again whenever
  `~/.local/share/Steam/steamapps` changes, so installing or uninstalling a
  game adds or removes its entry. Noctalia notices the change on its own.
- **Steam's own entries:** Steam still writes `<Game>.desktop` when it
  installs a game. The service removes it, so the game isn't listed twice.
  For the same reason it also watches `~/.local/share/applications`; it
  only writes a file when its content changes, so the watch settles after
  one run. Steam's `~/Desktop` shortcut isn't touched, and is wiped on boot.
- **Icons:** the small icon Steam shows in its library list, a 32x32 JPEG
  in `appcache/librarycache/<appid>/`, used by absolute path. A game Steam
  has no cached icon for gets the Steam icon.
- **Not games:** Proton, Steam Linux Runtime and Steamworks Common
  Redistributables have manifests too, and are skipped by name.
- **gamemode:** entries don't add `gamemoderun`. Set it in a game's Steam
  launch options, as before.
- **Run by hand:** `systemctl --user start steam-launcher-entries`.

## Looting Glass

[Looting Glass](https://github.com/looting-glass/desktop) price-checks
Path of Exile 1 and 2 items over the game, without leaving it: hover an
item and press <kbd>Mod</kbd>+<kbd>D</kbd>. It replaced Sidekick, a
price checker in the browser, after a trial
([0055](../decisions/0055-looting-glass-replaces-sidekick.md)). Its
Umbriel support is still marked experimental upstream.

- **How it works on Umbriel:** the app shows its price over the game as
  a layer-shell surface. It copies the hovered item by typing
  <kbd>Ctrl</kbd>+<kbd>C</kbd> on a Wayland virtual keyboard, reads the
  clipboard through data-control, and refocuses the game with
  `umbriel msg window-focus`. Its window shows what it picked under
  *Settings → Shortcuts*.
- **Shortcut:** the app registers its shortcuts through Umbriel's
  GlobalShortcuts portal, so they only exist while it runs. It asks for
  <kbd>Ctrl</kbd>+<kbd>D</kbd>, but Umbriel binds can't be limited to the
  game, and that would take <kbd>Ctrl</kbd>+<kbd>D</kbd> from every app.
  `gaming` overrides it to <kbd>Mod</kbd>+<kbd>D</kbd> in
  `programs.umbriel.settings.global_shortcuts`. The first time, Umbriel
  shows an approval panel; press <kbd>Enter</kbd> on the real keyboard.
  The approval is kept ([desktop](desktop.md)). Its other shortcuts
  (item info, manual check, switching game) have no key; add them to the
  same table to use them.
- **Colours:** keep its *System* theme. Its controls then use KDE's
  style, and its overlay draws from the Qt app palette. Both come from
  Noctalia's colours in `kdeglobals` ([theme](theme.md#templates)). Only
  a platform theme fills that palette, so the wrapper sets
  `QT_QPA_PLATFORMTHEME=kde` (from `plasma-integration`), for this app
  only. Without it, the overlay is Qt's default light palette, with
  barely readable text. qt6ct with Noctalia's `qt` template was tried
  too. It costs 1 MiB rather than about 260 MiB, but its font settings
  made the overlay overflow, and the item name was hard to read.
- **Starting it:** **Looting Glass** in the launcher. It stays in the
  tray (Noctalia's) until quit from there.
- **Package:** not in nixpkgs. `gaming.nix` builds it from source with
  `rustPlatform.buildRustPackage`, Qt 6 and LayerShellQt. cxx-qt finds
  Qt through qmake, so the build points `QMAKE` at a `qt6.env` holding
  qtbase and qtdeclarative. rustls' crypto links to nixpkgs' `aws-lc`.
  To update, change `version`, `hash` and `cargoHash`; every input
  update checks for a new release
  ([Update flake inputs](../howto/update-inputs.md#5-check-pinned-packages)).
  The app doesn't update itself when run from the Nix store; it only
  says a new version exists, so ignore that notice.
- **Data:** settings, league and theme in `~/.config/lootingglass`, which
  is persisted. `~/.local/state/lootingglass` only holds its lock file
  and is wiped.

## Installing PoE 2 builds

Build guides for the game's build planner come as zips of `.build`
files, which the game reads from `Documents/My Games/Path of Exile
2/BuildPlanner` in its Proton prefix (app 2694490). `poe2-build` manages
them. With no arguments it opens a menu; in its lists, <kbd>x</kbd>
selects, <kbd>Enter</kbd> accepts and <kbd>Esc</kbd> goes back.

- **Install** lists the zips in Downloads that hold `.build` files, newest
  first. A zip whose builds are all installed already is named above the
  list but can't be selected. The contents are compared, not just the
  names, so a guide's updated zip is offered again and overwrites the old
  builds.
- **Remove** deletes installed builds, one `.build` file each. The game's
  folder is flat, so which zip a build came from isn't known.
- **Clear cache** deletes build zips from Downloads, installed or not.
  Zips without `.build` files are never listed.

Remove and Clear cache ask for confirmation first. Installing leaves the
zip in Downloads; Clear cache is what deletes it.

`poe2-build <file>...` skips the menu and installs the zips or `.build`
files given.

It's a script rather than a fish function so it brings its own `unzip`
and `gum` and runs from any shell. It only knows the default Steam
library, and stops if the game's prefix isn't there yet.

The builds are kept with the rest of the Steam library on
[`/games`](#the-games-filesystem).

## Better Trading

[Better Trading for Firefox](https://github.com/appaKappaK/better-trading-for-firefox)
adds a side panel to the Path of Exile trade site
(`pathofexile.com/trade`): bookmarked searches in folders, search history
and enhancers on the listings. `gaming` adds it to `librewolf.extensions`,
so LibreWolf force-installs it on gaming hosts only. It keeps its
bookmarks and history in extension storage in the LibreWolf profile,
which [librewolf](librewolf.md) persists.

It's a fork of the original Better Trading, whose Firefox listing is no
longer on addons.mozilla.org.

## The `/games` filesystem

The Steam library is far bigger than everything else persisted (over 400G
on tiki-rig), so it isn't in `/persist`. The host provides a separate
filesystem at `/games`, the `@games` btrfs subvolume in its `disk.nix`,
marked `neededForBoot` as impermanence requires. `home.persistence."/games"`
binds `~/.local/share/Steam` from it.

Evaluation fails with an assertion if a host imports `gaming` without a
`/games` filesystem. Otherwise the library would be bound from a directory
on the wiped root and lost on reboot.

The library includes `steamapps/compatdata`, the Proton prefixes, which
hold saves for games without Steam Cloud. `steamapps/shadercache` can be
deleted at any time; Steam rebuilds it.

See [0026](../decisions/0026-games-subvolume.md) for why.
