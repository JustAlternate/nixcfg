# AskTheWorld archive — 2026-12-20

AskTheWorld was decommissioned because its public, unauthenticated `/api/run`
endpoint could amplify paid OpenRouter requests. The UI also started a paid run
automatically on a visitor's first page load.

## Current state

- `default.nix` is retained for historical reference but is **not imported** by
  `hosts/beaver/system/services/default.nix`.
- The public nginx locations and the paid worker are removed by the next
  NixOS rebuild.
- The worker was stopped manually before the configuration change.
- Source remains at `/var/www/world-heatmap` on beaver.
- A source-only archive (without `.env`, Git data, caches, logs, or
  `node_modules`) is stored at:
  `/var/backup/asktheworld/world-heatmap-2026-12-20.tar.gz`
  (root-owned, mode `0600`). New Restic snapshots include this directory after
  the backup configuration is activated; existing snapshots are unchanged.

## Restoration

1. Extract the archive to a root-owned directory outside the web root.
2. Review the source and dependencies; install locked Node dependencies rather
   than trusting the old `node_modules` directory.
3. Use a new, dedicated OpenRouter key with a hard spending limit. Do not reuse
   the shared key without reviewing its other consumers.
4. Add authentication and server-side global/per-user budgets before exposing
   any run endpoint. Disable autoplay.
5. Re-add the module import only after those controls are implemented and
   reviewed.

The encrypted shared OpenRouter secret remains in SOPS for its other consumers;
archiving this module does not rotate or delete it.
