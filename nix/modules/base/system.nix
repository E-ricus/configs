# Base system configuration — networking, nix settings, garbage collection.
# Included by all Linux hosts.
{inputs, ...}: {
  flake.modules.nixos.base-system = {pkgs, lib, ...}: {
    imports = [
      inputs.nix-index-database.nixosModules.nix-index
      inputs.ncro.nixosModules.ncro
    ];

    # Networking
    networking.networkmanager.enable = true;

    # Nix settings
    nix.settings = {
      experimental-features = ["nix-command" "flakes"];
      stalled-download-timeout = 0;
      # Allow this user to set substituters/keys via CLI flags.
      trusted-users = ["root" "ericus"];

      # Local Nix binary cache proxy.
      substituters = lib.mkForce ["http://localhost:8081"];
      narinfo-cache-positive-ttl = 0;
    };

    services.ncro = {
      enable = true;
      port = 8081;
      settings.upstreams = [
        {
          url = "https://cache.nixos.org";
          priority = 10;
          public_key = "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=";
        }
        {
          url = "https://cache.manic.systems";
          priority = 20;
          public_key = "cache.manic.systems-1:s6OZanN8Us8vRi0jVivP3qlMn0cYHBjBALKrNe5nH8s=";
        }
        {
          url = "https://noctalia.cachix.org";
          priority = 20;
          public_key = "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=";
        }
        {
          url = "https://cache.numtide.com";
          priority = 20;
          public_key = "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=";
        }
        {
          url = "https://nix-community.cachix.org";
          priority = 20;
          public_key = "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=";
        }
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
