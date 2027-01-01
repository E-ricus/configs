# Version control tooling: Git, Jujutsu, and DiffBandit.
{...}: let
  # Public signing key (not secret). Used for both the signingkey path file
  # and the allowed_signers entry that lets `git log --show-signature` verify.
  signingKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAk54gxDF94p6X28Xmxqv3iU8VouaVJs1deZqRZrLmXU signing";
in {
  flake.modules.homeManager.vcs = {
    config,
    lib,
    pkgs,
    ...
  }: let
    diffbandit = pkgs.callPackage ../../packages/diffbandit.nix {};
    diffbanditExe = lib.getExe diffbandit;
  in {
    home.packages = [diffbandit];

    # Make the native Rust core available to diffbandit.nvim through its
    # standard discovery path: stdpath("data")/diffbandit/lib/.
    xdg.dataFile."nvim/diffbandit/lib/${diffbandit.ffiLibName}".source =
      "${diffbandit}/lib/${diffbandit.ffiLibName}";

    programs.lazygit = {
      enable = true;
      settings.git.diffRenderers = [
        {
          type = "stdinFilter";
          name = "diffbandit";
          colorArg = "never";
          command = "${diffbanditExe} pager --{{colorScheme}} --width={{width}}";
        }
        {
          type = "extDiff";
          name = "diffbandit ext-diff";
          command = "${diffbanditExe} ext-diff --{{colorScheme}} --width={{width}} --context={{diffContext}}";
        }
      ];
    };

    # allowed_signers file so SSH signatures verify locally
    # (`git log --show-signature`). The public key itself is not secret.
    # NOTE: the .pub file already exists on this host and is referenced by
    # user.signingkey directly; home-manager does not manage it here to avoid
    # clobbering the existing file. (Revisit when adding new hosts.)
    home.file.".ssh/allowed_signers".text = "${config.programs.git.settings.user.email} namespaces=\"git\" ${signingKey}\n";

    programs.git = {
      enable = true;
      settings = {
        user = {
          name = "Eric Puentes";
          email = "ericdpb@pm.me";
          signingkey = "~/.ssh/id_ed25519_signing.pub";
        };
        gpg.format = "ssh";
        gpg.ssh.allowedSignersFile = "~/.ssh/allowed_signers";
        commit.gpgsign = true;
        color.ui = true;
        core = {
          autocrlf = "input";
          editor = "vim";
          safecrlf = true;
        };
        alias = {
          ci = "commit";
          co = "checkout";
          s = "status";
          st = "status";
          br = "branch";
        };
        diff = {
          tool = "diffbandit";
          algorithm = "patience";
          compactionHeursitic = true;
        };
        merge = {
          tool = "diffbandit";
          conflictstyle = "zdiff3";
        };
        mergetool.diffbandit = {
          cmd = "${diffbanditExe} merge \"$BASE\" \"$LOCAL\" \"$REMOTE\" \"$MERGED\"";
          trustExitCode = true;
        };
        difftool.diffbandit.cmd = "${diffbanditExe} diff \"$LOCAL\" \"$REMOTE\"";
        pull.rebase = true;
        init.defaultBranch = "main";
      };
    };

    programs.jujutsu = {
      enable = true;
      settings = {
        user = {
          email = "ericdpb@pm.me";
          name = "Eric Puentes";
        };
        ui = {
          merge-editor = "diffbandit";
          diff-editor = "diffbandit";
        };
        "merge-tools".diffbandit = {
          program = diffbanditExe;
          merge-args = ["merge" "$base" "$left" "$right" "$output"];
          edit-args = ["edit" "$left" "$right"];
          diff-args = ["diff" "$left" "$right"];
          "merge-tool-edits-conflict-markers" = false;
        };
      };
    };
  };
}
