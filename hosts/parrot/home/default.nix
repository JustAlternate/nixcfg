{ pkgs, ... }:
{
  imports = [
    ../../../home
  ];

  dconf.enable = true;
  zsh.hyprlandAutostart.enable = true;

  home = {
    sessionPath = [
      "$HOME/go/bin"
    ];

    stateVersion = "24.05";

    packages = with pkgs; [
      mousam
      steam-run-free
      upower
    ];
  };
}
