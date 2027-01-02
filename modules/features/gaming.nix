{ inputs, ... }:
{
  # Steam with Proton-GE and gamemode, plus Path of Exile tools (Path of
  # Building, Looting Glass and Better Trading in LibreWolf).
  # Imported only by hosts that game (tiki-rig), never by workstation.
  #
  # The Steam library is large, so it lives on its own filesystem at /games
  # (the host's @games subvolume) rather than in /persist. See
  # docs/features/gaming.md.
  flake.modules = {
    nixos.gaming =
      { config, pkgs, ... }:
      {
        assertions = [
          {
            # Without it, impermanence would bind the Steam library from a
            # directory on the wiped root, and it would be lost on reboot.
            assertion = config.fileSystems ? "/games";
            message = "gaming: the host needs a /games filesystem for the Steam library (see docs/features/gaming.md).";
          }
        ];

        unfree.packages = [
          "steam"
          "steam-unwrapped"
        ];

        programs = {
          # Also enables 32-bit graphics and the udev rules for Steam
          # controllers and headsets.
          steam = {
            enable = true;
            extraCompatPackages = [ pkgs.proton-ge-bin ];
          };
          # Members of the gamemode group can change the CPU governor without
          # a password; users add themselves.
          gamemode.enable = true;
        };

        # Every home-manager user on the host gets the user side.
        home-manager.sharedModules = [ inputs.self.modules.homeManager.gaming ];

        # Better Trading for Firefox: bookmarks, history and enhancers on the
        # PoE trade site. Needs the librewolf feature, which workstation
        # imports.
        librewolf.extensions."{7396a824-2f77-4f7e-a84c-f0b0ae80cfdc}" = "better-trading-for-firefox";
      };

    homeManager.gaming =
      { lib, pkgs, ... }:
      let
        # Looting Glass, a Wayland-native PoE 1 and 2 price checker: a
        # layer-shell overlay over the game, a virtual keyboard to copy the
        # hovered item and data-control to read it. Not in nixpkgs.
        lootingglass =
          let
            # cxx-qt asks qmake where each Qt module is, so it needs one
            # prefix holding all of them (as rimstack in nixpkgs does).
            qtBuildEnv = pkgs.qt6.env "lootingglass-qt" [ pkgs.kdePackages.qtdeclarative ];
          in
          pkgs.rustPlatform.buildRustPackage (finalAttrs: {
            pname = "lootingglass";
            version = "0.13.3";
            src = pkgs.fetchFromGitHub {
              owner = "looting-glass";
              repo = "desktop";
              tag = "v${finalAttrs.version}";
              hash = "sha256-KomigHsWMz9EI70mwc6kP3XN3XGF1FxYl1wVca0Xops=";
            };
            cargoHash = "sha256-nPqiswCi0xsMEIHCHMewJp+IcgPtRTqKKeZlonFvmpc=";

            nativeBuildInputs = [
              pkgs.pkg-config
              pkgs.kdePackages.wrapQtAppsHook
            ];
            buildInputs = with pkgs.kdePackages; [
              # rustls' crypto (aws-lc-rs), linked to the system copy.
              pkgs.aws-lc
              qtbase
              qtdeclarative
              qtwayland
              qtsvg
              layer-shell-qt
              kirigami
              qqc2-desktop-style
              # KDE's Qt platform theme, which fills the app palette from
              # ~/.config/kdeglobals (Noctalia's colours, from theme).
              plasma-integration
            ];

            # The overlay draws from the app palette, which only a platform
            # theme sets; without one it's Qt's light default. Only for this
            # app, so other Qt apps are left as they are.
            qtWrapperArgs = [ "--set QT_QPA_PLATFORMTHEME kde" ];

            # The Qt setup hook sets QMAKE, so override it here.
            preConfigure = ''
              export QMAKE=${qtBuildEnv}/bin/qmake
            '';

            # The linker puts the build-only Qt prefix in the RPATH, which
            # would keep it and its -dev outputs in the closure. Point it
            # at the Qt libraries themselves.
            preFixup = ''
              patchelf --set-rpath "$(patchelf --print-rpath $out/bin/lootingglass \
                | sed 's#${qtBuildEnv}/lib#${pkgs.kdePackages.qtbase}/lib:${pkgs.kdePackages.qtdeclarative}/lib#')" \
                $out/bin/lootingglass
            '';
            disallowedReferences = [ qtBuildEnv ];

            # The tests need a display.
            doCheck = false;

            # The desktop file's name is the app ID the GlobalShortcuts
            # portal looks up, so keep it.
            postInstall = ''
              install -Dm644 data/dev.lootingglass.LootingGlass.desktop \
                $out/share/applications/dev.lootingglass.LootingGlass.desktop
              install -Dm644 data/icons/dev.lootingglass.LootingGlass.svg \
                $out/share/icons/hicolor/scalable/apps/dev.lootingglass.LootingGlass.svg
            '';

            meta = {
              description = "Wayland-native price checker for Path of Exile 1 and 2";
              homepage = "https://github.com/looting-glass/desktop";
              license = lib.licenses.gpl3Plus;
              mainProgram = "lootingglass";
            };
          });

        # Writes a launcher entry for each installed Steam game, from the
        # library's app manifests, and removes the entries of games that
        # are gone. Steam's own entries are removed too: Steam only writes
        # them on install, and they'd be wiped on the next boot anyway
        # (docs/decisions/0043-steam-launcher-entries.md).
        steam-launcher-entries = pkgs.writeShellApplication {
          name = "steam-launcher-entries";
          runtimeInputs = with pkgs; [
            coreutils
            findutils
            gnugrep
            gnused
          ];
          text = ''
            steam="$HOME/.local/share/Steam"
            apps="''${XDG_DATA_HOME:-$HOME/.local/share}/applications"
            mkdir -p "$apps"

            # The value of a top-level "key" "value" line in a VDF file.
            vdf() {
              sed -n "s/^[[:space:]]*\"$1\"[[:space:]]*\"\(.*\)\"[[:space:]]*$/\1/p" "$2" | head -n 1
            }

            # Every library folder, the default one first.
            libraries() {
              echo "$steam"
              if [ -f "$steam/steamapps/libraryfolders.vdf" ]; then
                sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' \
                  "$steam/steamapps/libraryfolders.vdf"
              fi
            }

            declare -A wanted=()
            while IFS= read -r library; do
              for manifest in "$library"/steamapps/appmanifest_*.acf; do
                [ -f "$manifest" ] || continue
                appid=$(vdf appid "$manifest")
                name=$(vdf name "$manifest")
                [ -n "$appid" ] && [ -n "$name" ] || continue
                # Steam tools have manifests too, but aren't games.
                case "$name" in
                  Proton* | "Steam Linux Runtime"* | "Steamworks Common Redistributables") continue ;;
                esac

                # The small icon Steam shows in its library list.
                icon=$(find "$steam/appcache/librarycache/$appid" -maxdepth 1 \
                  -name '*.jpg' -print -quit 2>/dev/null || true)

                entry="$apps/steam-game-$appid.desktop"
                wanted["$entry"]=1
                content="[Desktop Entry]
            Type=Application
            Name=$name
            Comment=Play $name on Steam
            Exec=steam steam://rungameid/$appid
            Icon=''${icon:-steam}
            Terminal=false
            Categories=Game;
            X-Steam-AppId=$appid"
                # Only write on a change, so the path unit watching this
                # folder settles after one run.
                if [ "$(cat "$entry" 2>/dev/null)" != "$content" ]; then
                  printf '%s\n' "$content" >"$entry"
                fi
              done
            done < <(libraries | sort -u)

            # Steam's own entries, and ours for games no longer installed.
            for entry in "$apps"/*.desktop; do
              [ -f "$entry" ] || continue
              grep -q 'steam://rungameid/' "$entry" || continue
              [ -n "''${wanted[$entry]:-}" ] || rm -f "$entry"
            done
          '';
        };

        # Manages PoE 2 build planner files (.build) in the game's
        # BuildPlanner folder in its Proton prefix. With no arguments, a
        # menu installs builds from the zips in Downloads, removes installed
        # ones and deletes the zips; given zips or .build files, it installs
        # those.
        poe2-build = pkgs.writeShellApplication {
          name = "poe2-build";
          runtimeInputs = with pkgs; [
            coreutils
            diffutils
            findutils
            gum
            unzip
            xdg-user-dirs
          ];
          text = ''
            dest="$HOME/.local/share/Steam/steamapps/compatdata/2694490/pfx/drive_c/users/steamuser/Documents/My Games/Path of Exile 2"
            if [ ! -d "$dest" ]; then
              echo "poe2-build: no PoE 2 Proton prefix at $dest; start the game once first." >&2
              exit 1
            fi
            dest="$dest/BuildPlanner"
            mkdir -p "$dest"

            downloads=$(xdg-user-dir DOWNLOAD)
            # xdg-user-dir answers $HOME when the folder isn't configured.
            [ "$downloads" != "$HOME" ] || downloads="$HOME/Downloads"

            work=$(mktemp -d)
            trap 'rm -rf "$work"' EXIT

            # Unpacks a zip's builds into $work/out, flat, as the game only
            # lists the folder's own files. Fails if the zip has none.
            unpack() {
              rm -rf "$work/out"
              mkdir "$work/out"
              unzip -q -o -j -C "$1" '*.build' -d "$work/out" >/dev/null 2>&1 || true
              [ -n "$(find "$work/out" -type f -print -quit)" ]
            }

            # Whether every build in $work/out is installed, unchanged.
            unpacked_installed() {
              local build
              for build in "$work/out"/*; do
                cmp -s "$build" "$dest/''${build##*/}" || return 1
              done
            }

            install_file() {
              local build
              if [ ! -f "$1" ]; then
                echo "poe2-build: $1: not a file" >&2
                return 1
              fi
              case "''${1,,}" in
                *.zip)
                  if ! unpack "$1"; then
                    echo "poe2-build: $1: no .build files" >&2
                    return 1
                  fi
                  for build in "$work/out"/*; do
                    cp -f "$build" "$dest/" || return 1
                    echo "installed ''${build##*/}"
                  done
                  ;;
                *.build)
                  cp -f "$1" "$dest/" || return 1
                  echo "installed ''${1##*/}"
                  ;;
                *)
                  echo "poe2-build: $1: not a .zip or .build file" >&2
                  return 1
                  ;;
              esac
            }

            # Sorts the build zips in Downloads, newest first, into
            # $installed and $available.
            scan_downloads() {
              local zip
              installed=()
              available=()
              [ -d "$downloads" ] || return 0
              while IFS= read -r zip; do
                unpack "$downloads/$zip" || continue
                if unpacked_installed; then
                  installed+=("$zip")
                else
                  available+=("$zip")
                fi
              done < <(find "$downloads" -maxdepth 1 -type f -iname '*.zip' -printf '%T@ %f\n' \
                | sort -rn | cut -d ' ' -f 2-)
            }

            # Lets the user pick any of the items after the header, into
            # $picked. Fails if they cancel or pick nothing.
            pick() {
              local header="$1" out
              shift
              out=$(printf '%s\n' "$@" | gum choose --no-limit --height 15 --header "$header") || return 1
              [ -n "$out" ] || return 1
              mapfile -t picked <<<"$out"
            }

            menu_install() {
              local zip
              scan_downloads
              for zip in "''${installed[@]}"; do
                echo "already installed: $zip"
              done
              if [ "''${#available[@]}" -eq 0 ]; then
                echo "No builds to install in $downloads."
                return
              fi
              pick "Install which builds?" "''${available[@]}" || return 0
              for zip in "''${picked[@]}"; do
                install_file "$downloads/$zip" || true
              done
            }

            menu_remove() {
              local build builds
              mapfile -t builds < <(find "$dest" -maxdepth 1 -type f -iname '*.build' -printf '%f\n' | sort -f)
              if [ "''${#builds[@]}" -eq 0 ]; then
                echo "No builds are installed."
                return
              fi
              pick "Remove which builds?" "''${builds[@]}" || return 0
              gum confirm "Remove ''${#picked[@]} installed build(s)?" || return 0
              for build in "''${picked[@]}"; do
                rm -f -- "$dest/$build"
                echo "removed $build"
              done
            }

            menu_clear() {
              local zip
              scan_downloads
              if [ "$((''${#installed[@]} + ''${#available[@]}))" -eq 0 ]; then
                echo "No build zips in $downloads."
                return
              fi
              for zip in "''${available[@]}"; do
                echo "not installed: $zip"
              done
              pick "Delete which zips from Downloads?" "''${installed[@]}" "''${available[@]}" || return 0
              gum confirm "Delete ''${#picked[@]} zip(s) from Downloads?" || return 0
              for zip in "''${picked[@]}"; do
                rm -f -- "$downloads/$zip"
                echo "deleted $zip"
              done
            }

            if [ "$#" -gt 0 ]; then
              status=0
              for src in "$@"; do
                install_file "$src" || status=1
              done
              exit "$status"
            fi

            if [ ! -t 0 ]; then
              echo "poe2-build: the menu needs a terminal; or give the files to install" >&2
              exit 1
            fi
            while action=$(gum choose --header "PoE 2 builds" "Install" "Remove" "Clear cache" "Quit"); do
              case "$action" in
                Install) menu_install ;;
                Remove) menu_remove ;;
                "Clear cache") menu_clear ;;
                *) break ;;
              esac
            done
          '';
        };
      in
      {
        home = {
          packages = with pkgs; [
            lootingglass
            poe2-build
            rusty-path-of-building
          ];

          persistence = {
            # Steam client, game library and Proton prefixes (saves for games
            # without Steam Cloud).
            "/games".directories = [ ".local/share/Steam" ];
            "/persist".directories = [
              # Saves and settings of Unity games (e.g. Valheim).
              ".config/unity3d"
              # Path of Building for PoE 1 and 2: builds and settings.
              ".local/share/RustyPathOfBuilding1"
              ".local/share/RustyPathOfBuilding2"
              # Looting Glass: settings, league and theme (config.toml).
              ".config/lootingglass"
            ];
          };
        };

        # Looting Glass registers its shortcuts through Umbriel's
        # GlobalShortcuts portal, asking for Ctrl+D. Umbriel binds can't be
        # limited to the game, so that would take Ctrl+D from every app;
        # Mod+D is free. Umbriel asks once to approve it.
        programs.umbriel.settings.global_shortcuts."dev.lootingglass.LootingGlass"."price-check" = "Mod+D";

        systemd.user = {
          services = {
            # Run at login, and by the path unit below.
            steam-launcher-entries = {
              Unit.Description = "Launcher entries for installed Steam games";
              Service = {
                Type = "oneshot";
                ExecStart = lib.getExe steam-launcher-entries;
              };
              Install.WantedBy = [ "default.target" ];
            };
          };

          # A game's manifest appears or goes when it's installed or
          # uninstalled. Steam writes its own entry after installing, so
          # the applications folder is watched too, to replace it.
          paths.steam-launcher-entries = {
            Unit.Description = "Watch the Steam library for installed and removed games";
            Path.PathChanged = [
              "%h/.local/share/Steam/steamapps"
              "%h/.local/share/applications"
            ];
            Install.WantedBy = [ "default.target" ];
          };
        };
      };
  };
}
