# Local Open WebUI 0.14.3 package

This package starts from the official nixpkgs 0.13.4 expression at revision
`23bf3288d87fd6d46b0f2ef6e7050b770839f5d6` and updates it to Open WebUI 0.14.3.
It is used only by beaver through `pkgs.beaverSecurity.openWebui0143`.

## Runtime requirements

- Use `python312Packages`: upstream declares Python `>=3.11,<3.13`.
- `monty.nix`, `monty-client.nix`, and `monty-runtime.nix` vendor the Monty 1.7.0
  recipes from NixOS/nixpkgs PR #604020 (head `172b6b2f0ba0b25fbe5d908e4b29371569d4c388`).
  Open WebUI 0.14.3 pins Monty 1.6.0, but the package's existing relaxed
  dependency policy permits 1.7.0, which provides the required `AsyncMonty` API.
- `MONTY_BIN` points to the runtime worker binary. Import checks alone are not
  sufficient; test an actual sandboxed execution after upgrading.

## Relaxed dependencies

The isolated nixpkgs set does not match every upstream pin. Notable examples
include `av` 19.0.2 versus 14.0.1, `jiter` 0.17.0 versus 0.19.0,
`pydantic-monty` 1.7.0 versus 1.6.0, and `python-calamine` 0.8.3 versus 0.10.0.
The existing `pythonRelaxDeps` behavior is intentional, but audio/video,
calendar, spreadsheet, automation, and Monty execution need runtime verification.
Do not assume upstream-pinned dependency fidelity.

`update.sh` refreshes source/npm/pyodide hashes. After every update, review
`pyproject.toml`, the Monty recipes, and the migration notes manually before
building or switching.
