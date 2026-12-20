# Backup Runbook — beaver

Restic snapshots to a Hetzner Storage Box via SFTP (password auth).

## Architecture

```
beaver                                     Hetzner Storage Box (hel1)
┌──────────────────────────────┐           ┌──────────────────────┐
│ postgresqlBackup  (daily and │           │ u641107.your-        │
│   before each Restic run)    │           │                      │
│   └─ dawarich → /var/backup/ │  sftp:23  │   storagebox.de:23   │
│                 postgresql/  │──────────▶│   /backups/beaver/   │
│                              │           │                      │
│ restic-backups-beaver (after)│   sshpass │                      │
│   /var/lib/bitwarden_rs      │   + ssh   │                      │
│   /var/vmail                 │─────*────▶│   encrypted snapshots│
│   /var/dkim                  │           │                      │
│   /var/www                   │           └──────────────────────┘
│   /var/lib/headscale         │
│   /var/lib/dawarich          │
│   /var/lib/rauthy            │
│   /var/lib/grafana           │
│   /var/lib/postgresql        │
│   /var/backup/postgresql     │
│   /var/lib/acme              │
│   /var/lib/tailscale         │
│   /var/lib/private/goatcounter│
│   /var/lib/private/gotify-server│
│   Open WebUI, PolyNovel,     │
│   AskTheWorld source archive │
│   clean nixcfg HEAD, keys*   │
│   /var/backup/sqlite         │
└──────────────────────────────┘
```

## Schedule & Retention

| Event         | Schedule           | Retention                     |
|---------------|--------------------|-------------------------------|
| PG dumps      | daily @ 00:00 and before Restic | Latest and previous |
| SQLite copies | before each Restic run | Latest local copy        |
| Restic backup | Mon, Thu @ ~03:00  | 7 daily, 4 weekly, 6 monthly |
| Restic check  | before and after each backup | `--read-data-subset=1%`       |
| Integrity test| manual (quarterly) | See "Integrity test" below    |

The `archive-moon` tag preserves the separate `/var/www/justalternate.com/moon`
snapshot indefinitely. Snapshot `92622200` contains the archived moon page and
video; restore it by snapshot ID if needed.

Restic saves Open WebUI data (including uploads and the vector index), PolyNovel,
the source-only AskTheWorld archive, a clean archive of committed `nixcfg` HEAD,
the SOPS age key and SSH host keys. Open WebUI's model caches are omitted. OpenCode settings, chat history and
provider authentication data are intentionally not saved; reauthenticate those
providers after recovery. Backups are encrypted, but the local SQLite copies
under `/var/backup/sqlite` are plaintext application data and are readable only
by root.

The Restic password, Storage Box credentials, and SOPS age key must also be stored
somewhere accessible independently of Beaver and its Vaultwarden. A copy inside
the Restic repository cannot unlock that same repository. Private keys remain in
the general backup temporarily; remove them only after the offline escrow below
has been created and restoration-tested.

## SQLite recovery

Each backup run creates and checks online SQLite copies before invoking Restic.
Restore the files under `/var/backup/sqlite` from the desired snapshot and use
them instead of the live database files captured separately:

| Copy | Destination |
|------|-------------|
| `vaultwarden.db` | `/var/lib/bitwarden_rs/db.sqlite3` |
| `headscale.db` | `/var/lib/headscale/db.sqlite` |
| `goatcounter.db` | `/var/lib/private/goatcounter/goatcounter-data/db.sqlite3` |
| `gotify.db` | `/var/lib/private/gotify-server/data/gotify.db` |
| `grafana.db` | `/var/lib/grafana/data/grafana.db` |
| `open-webui.db` | `/var/lib/private/open-webui/data/webui.db` |
| `open-webui-chroma.db` | `/var/lib/private/open-webui/data/vector_db/chroma.sqlite3` |

