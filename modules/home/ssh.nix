{ lib, ... }:
let
  base = {
    IdentityFile = "~/.ssh/id_ed25519";
    AddKeysToAgent = "yes";
  };
  hosts = {
    beaver = {
      Hostname = "195.201.116.51";
      User = "root";
    };
    geckoNixos1 = {
      Hostname = "100.64.0.1";
      User = "root";
    };
    geckoNixos2 = {
      Hostname = "100.64.0.3";
      User = "root";
    };
    geckoNixos3 = {
      Hostname = "100.64.0.4";
      User = "root";
    };
    geckoNixos4 = {
      Hostname = "100.64.0.5";
      User = "root";
    };
    "github.com" = {
      User = "git";
      ForwardAgent = "yes";
    };
  };
in
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = lib.mapAttrs (_: v: base // v) hosts;
  };
}
