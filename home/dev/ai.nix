{ pkgs, ... }:
{
  home.packages = [
    # Local LLM runtime for lyria-live: llama.cpp with the Vulkan backend for
    # the Radeon 780M iGPU (prefill) alongside AVX-512 CPU inference.
    (pkgs.llama-cpp.override { vulkanSupport = true; })
  ];
}
