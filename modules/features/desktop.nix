{ inputs, ... }:
let
  # The Umbriel release the umbriel input is pinned to. It has to match the
  # Umbriel that nixpkgs installs, so the home-manager module's options
  # match the binary.
  umbrielVersion = "1.0.0";
in
{
  # Only for its home-manager module (programs.umbriel.settings). The
  # compositor itself comes from nixpkgs via the NixOS programs.umbriel.
  flake-file.inputs.umbriel = {
    url = "github:noctalia-dev/umbriel/v${umbrielVersion}";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # umbriel-input-<host> fails when the host's Umbriel isn't the release
  # the input is pinned to, so an input update that moves nixpkgs' Umbriel
  # also bumps the pin.
  #
  # umbriel-config-<host>-<user> checks each host's generated Umbriel
  # config with that host's Umbriel, so a release that changes the config
  # syntax fails `nix flake check` instead of dropping keybinds at login.
  # Warnings fail it too: Umbriel only warns about a keybind it ignores.
  perSystem =
    {
      pkgs,
      lib,
      system,
      ...
    }:
    {
      checks =
        lib.concatMapAttrs
          (
            host: nixos:
            lib.optionalAttrs nixos.config.programs.umbriel.enable {
              "umbriel-input-${host}" =
                let
                  inherit (nixos.config.programs.umbriel.package) version;
                in
                pkgs.runCommand "umbriel-input-${host}" { } (
                  if version == umbrielVersion then
                    "touch $out"
                  else
                    ''
                      echo "${host} runs Umbriel ${version}, but the umbriel input is pinned to v${umbrielVersion}." >&2
                      echo "Set umbrielVersion in modules/features/desktop.nix to ${version}." >&2
                      exit 1
                    ''
                );
            }
            // lib.concatMapAttrs (
              user: hm:
              lib.optionalAttrs (hm.programs.umbriel.enable or false) {
                "umbriel-config-${host}-${user}" =
                  pkgs.runCommand "umbriel-config-${host}-${user}"
                    {
                      nativeBuildInputs = [
                        nixos.config.programs.umbriel.package
                        pkgs.jq
                      ];
                    }
                    ''
                      export HOME=$TMPDIR
                      umbriel config validate --json \
                        -c ${hm.xdg.configFile."umbriel/config.toml".source} >result.json || true
                      if ! jq -e '.valid and (.diagnostics == [])' result.json >/dev/null; then
                        jq -r '.diagnostics[] | "\(.severity): \(.message)"' result.json >&2
                        exit 1
                      fi
                      touch $out
                    '';
              }
            ) (nixos.config.home-manager.users or { })
          )
          (
            lib.filterAttrs (
              _: nixos: nixos.pkgs.stdenv.hostPlatform.system == system
            ) inputs.self.nixosConfigurations
          );
    };

  # Umbriel compositor, Noctalia shell and noctalia-greeter. Umbriel runs as a
  # systemd user session that pulls in graphical-session.target, which starts
  # the Noctalia user service.
  flake.modules.nixos.desktop = {
    programs = {
      umbriel.enable = true;
      # System side of Noctalia: xdg sounds and the services its widgets use
      # (NetworkManager, Bluetooth, UPower, power-profiles-daemon). The shell
      # itself runs from home-manager below.
      noctalia = {
        enable = true;
        recommendedServices.enable = true;
      };
    };

    services = {
      displayManager.noctalia-greeter.enable = true;

      pipewire = {
        enable = true;
        alsa.enable = true;
        pulse.enable = true;
      };
    };

    security.rtkit.enable = true;

    # Bluetooth (from Noctalia's recommended services) keeps pairings here.
    environment.persistence."/persist".directories = [ "/var/lib/bluetooth" ];

    fonts.enableDefaultPackages = true;

    # Every home-manager user on a desktop host gets the user side.
    home-manager.sharedModules = [ inputs.self.modules.homeManager.desktop ];
  };

  flake.modules.homeManager.desktop =
    { osConfig, ... }:
    {
      imports = [ inputs.umbriel.homeModules.default ];

      # Umbriel's approvals of apps' global shortcuts (global-shortcuts.json).
      # Each needs a physical Enter, so they'd be asked again on every boot.
      home.persistence."/persist".directories = [ ".local/state/umbriel" ];

      programs = {
        umbriel = {
          enable = true;
          # Use the system package from nixpkgs rather than the flake's own
          # build, which isn't in the binary cache.
          package = null;
          # Writing ~/.config/umbriel/config.toml replaces the packaged
          # config, so include it first to keep its keybinds and rules. The
          # including file is applied last, so settings here and in hosts
          # (outputs, scaling) override it.
          settings = {
            include.files = [
              "${osConfig.programs.umbriel.package}/share/umbriel/config.toml"
            ];

            # Media keys, which the packaged config leaves unbound. These
            # merge into its [keybinds] table. Noctalia shows its own OSD
            # for each, and sets the backlight through logind, so no
            # wpctl, brightnessctl, playerctl or video group is needed.
            # All of them are safe to allow on the lock screen.
            keybinds =
              let
                # Held volume and brightness keys keep stepping.
                step = action: {
                  action = "spawn noctalia msg ${action} 5";
                  allow_when_locked = true;
                };
                once = action: {
                  action = "spawn noctalia msg ${action}";
                  allow_when_locked = true;
                  repeat = false;
                };
              in
              {
                "XF86AudioRaiseVolume" = step "volume-up";
                "XF86AudioLowerVolume" = step "volume-down";
                "XF86AudioMute" = once "volume-mute";
                "XF86AudioMicMute" = once "mic-mute";
                "XF86MonBrightnessUp" = step "brightness-up";
                "XF86MonBrightnessDown" = step "brightness-down";
                # Keyboards send either Play or Pause for the one
                # play/pause key, so both toggle.
                "XF86AudioPlay" = once "media toggle";
                "XF86AudioPause" = once "media toggle";
                "XF86AudioStop" = once "media stop";
                "XF86AudioNext" = once "media next";
                "XF86AudioPrev" = once "media previous";

                # Mod+L stays the packaged vim-style focus-right bind.
                "Mod+Shift+L" = {
                  action = "spawn noctalia msg session lock";
                  repeat = false;
                };
              };
          };
        };

        noctalia = {
          enable = true;
          systemd.enable = true;
          settings = {
            shell = {
              # Apps started from the launcher run as their own transient
              # systemd units. Otherwise they share noctalia.service's
              # cgroup, and restarting the service (as home-manager does on
              # rebuild) kills them or the helper processes they leave there.
              launch_apps_as_systemd_services = true;
              # The first-run wizard asks for what theme.nix declares. Its
              # .setup-complete marker is in ~/.local/state/noctalia, wiped
              # on every boot, so it would open on every first login.
              setup_wizard_enabled = false;
            };

            # Night light warms the screen from sunset to sunrise, worked out
            # from the location (docs/features/desktop.md#night-light).
            nightlight = {
              enabled = true;
              temperature_night = 5000;
            };
            # Approximate coordinates from the IP address, through
            # noctalia.dev, so nothing about where we live is in the repo and
            # the laptop follows when travelling.
            location.auto_locate = true;

            # Lock after 5 minutes idle, and turn the monitors off 5 minutes
            # after any lock. Noctalia restarts idle timers when the session
            # locks, so screen-off counts from the lock (locked_timeout):
            # 10 minutes idle in all. Idle inhibitors (video, games) hold
            # both off (docs/features/desktop.md#screen-lock).
            idle.behavior = {
              lock = {
                action = "lock";
                timeout = 300;
              };
              screen-off = {
                action = "screen_off";
                timeout = 600;
                locked_timeout = 300;
              };
            };
          };
        };

        # Umbriel's packaged config binds Mod+Return to kitty.
        kitty = {
          enable = true;
          settings = {
            # Lets the wallpaper show through a little.
            background_opacity = 0.85;
            window_padding_width = 8;
          };
        };
      };
    };
}
