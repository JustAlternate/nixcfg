# Gecko Hosts Configuration

NixOS configuration for the Raspberry Pi cluster (3x Pi 3B+, 1x Pi 4B) on static
addresses `192.168.1.11`–`192.168.1.14`.

- `default.nix` — shared base configuration
- `geckoNixos1.nix` … `geckoNixos4.nix` — per-node hostname, static IP, hardware
- `geckoNixosRPI-sd-image.nix` — SD image builder (select the node to flash in `imports`)
- `hardware-pi3b+.nix` / `hardware-pi4.nix` — hardware definitions

Build an SD image:

```bash
nix build .#nixosConfigurations.geckoNixosRPISdImage.config.system.build.sdImage
```

Then flash `result/sd-image/geckoNixosRPI-sd-image.img` with `dd` or Etcher.

Update a running node:

```bash
sudo nixos-rebuild switch --flake .#geckoNixos<number>
```
