{
  description = "Nixos config flake";

  inputs = {
    # nixpkgs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

    # Tracks nixos-unstable branch; move with `nix flake update unstable-nixpkgs`.
    # (Was hash-pinned at 31ecbaca for opencode 2.2.5's stale FOD hash; fixed
    # upstream — HEAD opencode 2.5.0 builds. Do not re-pin to a bare rev.)
    unstable-nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # pin reason: user-approved security migrations on 2026-12-20; isolated from shared unstable consumers.
    beaver-security.url = "github:nixos/nixpkgs/23bf3288d87fd6d46b0f2ef6e7050b770839f5d6";

    # pin reason: Open WebUI 0.14.3 keeps the verified 26.05 Python 3.13 stack; see packages/open-webui/README.md.
    nixpkgs-openwebui.url = "github:nixos/nixpkgs/02c2b5b48355961ddce5bb2b7d5dd1a56449ed65";

    justnixvim.url = "github:JustAlternate/justnixvim";

    fleettui.url = "github:JustAlternate/fleettui";

    # home-manager
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # sops
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-mailserver = {
      url = "gitlab:simple-nixos-mailserver/nixos-mailserver/nixos-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-cli = {
      url = "github:nix-community/nixos-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sharry = {
      url = "github:eikek/sharry";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hypruse = {
      url = "github:IlyasKhallouki/hypruse";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      unstable-nixpkgs,
      beaver-security,
      nixpkgs-openwebui,
      home-manager,
      nixos-cli,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      systemArm = "aarch64-linux";

      nixos-overlays = [
        # yt-dlp defaults to deno as its JS runtime, which pulls rusty-v8 and
        # fails to build on aarch64. nodejs is cached and supported.
        (_: prev: {
          yt-dlp = prev.yt-dlp.override { jsRuntime = prev.nodejs; };
        })

        # Allow configurations to use pkgs.unstable.<package-name>.
        (_: prev: {
          unstable = import unstable-nixpkgs {
            system = prev.stdenv.hostPlatform.system;
            config.allowUnfree = true;
          };
          beaverSecurity =
            (import beaver-security {
              system = prev.stdenv.hostPlatform.system;
              config.allowUnfree = true;
            }).extend
              (
                _final: securityPrev: {
                  rauthy0384 = securityPrev.callPackage ./packages/rauthy/package.nix { };
                  # Open WebUI 0.14.3 uses the pinned 26.05 Python 3.13 stack; see packages/open-webui/README.md.
                  openWebui0143 = securityPrev.callPackage ./packages/open-webui/package.nix {
                    python3Packages =
                      (import nixpkgs-openwebui {
                        system = prev.stdenv.hostPlatform.system;
                        config.allowUnfree = true;
                      }).python313Packages;
                    zstdLib = securityPrev.zstd;
                    aiohttpLib = securityPrev.python313Packages.aiohttp;
                  };
                  dawarich1260 = securityPrev.callPackage ./packages/dawarich/package.nix { };
                }
              );
        })
      ];

      # Standard host: NixOS + home-manager + sops + overlays.
      mkHost =
        {
          system,
          hostname,
          hmUser ? "justalternate",
          hmExtraConfig ? { },
        }:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          inherit system;
          modules = [
            nixos-cli.nixosModules.nixos-cli
            ./hosts/${hostname}/system
            home-manager.nixosModules.home-manager
            inputs.sops-nix.nixosModules.sops
            { nixpkgs.overlays = nixos-overlays; }
            (
              { config, ... }:
              {
                home-manager = {
                  useGlobalPkgs = true;
                  useUserPackages = true;
                  users.${hmUser} = import ./hosts/${hostname}/home;
                  extraSpecialArgs = {
                    inherit inputs;
                    machineName = config.machineName or hostname;
                  };
                }
                // hmExtraConfig;
              }
            )
          ];
        };

      # Lightweight gecko (Raspberry Pi) nodes: no home-manager/overlays.
      mkGecko =
        hostFile:
        nixpkgs.lib.nixosSystem {
          system = systemArm;
          specialArgs = { inherit inputs; };
          modules = [
            hostFile
            inputs.sops-nix.nixosModules.sops
          ];
        };
    in
    {
      packages = {
        x86_64-linux.recall = nixpkgs.legacyPackages.x86_64-linux.callPackage ./packages/recall { };
        aarch64-linux.recall = nixpkgs.legacyPackages.aarch64-linux.callPackage ./packages/recall { };
      };

      # NixOS configurations
      nixosConfigurations = {
        parrotNixos = mkHost {
          inherit system;
          hostname = "parrot";
        };
        swordfishNixos = mkHost {
          inherit system;
          hostname = "swordfish";
          hmExtraConfig.backupFileExtension = "backup";
        };
        beaverNixos = mkHost {
          system = systemArm;
          hostname = "beaver";
          hmUser = "root";
        };
        eagleNixos = mkHost {
          inherit system;
          hostname = "eagle";
          hmExtraConfig.backupFileExtension = "backup";
        };

        geckoNixos1 = mkGecko ./hosts/gecko/geckoNixos1.nix;
        geckoNixos2 = mkGecko ./hosts/gecko/geckoNixos2.nix;
        geckoNixos3 = mkGecko ./hosts/gecko/geckoNixos3.nix;
        geckoNixos4 = mkGecko ./hosts/gecko/geckoNixos4.nix;
        geckoNixosRPISdImage = mkGecko ./hosts/gecko/geckoNixosRPI-sd-image.nix;
      };
    };
}
