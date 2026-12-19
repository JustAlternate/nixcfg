{ pkgs, ... }:
let
  # The Parakeet TDT v3 / multilingual models need sherpa-onnx >= 1.13;
  # nixos-26.05 ships 1.12.x, so use a small unstable Python 3.14 env.
  sttPython = pkgs.unstable.python3.withPackages (ps: [
    ps.numpy
    ps.sherpa-onnx
  ]);
in
{
  home.packages = [
    # Python interpreter for Maestro's local STT sidecar (sherpa-onnx).
    (pkgs.writeShellScriptBin "maestro-stt-python" ''
      exec ${sttPython}/bin/python3 "$@"
    '')

    # Maestro voice assistant (project binary in ~/projects/maestro).
    (pkgs.writeShellScriptBin "maestro" ''
      exec "$HOME/projects/maestro/maestro" "$@"
    '')
  ];
}