Stop the affected service before replacing its database, remove stale `-wal` and
`-shm` files, and restore the destination's ownership and permissions. Open
WebUI's uploads and vector index files are copied while the service is running;
they are not an atomic snapshot with its databases, so test recovery and rebuild
the index if necessary.

## Configuration archive

Each backup creates `/var/backup/nixcfg/nixcfg-HEAD.tar` atomically from the
committed `HEAD` of `/root/nixcfg`. It contains no `.git` directory, uncommitted
changes, untracked files, `.env` files, or ignored chat/session directories.
Inspect and restore it with:

```bash
git get-tar-commit-id < /var/backup/nixcfg/nixcfg-HEAD.tar
tar -tf /var/backup/nixcfg/nixcfg-HEAD.tar
mkdir -p /tmp/nixcfg-restore
tar -xf /var/backup/nixcfg/nixcfg-HEAD.tar -C /tmp/nixcfg-restore
```

Create a separate encrypted `git bundle` if history recovery is required.

## Integrity and pruning order

The service performs repository initialization if needed, a `1%` integrity
check, SQLite/archive preparation, backup, unlock, prune, and a final `1%`
check. A failed precheck aborts before backup or pruning. The quarterly manual
`restic check --read-data` remains necessary for full-data verification.

## Sensitive data and recovery-key escrow

New snapshots exclude Git history, `.env` files, ignored chat/task logs, and
OpenCode configuration/history/authentication data. Existing snapshots can
still contain that material; changing exclusions does not erase it. Review
snapshot IDs and retention groups with `restic forget --dry-run` before an
approved `forget`/`prune`, especially because backup paths changed.

Before removing the SOPS age key or SSH host private keys from the general
backup, create and restoration-test an encrypted offline/immutable escrow,
independent of beaver, Vaultwarden, and this Restic repository. Include the
Restic password, Storage Box credentials, SOPS age identity, and any SSH host
keys whose identity must be preserved. Document the escrow location without
recording secrets. Also arrange an independent immutable backup copy and
periodic restoration tests.

## Files

- `default.nix` — NixOS module declaring the services, secrets, and timers
- Secrets: `RESTIC/PASSWORD`, `RESTIC/SFTP_USER`, `RESTIC/SFTP_PASSWORD` in `secrets/secrets.yaml`

## Check backup status

```bash
# Timer status
systemctl list-timers restic-backups-beaver.timer

# Last run
systemctl status restic-backups-beaver.service

# Full journal for today
journalctl -u restic-backups-beaver.service --since today --no-pager
```

## Manual backup

```bash
sudo systemctl start restic-backups-beaver.service
```

## `failed (timeout)` after a successful backup

The unit has `KillMode=mixed`. Restic's `sshpass`/`ssh` SFTP child can linger
after restic exits if the StorageBox session close hangs; systemd then kills
the leftover processes as soon as the main process exits. (Before 2026-12-10
the default `control-group` mode waited out the 90s `TimeoutStopSec`, SIGKILLed
the child, and marked the unit `failed (timeout)` even though the snapshot was
saved and `restic check` reported no errors.)

If the unit is in that state: confirm in the journal that the
`snapshot <id> saved` line and `no errors were found` from check are present,
then
`systemctl reset-failed restic-backups-beaver.service` is safe — the backup
itself succeeded; no rerun is needed for data safety.

## List snapshots

```bash
source /run/restic-beaver-env
restic snapshots
```

## Integrity test (quarterly)

```bash
source /run/restic-beaver-env
restic check --read-data
```

## Recovery — full restore

Restore the entire repository to `/tmp/restore-beaver/`:

```bash
export RESTIC_CACHE_DIR=/tmp/restic-cache
source /run/restic-beaver-env
mkdir -p /tmp/restore-beaver
restic restore latest --target /tmp/restore-beaver
```

To restore to original locations (dangerous — review first):

```bash
restic restore latest --target /
```

## Recovery — restore a single file

```bash
source /run/restic-beaver-env
restic restore latest --target /tmp/restore-test --include /var/vmail
```
