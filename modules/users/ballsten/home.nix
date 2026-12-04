_: {
  flake.modules = {
    # Unfree packages used below (see modules/features/unfree.nix).
    nixos.ballsten.unfree.packages = [ "claude-code" ];

    homeManager.ballsten =
      { config, pkgs, ... }:
      {
        home = {
          username = "ballsten";
          homeDirectory = "/home/ballsten";
          stateVersion = "25.11";

          packages = with pkgs; [
            claude-code
          ];

          # Keep Claude Code's .claude.json inside ~/.claude rather than at
          # ~/.claude.json: a persisted single file breaks when a program
          # saves it by renaming a new file over it.
          sessionVariables.CLAUDE_CONFIG_DIR = "${config.home.homeDirectory}/.claude";

          # Everything else in home is wiped on boot (docs/features/impermanence.md).
          persistence."/persist".directories = [
            "repos"
            "Documents"
            "Pictures"
            "Music"
            "Videos"
            # Claude Code: login, settings, history and memory.
            ".claude"
            # fish history.
            ".local/share/fish"
          ];
        };

        xdg = {
          # Claude Code registers its claude-cli:// link handler each time it
          # starts, by writing mimeapps.list itself. Declare the handler here
          # so it survives home-manager taking the file back.
          mimeApps = {
            enable = true;
            defaultApplications."x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
          };

          # Claude Code's write leaves a plain file where home-manager's link
          # was, and home-manager then refuses to replace it, failing the
          # switch. Always overwrite both copies home-manager links.
          configFile."mimeapps.list".force = true;
          dataFile."applications/mimeapps.list".force = true;
        };

        programs = {
          helix.enable = true;

          git = {
            enable = true;
            settings = {
              user = {
                name = "ballsten";
                email = "theaks@gmail.com";
              };
              # Push to GitHub over SSH with the key from sops, even in clones
              # made with an https:// URL. Fetches stay on https.
              url."git@github.com:".pushInsteadOf = "https://github.com/";
            };
          };

          fish.enable = true;

          # Notes vault, a git repo synced with obsidian-git.
          obsidian.vaults."Ballsten.md".target = "repos/Ballsten.md";
        };
      };
  };
}
