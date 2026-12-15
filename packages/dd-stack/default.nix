{ pkgs }:
let
  python = pkgs.python3.withPackages (ps: [ ps.evdev ]);
in
pkgs.writeShellScriptBin "dd-stack" ''
  exec ${python}/bin/python3 ${./dd-stack.py} "$@"
''
