# Archived 2026-12-20: intentionally not imported. See ARCHIVE.md.
{ config, pkgs, ... }:
{
  users.users.asktheworld = {
    isSystemUser = true;
    group = "asktheworld";
    home = "/var/lib/asktheworld";
  };
  users.groups.asktheworld = { };

  systemd.tmpfiles.rules = [ "d /var/lib/asktheworld 0755 root root -" ];

  sops.templates."asktheworld-env" = {
    path = "/run/secrets/asktheworld-env";
    owner = "asktheworld";
    group = "asktheworld";
    mode = "0400";
    content = ''
      OPENROUTER_API_KEY=${config.sops.placeholder.OPENROUTER_API_KEY}
    '';
  };

  systemd.services.asktheworld = {
    description = "Ask the World (world-heatmap)";
    wantedBy = [ "multi-user.target" ];
    after = [
      "network-online.target"
      "sops-install-secrets.service"
    ];
    wants = [
      "network-online.target"
      "sops-install-secrets.service"
    ];

    serviceConfig = {
      Type = "simple";
      User = "asktheworld";
      Group = "asktheworld";
      WorkingDirectory = "/var/www/world-heatmap";
      ExecStart = "${pkgs.nodejs_22}/bin/node server.js";
      Restart = "on-failure";
      RestartSec = "5s";
      EnvironmentFile = config.sops.templates."asktheworld-env".path;

      # Hardening (node's JIT needs writable+executable memory, so no MemoryDenyWriteExecute)
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
      PrivateDevices = true;
      RestrictNamespaces = true;
      RestrictSUIDSGID = true;
      CapabilityBoundingSet = "";
    };
  };

  services.nginx = {
    appendHttpConfig = ''
      limit_req_zone $binary_remote_addr zone=asktheworld_run:10m rate=6r/m;
    '';

    virtualHosts."justalternate.com".locations = {
      "= /asktheworld" = {
        return = "301 /asktheworld/";
      };

      "/asktheworld/" = {
        proxyPass = "http://127.0.0.1:3100/";
        extraConfig = ''
          proxy_http_version 1.1;
          proxy_buffering off;
          proxy_read_timeout 30s;
        '';
      };

      "= /asktheworld/api/run" = {
        proxyPass = "http://127.0.0.1:3100/api/run";
        extraConfig = ''
          proxy_http_version 1.1;
          proxy_buffering off;
          proxy_read_timeout 30s;
          client_max_body_size 32k;
          limit_req zone=asktheworld_run burst=3 nodelay;
          limit_req_status 429;
        '';
      };
    };
  };
}
