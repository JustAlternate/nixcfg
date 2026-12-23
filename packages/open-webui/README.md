# Local Open WebUI 0.14.3 package

This package starts from the official nixpkgs 0.13.4 expression at revision
`23bf3288d87fd6d46b0f2ef6e7050b770839f5d6` and updates it to Open WebUI 0.14.3.
It is used only by beaver through `pkgs.beaverSecurity.openWebui0143`.

## Runtime requirements

- Upstream declares Python `>=3.11,<3.13`, but this build uses the
  `python313Packages` stack from the `nixpkgs-openwebui` flake input, pinned at
  `02c2b5b48355961ddce5bb2b7d5dd1a56449ed65` (nixos-26.05). The Python 3.12
  closure requires roughly 17.6 GiB unpacked on beaver, which does not fit the
  available store space. Runtime behavior is therefore verified explicitly on
  Python 3.13.18. Keeping the 26.05 pin avoids rebuilding the Python 3.13/ML
  closure on beaver after the NixOS 26.11 upgrade.
- `monty.nix`, `monty-client.nix`, and `monty-runtime.nix` vendor the Monty 1.7.0
  recipes from NixOS/nixpkgs PR #604020 (head `172b6b2f0ba0b25fbe5d908e4b29371569d4c388`).
  Open WebUI 0.14.3 pins Monty 1.6.0, but the package's existing relaxed
  dependency policy permits 1.7.0, which provides the required `AsyncMonty` API.
  Monty is built with the isolated package set's Rust 1.99 toolchain and
  `zstd`/`aws-lc` native libraries, because the stable set's Rust 1.95 is too old.
  One telemetry test is excluded because stable Python 3.13's
  `opentelemetry-sdk` 1.34 lacks its test-only helper.
- `MONTY_BIN` points to the runtime worker binary. Import checks alone are not
  sufficient; test an actual sandboxed execution after upgrading.

## Relaxed dependencies

The cached stable Python 3.13 set does not match every upstream pin. Notable
examples include `av` 17.0.1 versus 14.0.1, `jiter` 0.12.0 versus 0.19.0,
`pydantic-monty` 1.7.0 versus 1.6.0, and `python-calamine` 0.6.0 versus 0.10.0.
Runtime-critical differences are patched locally:

- `mcp` 2.3.0, `mcp-types` 2.3.0, `httpx2` 2.13.1, `httpcore2` 2.13.1,
  `uv-dynamic-versioning` 0.14.1, and `dunamai` 1.26.3 are built from the
  isolated nixpkgs recipes against the cached Python 3.13 set.
- `idna` 3.20 and the cached isolated `aiohttp` 3.14.5 are placed ahead of the
  stable versions on the wrapper `PYTHONPATH`. This avoids rebuilding their
  large reverse-dependency closures; `httpx2`'s idna metadata check is relaxed
  to match the runtime override.

The existing `pythonRelaxDeps` behavior is intentional, but audio/video,
calendar, spreadsheet, automation, and Monty execution need runtime verification.
Do not assume upstream-pinned dependency fidelity.

`update.sh` refreshes source/npm/pyodide hashes. After every update, review
`pyproject.toml`, the Monty recipes, and the migration notes manually before
building or switching.
