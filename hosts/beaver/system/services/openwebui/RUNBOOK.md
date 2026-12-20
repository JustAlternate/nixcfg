# Open WebUI — RUNBOOK

Chat UI for the LLM stack: the full OpenRouter catalog.
Served at `https://ai.justalternate.com` (nginx reverse-proxies to loopback).

## Architecture

```
Browser ──HTTPS──▶ nginx (ai.justalternate.com)
                     ▼
                open-webui (127.0.0.1:3040)
                     │  provider connections (Admin Settings → Connections)
                     └─ OpenRouter  https://openrouter.ai/api/v1   (sk-or-…)
```

- **Auth**: Rauthy OIDC (`ENABLE_PASSWORD_AUTH=false`, login form off). OIDC client
  secret lives in the sops `OPENWEBUI/ENV` environment file.
- **State**: SQLite at `/var/lib/open-webui/data/webui.db` (owned by `nobody`, mode 0600).
- **Secrets**: sops `OPENWEBUI/ENV` is injected via `environmentFile`. Caveat: the
  `OPENAI_API_*` variables in that file only *seed* the DB through the config
  migration; at runtime Open WebUI reads connections from the DB (`config` table),
  so the admin UI is authoritative for providers.

## Model visibility (read this before touching the admin UI)

Open WebUI 0.14.3 builds its model list from two sources:

1. **Provider models** — fetched live from each enabled connection.
2. **Workspace "override" rows** — rows in the `model` table with
   `base_model_id = NULL` that share an id with a provider model.

`open_webui/utils/models.py:get_all_models()` then does:

- active override (`is_active = 1`) → replaces the provider model's metadata;
- **inactive override (`is_active = 0`) → removes the provider model entirely.**

The Admin → Models "create/sync" flow writes those rows **inactive**, so every model
you touch there disappears from the chat model picker.

**Rule: never use Admin → Models to "pick" OpenRouter models.** They are already
available once the OpenRouter connection is enabled. If shadows reappear, run
`owui-models`.

### owui-models

On-demand reconciler (package `packages/owui-models`, installed on beaver):

```bash
owui-models          # dry run: report + what would be removed
owui-models --apply  # delete inactive override rows, checkpoint WAL
```

It keeps active overrides, reads connection URLs/keys from the DB at runtime (no
secrets in nix), and is safe to re-run.

**Access**: `BYPASS_MODEL_ACCESS_CONTROL=true` is set for the service so every
visible model is usable by any signed-in user. This is a 2-person instance; there
are no per-model access grants.

**Live catalog**: `models.base_models_cache=false` in the DB config, so the
provider list is re-fetched from OpenRouter on every model-list load. Newly added
OpenRouter models appear automatically (no restart, no timer). To trade freshness
for fewer upstream calls, flip it back to `true` and a restart/`refresh=true`
becomes necessary again.

## Ops

```bash
journalctl -u open-webui -f
sudo systemctl restart open-webui
```

Inspect workspace overrides:

```bash
sudo sqlite3 /var/lib/open-webui/data/webui.db \
  "SELECT id, is_active FROM model WHERE base_model_id IS NULL;"
```

Backup (stop the service for a consistent copy of the database, uploads, and
vector index):

```bash
backup_dir="/root/webui-backup-$(date +%F-%H%M%S)"
sudo install -d -m 0700 "$backup_dir"
sudo systemctl stop open-webui
sudo cp -a /var/lib/private/open-webui/data/. "$backup_dir"/
sudo systemctl start open-webui
```

The current security target is Open WebUI 0.14.3. Do not stop at 0.13.0–0.13.4,
which have a critical preview-path advisory when terminals are configured.
If session-token theft is suspected, revoke user sessions after upgrading and
restart the service to drop prepared live streams.

## 0.14 migration notes

- Expect users to sign in again. Browser tokens move to HTTP-only cookies with
  short-lived renewal; browsers need Web Crypto and IndexedDB. Review scripted
  clients separately because browser responses no longer expose a copyable JWT.
- Review folder memories and existing sharing grants before upgrading. ColBERT
  is no longer bundled, and legacy Office formats can require an external
  extractor.
- The local package uses the host's cached Python 3.13 stack and Monty 1.7.0
  instead of Python 3.12 because the Python 3.12 closure needs more store space
  than beaver has available. Upstream declares Python `<3.13`; dependency
  versions are relaxed, so verify Monty `run_program`/automation callbacks,
  audio/video, calendar, spreadsheet, streamed chat, WebSockets, and HTTP
  polling fallback.
- Rollback requires restoring the full offline data copy as well as the previous
  package. Never start 0.12.2 directly on a database migrated by 0.13+.

## Connections

Manage providers in **Admin Settings → Connections**:

- OpenRouter: `https://openrouter.ai/api/v1` + `sk-or-…`.

## Troubleshooting

- **Model not showing**: inactive override shadow. Check
  `SELECT COUNT(*) FROM model WHERE base_model_id IS NULL AND is_active = 0;`
  then `sudo owui-models --apply` and hard-refresh.
- **Model still not visible after fixing the DB**: browser cache — hard refresh
  (Ctrl-Shift-R). The provider catalog is re-fetched on every model-list load
  (`models.base_models_cache=false`), so new OpenRouter models show up on the
  next page load without a restart.
- **Catalog goes stale after adding models on OpenRouter**: it shouldn't anymore
  (cache is off). If it does, `models.base_models_cache` was turned back on —
  restart the service or hit `/api/models?refresh=true`.
