# Dawarich operations

Target version: **1.26.0**. The package includes the security fixes for
oauth2, Rack, websocket-driver, Addressable, and related dependencies.

## Backup and migration

Stop the writers first, then create a timestamped cold copy of the complete
state directory and a fresh PostgreSQL dump. Do not overwrite earlier migration
backups:

```bash
sudo systemctl stop dawarich-web.service dawarich-sidekiq-all.service
backup_dir="/var/backup/dawarich/pre-1.26.0-$(date +%F-%H%M%S)"
sudo install -d -m 0700 "$backup_dir"
sudo cp -a /var/lib/dawarich "$backup_dir"/
sudo systemctl start postgresqlBackup-dawarich.service
sudo cp -a /var/backup/postgresql/dawarich.sql.gz "$backup_dir"/
gzip -t "$backup_dir/dawarich.sql.gz"
```

Record `backup_dir` and the Git commit being activated. Keep `dawarich-web.service`
and `dawarich-sidekiq-all.service` stopped while switching so old writers cannot
run during migrations. The existing `/var/lib/dawarich/secrets/secret-key-base`
must be preserved; do not regenerate it or move it into the Nix store.

Schema and data migrations run automatically. Several are irreversible and some
delete or rewrite data. Expect schema version `20261216130000` and data version
`20250720171241` after a successful upgrade.

## Verification

```bash
systemctl status dawarich-init-db.service dawarich-web.service dawarich-sidekiq-all.service
journalctl -b -u dawarich-init-db.service -u dawarich-web.service -u dawarich-sidekiq-all.service
dawarich-rails db:abort_if_pending_migrations
dawarich-rails data:abort_if_pending_migrations
sudo -u dawarich psql -d dawarich -Atc \
  "SELECT max(version) FROM schema_migrations; SELECT max(version) FROM data_migrations;"
curl -fsS https://geo.justalternate.com/api/v1/health
curl -fsS https://geo.justalternate.com/api/v1/ready
```

Test a Rauthy OIDC login and an authenticated `wss://geo.justalternate.com/cable`
connection. Monitor achievement/track backfill queues; they can remain busy after
the web service is healthy.

Only if the migration log explicitly reports an enqueue failure, investigate the
job named in that log. Do not run the optional France, deletion, renaming, or
track-reattachment jobs preemptively.

## Rollback

A previous NixOS generation alone is **not** a safe rollback. Stop web and
Sidekiq writers, restore `dawarich.sql.gz` and the `dawarich` state directory
from the same timestamped backup point, preserve the original `SECRET_KEY_BASE`,
and only then activate the previous NixOS generation.
