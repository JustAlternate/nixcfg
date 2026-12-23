{
  inputs,
  lib,
  config,
  ...
}:

{
  imports = [
    inputs.nixos-mailserver.nixosModules.default
  ];

  services = {
    nginx.virtualHosts."mail.justalternate.com" = {
      enableACME = true;
      forceSSL = true;
    };
    postfix.settings.main.smtpd_banner = lib.mkForce "ESMTP";
    rspamd.locals.greylist.text = ''
      timeout = 90;
    '';
  };

  mailserver = {
    stateVersion = 5;
    enable = true;
    fqdn = "mail.justalternate.com";
    domains = [
      "justalternate.com"
      "justalternate.fr"
      "mail.justalternate.com"
    ];

    dkim.defaults = {
      keyLength = 2048;
      selector = "mail2024";
    };

    accounts = {
      "loicw@justalternate.com" = {
        hashedPasswordFile = config.sops.secrets."HASHED_PASSWORD".path;
        aliases = [
          "postmaster@justalternate.com"
          "loicw@mail.justalternate.com"
          "dawarich@justalternate.com"
        ];
        catchAll = [ "justalternate.fr" ];
      };
      "monitor@justalternate.com" = {
        hashedPasswordFile = config.sops.secrets."MAIL_MONITOR/HASHED_PASSWORD".path;
      };
    };
    x509.useACMEHost = "mail.justalternate.com";
  };
}
