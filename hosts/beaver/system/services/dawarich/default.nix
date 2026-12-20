{ config, pkgs, ... }:
{
  services.dawarich = {
    enable = true;
    # pin reason: security release 1.26.0 is not in stable; Rails DB migrations do not roll back.
    package = pkgs.beaverSecurity.dawarich1260;
    localDomain = "geo.justalternate.com";
    webPort = 3001;
    environment = {
      DOMAIN = "geo.justalternate.com";
      SMTP_SERVER = "localhost";
      SMTP_PORT = "25";
      SMTP_DOMAIN = "justalternate.com";
      SMTP_FROM = "dawarich@justalternate.com";
      SMTP_STARTTLS = "false";
      OIDC_ENABLED = "true";
      OIDC_NAME = "Rauthy";
      OIDC_ISSUER = "https://auth.justalternate.com/auth/v1/";
      OIDC_CLIENT_ID = "dawarich";
      OIDC_REDIRECT_URI = "https://geo.justalternate.com/users/auth/openid_connect/callback";
    };
    extraEnvFiles = [ config.sops.secrets."SSO/DAWARICH_CLIENT_SECRET".path ];
  };

  services.nginx.virtualHosts = {
    "geo.justalternate.com" = {
      enableACME = true;
      forceSSL = true;
      locations."/" = {
        proxyPass = "http://127.0.0.1:3001";
        proxyWebsockets = true;
        extraConfig = "proxy_pass_header Authorization;";
      };
    };
  };
}
