{
  pkgs,
  ...
}:
{

  nix.settings = {
    substituters = [ "https://hyprland.cachix.org" ];
    trusted-substituters = [ "https://hyprland.cachix.org" ];
    trusted-public-keys = [ "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=" ];
  };

  programs.hyprland = {
    enable = true;
    # pin reason: stable ships 0.55.4; unstable 0.57.x is the supported release
    package = pkgs.unstable.hyprland;
    portalPackage = pkgs.unstable.xdg-desktop-portal-hyprland;
  };

  # The nixpkgs module does not manage the config file; provide it system-wide.
  # Hyprland 0.57+ dropped hyprlang and reads a Lua config; it picks up
  # /etc/xdg/hypr/hyprland.lua when no user config exists.
  environment.etc."xdg/hypr/hyprland.lua".text = ''
    hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

    hl.config({
      cursor = {
        enable_hyprcursor = true,
        no_hardware_cursors = true,
      },
    })

    ${builtins.readFile ./hyprland.lua}
  '';
}
