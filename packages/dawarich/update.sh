#!/usr/bin/env bash
set -euo pipefail

# Run with pinned versions of curl, jq, nix, bundix, prefetch-npm-deps, and nixfmt.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)"
TAG="${1:-$(curl -sS --max-time 30 https://api.github.com/repos/Freika/dawarich/releases/latest | jq -r .tag_name)}"
VERSION="${TAG#v}"

PREFETCH=$(nix flake prefetch --json "github:Freika/dawarich/$TAG")
SOURCE_HASH=$(jq -r .hash <<<"$PREFETCH")
cat >"$SCRIPT_DIR/sources.json" <<EOF
{
  "version": "$VERSION",
  "hash": "$SOURCE_HASH",
  "npmHash": "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
}
EOF

SOURCE_DIR=$(nix build --no-link --print-out-paths --impure \
  --argstr repoRoot "$REPO_ROOT" --expr '
    let
      flake = builtins.getFlake ("git+file://" + repoRoot);
      pkgs = flake.inputs.beaver-security.legacyPackages.${builtins.currentSystem};
    in (pkgs.callPackage (repoRoot + "/packages/dawarich/package.nix") { }).src
  ')

bundix \
  --lockfile="$SOURCE_DIR/Gemfile.lock" \
  --gemfile="$SOURCE_DIR/Gemfile" \
  --gemset="$SCRIPT_DIR/gemset.nix"

NPM_HASH=$(prefetch-npm-deps "$SOURCE_DIR/package-lock.json")
sed -i "s/\"npmHash\": \"[^\"]*\"/\"npmHash\": \"$NPM_HASH\"/" "$SCRIPT_DIR/sources.json"
nixfmt "$SCRIPT_DIR/gemset.nix" "$SCRIPT_DIR/package.nix"
echo "Updated Dawarich to $VERSION. Review upstream migration notes before building."
