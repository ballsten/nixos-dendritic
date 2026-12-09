{ inputs, ... }:
{
  # Claude Desktop: Chat, Claude Code and Cowork. Anthropic ships Linux
  # builds only as a .deb for Debian and Ubuntu, and it isn't in nixpkgs,
  # so the .deb is unpacked and run in an FHS environment. See
  # docs/features/claude-desktop.md.
  flake.modules = {
    nixos.claude-desktop = {
      unfree.packages = [ "claude-desktop" ];
      # Every home-manager user on the host gets the app.
      home-manager.sharedModules = [ inputs.self.modules.homeManager.claude-desktop ];
    };

    homeManager.claude-desktop =
      { lib, pkgs, ... }:
      let
        pname = "claude-desktop";
        version = "18.35363.2";

        # The .deb's files as Debian installs them, untouched: the FHS
        # environment gives the binaries the /lib64 loader they expect.
        unpacked = pkgs.stdenvNoCC.mkDerivation {
          inherit pname version;
          src = pkgs.fetchurl {
            url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${version}_amd64.deb";
            hash = "sha256-Uk8SNfPVtJvNc1FWne91xXRBVdgdtPHC0FxC6U9A6kA=";
          };
          nativeBuildInputs = [ pkgs.dpkg ];
          # The store can't hold chrome-sandbox's setuid bit, and Electron
          # uses its namespace sandbox without it.
          unpackPhase = "dpkg-deb --fsys-tarfile $src | tar -x --no-same-permissions --no-same-owner";
          installPhase = ''
            mkdir -p $out
            cp -a usr/lib usr/share $out/
          '';
          dontPatchELF = true;
          dontStrip = true;
        };

        # Cowork's VM only looks for its firmware at Debian's paths
        # (/usr/share/OVMF/OVMF_CODE_4M.fd or OVMF_CODE.fd), hard-coded in
        # the app, as is /usr/bin/qemu-system-x86_64.
        ovmf = pkgs.runCommand "ovmf-debian-layout" { } ''
          mkdir -p $out/share/OVMF
          ln -s ${pkgs.OVMF.fd}/FV/OVMF_CODE.fd $out/share/OVMF/OVMF_CODE.fd
        '';

        # The app narrows its own PATH to system directories at start
        # (/usr/bin, /run/current-system/sw/bin, ...), and opens links with
        # xdg-open under that PATH. Home-manager's packages, LibreWolf
        # among them, aren't on it, so xdg-open finds no browser and sign-in
        # never opens. This xdg-open, first on PATH in the FHS environment,
        # runs the real one from the user's systemd manager instead: full
        # PATH, and the browser starts outside the sandbox, so it doesn't
        # close with Claude.
        xdg-open = lib.hiPrio (
          pkgs.writeShellScriptBin "xdg-open" ''
            exec ${lib.getExe' pkgs.systemd "systemd-run"} --user --collect --quiet \
              ${lib.getExe' pkgs.xdg-utils "xdg-open"} "$@"
          ''
        );

        fhsArgs = pkgs.appimageTools.defaultFhsEnvArgs;

        claude-desktop = pkgs.buildFHSEnv (
          fhsArgs
          // {
            inherit pname version;
            # Electron's libraries come from appimageTools' set, which
            # covers the .deb's Depends.
            targetPkgs =
              p:
              fhsArgs.targetPkgs p
              ++ [
                unpacked
                ovmf
                # The VM. The app bundles its own virtiofsd.
                p.qemu_kvm
                p.xdg-utils
                xdg-open
              ];
            # Electron doesn't recognise Umbriel as a desktop with a
            # keyring and falls back to a plaintext store, where the login
            # doesn't stick. Use the Secret Service (the keyring feature).
            runScript = "${unpacked}/lib/claude-desktop/claude-desktop --password-store=gnome-libsecret";
            extraInstallCommands = ''
              mkdir -p $out/share
              cp -r ${unpacked}/share/applications ${unpacked}/share/icons $out/share/
              # .mcpb, .dxt and .skill files, which the desktop entry opens.
              install -Dm444 ${unpacked}/lib/claude-desktop/resources/linux-mime/com.anthropic.Claude.xml \
                $out/share/mime/packages/com.anthropic.Claude.xml
            '';
            meta = {
              description = "Desktop app for Claude: Chat, Claude Code and Cowork";
              homepage = "https://claude.ai/download";
              license = lib.licenses.unfree;
              platforms = [ "x86_64-linux" ];
              mainProgram = "claude-desktop";
            };
          }
        );
      in
      {
        home = {
          packages = [ claude-desktop ];
          # Login, settings, Code sessions and the Cowork VM image
          # (vm_bundles, several GB).
          persistence."/persist".directories = [ ".config/Claude" ];
        };

        # Sign-in returns to the app through claude:// links. The app
        # registers itself by writing mimeapps.list, which home-manager
        # takes back on the next switch (see modules/users/ballsten/home.nix),
        # so declare it here.
        xdg.mimeApps = {
          enable = true;
          defaultApplications."x-scheme-handler/claude" = "com.anthropic.Claude.desktop";
        };
      };
  };
}
