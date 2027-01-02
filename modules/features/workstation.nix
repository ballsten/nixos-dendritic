{ inputs, ... }:
{
  # Features shared by every desktop host. Hardware-specific and host-specific
  # settings (time zone, hostname) stay in modules/hosts/<host>/.
  flake.modules.nixos.workstation = {
    imports = with inputs.self.modules.nixos; [
      nix-settings
      home-manager
      secrets
      unfree
      immutable-users
      locale
      networkmanager
      wifi
      nordvpn
      ssh
      keyring
      desktop
      app-workspaces
      mic-noise-suppression
      lock-status
      theme
      librewolf
      teams
      outlook
      prun
      lazygit
      xdg-user-dirs
      obsidian
      claude-desktop
      vesktop
      element
      calculator
      screenshot
      thunar
      printing
      impermanence
      secure-boot
      tpm-unlock
      fwupd
    ];
  };
}
