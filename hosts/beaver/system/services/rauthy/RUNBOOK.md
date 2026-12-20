# Rauthy operations

Target version: **0.38.4**. The supported migration path from the previous
0.36.0 installation is **0.36.0 → 0.37.2 → 0.38.4**. Do not jump directly to
0.38.x.

## Backup before every stage

Rauthy is a single-node deployment, but its storage format still changes between
these releases. Stop the service and make a cold copy immediately before each
migration:

```bash
sudo systemctl stop rauthy
backup_dir="/var/backup/rauthy/pre-$(date +%F-%H%M%S)"
sudo install -d -m 0700 "$backup_dir"
sudo cp -a /var/lib/rauthy/. "$backup_dir"/
```

Record the directory and the Git commit being activated. Keep Rauthy stopped
while switching versions. Start the new version only after the configuration and
package have been checked.

## Configuration notes

- Local SMTP deliberately uses `smtp_tls_mode = "danger-insecure"` only because
  Postfix is on `127.0.0.1:25`. Do not use that mode for a remote SMTP relay.
- Rauthy 0.37 issues access tokens with `typ=at+jwt`. Update any `rauthy-client`
  integration to 0.14.3 or newer before the 0.37 stage and verify that resource
  servers accept the new token type.
- Existing redirect and post-logout URIs are not rewritten automatically. Check
  startup warnings and client configuration for fragments, commas, and reserved
  query keys such as `code`, `state`, and `iss` before testing logins.
- nginx overwrites `X-Forwarded-For` with the immediate client address and clears
  the incoming `Forwarded` header.
- If Forward Auth is enabled, invalidate existing sessions after the 0.38
  upgrade as required by the upstream release notes. Logging in again alone does
  not rotate the old session.

## Verification

```bash
systemctl status rauthy
journalctl -b -u rauthy
curl -fsS https://auth.justalternate.com/auth/v1/.well-known/openid-configuration \
  | jq -r .issuer
```

The issuer must remain `https://auth.justalternate.com/auth/v1/`. Test an OIDC
login for Vaultwarden, Open WebUI, Dawarich, and Grafana, including MFA/passkey
behavior. Review existing clients for redirect URI, PKCE, refresh/device flow,
and DPoP requirements.

## Rollback

**0.38 storage cannot be downgraded.** A previous NixOS generation alone is not
a safe rollback. Stop the whole node, restore the cold backup made before the
failed stage, restore the matching previous NixOS generation, and only then
start Rauthy. Verify the restored issuer and client logins before reopening
public access.
