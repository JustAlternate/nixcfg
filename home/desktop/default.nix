{ pkgs, ... }:
{
  imports = [
    ./compositor
    ./ghostty.nix
    ./activitywatch
    ./rebuild.nix
    ./scripts
  ];

  # PipeWire provides the Pulse server; stop libpulse from autospawning a
  # second one. This also breaks waybar's pulseaudio-module connect loop.
  xdg.configFile."pulse/client.conf".text = ''
    autospawn = no
  '';

  home.packages = with pkgs; [
    numix-icon-theme-circle
    colloid-icon-theme
    catppuccin-gtk
    catppuccin-kvantum
  ];

  home.pointerCursor = {
    enable = true;
    gtk.enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Classic";
    size = 20;
  };

  gtk = {
    enable = true;

    gtk4.theme = null;

    theme = {
      package = pkgs.flat-remix-gtk;
      name = "Flat-Remix-GTK-Grey-Darkest";
    };

    iconTheme = {
      package = pkgs.adwaita-icon-theme;
      name = "Adwaita";
    };

    font = {
      name = "Hack";
      size = 11;
    };
  };

  programs.swaylock = {
    enable = true;
    settings = {
      show-failed-attempts = true;
      color = "000000";
      bs-hl-color = "f5e0dc";
      caps-lock-bs-hl-color = "f5e0dc";
      caps-lock-key-hl-color = "a6e3a1";
      key-hl-color = "a6e3a1";
      layout-text-color = "cdd6f4";
      ring-color = "b4befe";
      ring-clear-color = "f5e0dc";
      ring-caps-lock-color = "fab387";
      ring-ver-color = "89b4fa";
      ring-wrong-color = "eba0ac";
      text-color = "cdd6f4";
      text-clear-color = "f5e0dc";
      text-caps-lock-color = "fab387";
      text-ver-color = "89b4fa";
      text-wrong-color = "eba0ac";
    };
  };
}
