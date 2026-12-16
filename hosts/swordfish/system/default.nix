{
  pkgs,
  ...
}:
{
  # CONFIGURATION FOR A HOMEMADE GAMING RIG FEATURING
  # Motherboard: B550 GAMING X
  # CPU: AMD Ryzen 7 5800X
  # GPU: AMD Radeon RX 6800
  # RAM: 32G
  imports = [
    ./hardware.nix
    ../../../modules/nixos/tailscale.nix
    ../../../profiles/nixos/desktop
    ../../../profiles/nixos/desktop/yubikey.nix
    ../../../profiles/nixos/core/identity.nix
    ../../../profiles/nixos/core/nix.nix
    ../../../modules/nixos/sops.nix
  ];

  machineName = "swordfish";
  networking.hostName = "swordfish";

  boot = {
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
    initrd.kernelModules = [ "amdgpu" ];
  };

  services = {
    openssh.enable = true;

    xserver = {
      videoDrivers = [ "amdgpu" ];
      wacom.enable = true;
    };

    ollama = {
      enable = true;
      package = pkgs.unstable.ollama-rocm;
      rocmOverrideGfx = "10.3.0";
    };
  };

  virtualisation.docker.enable = true;
  users.extraGroups.docker.members = [ "justalternate" ];

  hardware = {
    ckb-next = {
      enable = true;
      package = pkgs.ckb-next.overrideAttrs (old: {
        cmakeFlags = (old.cmakeFlags or [ ]) ++ [ "-DUSE_DBUS_MENU=0" ];
      });
    };
    opentabletdriver = {
      enable = true;
      daemon.enable = true;
    };
  };

  environment.etc."xdg/hypr/hyprland.lua".text = ''
    hl.monitor({ output = "DP-3", mode = "2560x1440@165", position = "1920x0", scale = 1 })
    hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@60", position = "0x0", scale = 1 })
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
  '';

  system.stateVersion = "24.11";
}
