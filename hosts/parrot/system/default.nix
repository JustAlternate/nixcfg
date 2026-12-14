{ pkgs, ... }:
{
  # ASUS TUF Gaming A15 FA506ICB
  imports = [
    ./hardware.nix
    ../../../modules/nixos/tailscale.nix
    ../../../profiles/nixos/desktop
    ../../../profiles/nixos/laptop.nix
    ../../../profiles/nixos/desktop/yubikey.nix
    ../../../profiles/nixos/core/identity.nix
    ../../../profiles/nixos/core/nix.nix
    ../../../modules/nixos/sops.nix
  ];

  machineName = "parrot";
  networking.hostName = "parrot";

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    WLR_NO_HARDWARE_CURSORS = "1";
    XDG_SESSION_TYPE = "wayland";
  };

  boot = {
    extraModprobeConfig = ''
      # Avoid PCIe power-save on MediaTek Wi-Fi (driver-own-failed loops)
      options mt7921e disable_aspm=1
      options mt76 disable_runtime_pm=1
    '';

    loader = {
      grub = {
        enable = true;
        efiSupport = true;
        device = "nodev";
      };
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot/efi";
      };
    };
  };

  services.tlp.settings.RUNTIME_PM_BLACKLIST = "03:00.0";

  hardware.graphics.extraPackages = with pkgs; [
    libva-vdpau-driver
    libvdpau-va-gl
  ];

  virtualisation.docker.enable = true;
  users.extraGroups.docker.members = [ "justalternate" ];

  programs.dconf.enable = true;

  environment.etc."xdg/hypr/hyprland.conf".text = ''
    env = WLR_DRM_DEVICES,/dev/dri/card0:/dev/dri/card1
    monitor=eDP-1,1920x1080,0x1080,1
    monitor=HDMI-A-1,1920x1080,0x0,1
  '';

  system.stateVersion = "24.05";
}
