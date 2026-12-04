# Base system configuration — networking, nix settings, garbage collection.
# Included by all Linux hosts.
{inputs, ...}: {
  flake.modules.nixos.base-system = {pkgs, ...}: {
    imports = [inputs.nix-index-database.nixosModules.nix-index];

    # Networking
    networking.networkmanager.enable = true;

    # Nix settings
    nix.settings = {
      experimental-features = ["nix-command" "flakes"];
      stalled-download-timeout = 0;
      # Allow this user to set substituters/keys via CLI flags.
      trusted-users = ["root" "ericus"];

      extra-substituters = ["https://cache.manic.systems"];
      extra-trusted-public-keys = [
        "cache.manic.systems-1:s6OZanN8Us8vRi0jVivP3qlMn0cYHBjBALKrNe5nH8s="
      ];
    };

    # Use the prebuilt nix-index database for missing-command suggestions.
    programs.nix-index = {
      enableFishIntegration = true;
      enableZshIntegration = true;
    };

    # Garbage collection
    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 2d";
    };

    # Firmware updates
    services.fwupd.enable = true;

    # Essential system packages
    environment.systemPackages = with pkgs; [
      git
      wget
      curl
      vim
      home-manager
      fish
      usbutils
    ];

    programs.tack = {
      enable = true;
      package = inputs.tack.packages.${pkgs.stdenv.hostPlatform.system}.default;
    };

    # Enable fish shell system-wide
    programs.fish.enable = true;
    # Fixes using dynamic linked non nixos binaries.
    programs.nix-ld.enable = true;
  };
}
