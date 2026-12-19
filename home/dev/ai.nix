{ pkgs, ... }:
let
  # Multilingual Nemotron 3.5 streaming needs sherpa-onnx >= 1.13 for
  # prompt-index language routing; nixos-26.05 ships 1.12.38, and the
  # unstable package set uses Python 3.14, so keep a small dedicated env.
  sttPython = pkgs.unstable.python3.withPackages (ps: [
    ps.numpy
    ps.sherpa-onnx
  ]);
in
{
  home.packages = [
    # Local LLM runtime for lyria-live: llama.cpp with the Vulkan backend for
    # the Radeon 780M iGPU (prefill) alongside AVX-512 CPU inference.
    (pkgs.llama-cpp.override { vulkanSupport = true; })

    # Python interpreter for lyria-live's local STT sidecar (sherpa-onnx).
    (pkgs.writeShellScriptBin "lyria-stt-python" ''
      exec ${sttPython}/bin/python3 "$@"
    '')
  ];
}
