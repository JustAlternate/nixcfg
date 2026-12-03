# beaver — Vaultwarden auth (YubiKey 2FA + PIN unlock)

Self-hosted Vaultwarden at `https://vaultwarden.justalternate.com`, behind nginx + ACME,
SSO via Rauthy. Config lives in `hosts/beaver/system/services/vaultwarden/default.nix`.

## Status (verified 2026-11-07)

- Vaultwarden `1.37.4`, systemd unit active, data dir `/var/lib/bitwarden_rs`.
- `DOMAIN=https://vaultwarden.justalternate.com` — required for WebAuthn RP ID; correct.
- **No `config.json`** in the data dir, so the Nix-generated env file is authoritative.
  (If a `config.json` ever appears, the admin panel has become the source of truth and
  will silently shadow these env vars — delete it or stop editing via /admin.)
- FIDO2/WebAuthn 2FA (`atype=7`) enabled with **two** keys: `yubikey`, `yubikeyC`.
- Recovery code: set.

## Passwordless: not possible on Vaultwarden

Passkey **login/unlock** (PRF vault decryption) is a *server-side* feature that Vaultwarden
has not shipped (PRs #7370 open, #7297 closed, #5929 draft as of 2026-11). Independently,
Bitwarden's Firefox extension cannot do passkey login/unlock even against official servers
(Chromium-only, RP-origin limitation). So the master password is still required to log in.

The best available "less password typing" is therefore: **YubiKey 2FA on login (already on)
+ PIN unlock on the client (below)**.

## Login factor

- Log in with **email + master password**, then the YubiKey prompt (WebAuthn 2FA).
- Check "Remember me" to skip 2FA on that device for ~30 days.
- ⚠️ **SSO logins bypass Vaultwarden 2FA.** `ssoOnly=false`, so both paths work. If the
  YubiKey must always be presented, use the master-password path, or enforce MFA in Rauthy.
- Register a second key (already done) and keep the recovery code offline, printed, and
  **not** inside the vault it unlocks.
- Add keys: Settings → Security → Two-step login → Passkey → Manage (needs master password).
  Vaultwarden max 5 keys/user (10 on Bitwarden Premium). Registering a key needs HTTPS +
  matching `DOMAIN`; do not enroll under a temporary domain.

## PIN unlock (per client, not declarative)

Firefox / LibreWolf extension (also mobile, desktop app):

1. Log in (master password + YubiKey).
2. Settings (gear) → **Account security** → **Unlock with PIN** → set PIN.
   - Optionally enable *"Lock with master password on browser restart"* (keeps the local
     key in memory only; safer on a shared machine).
3. Settings → **Account security** → **Vault timeout**: set a timeout and set the
   **timeout action = Lock** (not *Log out*). PIN only unlocks a *locked* vault; if it
   logs out, the master password + YubiKey are required again.

Notes:

- PIN encrypts the account key locally (on disk, or memory with the restart option). It is
  weaker than the master password — convenience only; the master password is still needed
  after log out, on new devices, and after KDF/rotation changes.
- Biometric unlock on Linux needs the Bitwarden **desktop app** + browser native-messaging
  integration; PIN is the low-friction Linux path.
- Item-level *master password re-prompt* still forces the master password even with PIN.

## Useful commands (on beaver)

```bash
systemctl status vaultwarden
grep -iE 'DOMAIN|SSO|SIGNUPS' /nix/store/*-vaultwarden.env          # effective config
sudo sqlite3 /var/lib/bitwarden_rs/db.sqlite3 \
  "SELECT u.email,t.atype,t.enabled FROM twofactor t JOIN users u ON u.uuid=t.user_uuid;"
# atype 7 = WebAuthn/FIDO2
```
