{ pkgs, ... }:
{
  # CONFIGURATION FOR A TUXEDO InfinityBook Pro 14 Gen10 AMD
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

  machineName = "eagle";
  networking.hostName = "eagle";

  # 24px console font (default is 16px, so ~1.5x); early so the LUKS prompt uses it too
  console.earlySetup = true;
  console.font = "${pkgs.terminus_font}/share/consolefonts/ter-124n.psf.gz";

  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    autoPrune.enable = true;
  };
  users.groups.podman.members = [ "justalternate" ];

  boot = {
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
    # Mute firmware ACPI noise (AMI bug: AE_ALREADY_EXISTS / AE_NOT_FOUND at table load)
    consoleLogLevel = 3;
    kernelParams = [ "quiet" ];
    initrd = {
      kernelModules = [ "amdgpu" ];
      # FIDO2 YubiKey unlock: touch-only (user-presence=yes, no PIN)
      # Enroll with: sudo systemd-cryptenroll --fido2-device=auto --fido2-with-client-pin=no --fido2-with-user-presence=yes --fido2-with-user-verification=no /dev/disk/by-uuid/46c64a55-12ec-4dca-a2cb-9be9687559ee
      # --fido2-with-user-verification=no for now (no biometric). If you buy a YubiKey Bio later, re-enroll with =yes to require fingerprint.
      luks.devices."luks-46c64a55-12ec-4dca-a2cb-9be9687559ee" = {
        device = "/dev/disk/by-uuid/46c64a55-12ec-4dca-a2cb-9be9687559ee";
        crypttabExtraOpts = [
          "fido2-device=auto"
          "token-timeout=30"
        ];
      };
    };
  };

  services = {
    # AT-SPI accessibility bus for hypruse ui/click_ui/background mode.
    # Enabling the NixOS module also stops it from forcing NO_AT_BRIDGE=1 and
    # GTK_A11Y=none in the session environment, and installs the systemd user
    # unit at-spi-dbus-bus.service needed by DBus activation.
    gnome.at-spi2-core.enable = true;

    openssh.enable = true;

    xserver.wacom.enable = true;

    # TBT5 eGPU dock (Intel, vendor 0x8087 device 0x1234): domain security=user parks it
    # at authorized=0 on plug. Auto-authorize this dock's router UUID so PCIe tunneling
    # to the RX 6800 XT comes up without manual `echo 1 > .../authorized`.
    udev.extraRules = ''
      ACTION=="add", SUBSYSTEM=="thunderbolt", ENV{DEVTYPE}=="thunderbolt_device", ATTR{unique_id}=="cd7f8780-0079-9e99-ffff-ffffffffffff", ATTR{authorized}="1"
    '';

    tlp.settings = {
      # Plugged-in (AC)
      CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
      CPU_SCALING_GOVERNOR_ON_AC = "performance";
      RADEON_DPM_PERF_LEVEL_ON_AC = "high";
      PLATFORM_PROFILE_ON_AC = "performance";
      CPU_BOOST_ON_AC = 1;
      CPU_HWP_DYN_BOOST_ON_AC = 1;
      AMDGPU_ABM_LEVEL_ON_AC = 0;
    };
  };

  environment.systemPackages = with pkgs; [
    powertop
    lm_sensors
    vulkan-tools
  ];

  hardware = {
    graphics.enable = true;

    opentabletdriver = {
      enable = true;
      daemon.enable = true;
    };
  };

  environment.etc."xdg/hypr/hyprland.lua".text = ''
    hl.monitor({ output = "eDP-1", mode = "2880x1800@120", position = "0x0", scale = 1.5, vrr = 2, bitdepth = 10, cm = "srgb" })
    -- eGPU RX 6800 XT HDMI output (iGPU internal HDMI stays HDMI-A-1)
    hl.monitor({ output = "HDMI-A-2", mode = "2560x1440@74.92", position = "1920x0", scale = 1 })
  '';

  system.stateVersion = "26.05";
}
