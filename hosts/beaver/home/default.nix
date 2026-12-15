{
  inputs,
  ...
}:
{
  imports = [
    ../../../modules/home/zsh.nix
    ../../../home/shell/llm
    ../../../home/shell/fastfetch.nix
    ../../../home/shell/k9s.nix
    ../../../home/shell/packages.nix
    ../../../modules/home/ssh.nix
    ../../../modules/home/git.nix
    ../../../modules/home/tmux.nix
    inputs.sops-nix.homeManagerModules.sops
    ./agent.nix
  ];

  home = {
    username = "root";
    homeDirectory = "/root";

    stateVersion = "24.05";

    sessionVariables = {
      EDITOR = "nvim";
    };
  };

  programs.home-manager.enable = true;
}
