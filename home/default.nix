{ pkgs, ... }:
let
  dd-stack = pkgs.callPackage ../packages/dd-stack { };
in
{
  imports = [
    ./shell
    ./cli
    ./dev
    ./desktop
    ../modules/home/git.nix
    ../modules/home/ssh.nix
  ];

  home.packages = with pkgs; [
    awww
    libnotify
    brightnessctl
    grim
    slurp
    hyprland-protocols
    hyprcursor
    pwvucontrol
    pulseaudio
    networkmanagerapplet
    networkmanager
    thunar
    thunar-volman
    bluez
    blueman
    playerctl

    librewolf
    chromium
    playwright-mcp

    thunderbird
    unstable.vesktop
    birdtray
    patray
    fractal

    bitwarden-desktop
    libreoffice-qt-fresh
    texliveFull
    wireguard-ui
    wg-netmanager
    wireguard-tools
    yubioath-flutter
    yubikey-manager
    yubikey-agent

    gimp
    vlc
    obs-studio
    mupdf
    mpv
    imagemagick
    satty
    feh
    audacity

    steam
    mgba
    prismlauncher
    osu-lazer-bin
    wine
    winetricks
    wine-wayland
    dd-stack
  ];

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "librewolf.desktop";
      "application/xhtml+xml" = "librewolf.desktop";
      "x-scheme-handler/http" = "librewolf.desktop";
      "x-scheme-handler/https" = "librewolf.desktop";
      "x-scheme-handler/about" = "librewolf.desktop";
      "x-scheme-handler/unknown" = "librewolf.desktop";
    };
  };

  home.sessionVariables = {
    EDITOR = "nvim";
    NIX_AUTO_RUN = 1;
  };

  programs.home-manager.enable = true;
}
