{ config, pkgs, lib, ... }:

{
  programs.git = {
    enable = true;
    lfs.enable = true;

    ignores = [
      "*.swp"
      "*.swo"
      "*~"
      ".DS_Store"
      "result"
      "result-*"
    ];

    settings = {
      user = {
        name = "Renan2010p";
        email = "renanluscad@proton.me";
      };

      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      fetch.prune = true;
      rebase.autoStash = true;
      merge.conflictStyle = "zdiff3";
      rerere.enabled = true;
      color.ui = true;

      core = {
        editor = "nvim";
        whitespace = "trailing-space,space-before-tab";
      };
    };
  };

  # git diff/log/show com visual moderno (delta).
  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      navigate = true;
      "side-by-side" = true;
      "line-numbers" = true;
    };
  };
}
