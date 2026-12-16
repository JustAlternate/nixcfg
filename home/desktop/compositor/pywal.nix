{ pkgs, ... }:
{
  home.packages = with pkgs; [
    pywal
    pywalfox-native
  ];

  xdg.configFile."wal/templates/".source = ./pywal-templates;

  # Ensure the wal cache dir exists with a default colors file before the first
  # `wal` run, so tools reading `~/.cache/wal/colors-*` have files from the start.
  home.activation.ensureWalCache = ''
    $DRY_RUN_CMD mkdir -p "$HOME/.cache/wal"
    $DRY_RUN_CMD cp -n "${./pywal/default-colors-hypr}" "$HOME/.cache/wal/colors-hypr"
    $DRY_RUN_CMD chmod 600 "$HOME/.cache/wal/colors-hypr"
  '';
}
