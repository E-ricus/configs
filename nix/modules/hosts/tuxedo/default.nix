# Host: tuxedo — Intel laptop with encrypted storage and Secure Boot.
{
  inputs,
  config,
  ...
}: {
  flake.nixosConfigurations.tuxedo = inputs.nixpkgs.lib.nixosSystem {
    modules = with config.flake.modules.nixos; [
      defaults
      ericus
      base-system
      locale
      boot-lanzaboote
      disko-luks-btrfs
      graphics
      media
      keyboards-zsa
      keyboards-qmk
      vpn
      vpn-mullvad

      ({...}: {
        networking.hostName = "tuxedo";
        my.display.scale = 1.50;

        imports = [./_hardware.nix];

        # Verify the disk identity from the installer before running Disko.
        diskoConfig.device = "/dev/nvme0n1";
        diskoConfig.swapSize = "75G";

        security.tpm2 = {
          enable = true;
          pkcs11.enable = true;
          tctiEnvironment.enable = true;
        };

        # Hibernation
        boot.resumeDevice = "/dev/mapper/crypted";
        boot.kernelParams = [
          "resume_offset=533760"
          "i915.force_probe=!a7a0"
          "xe.force_probe=a7a0"
        ];

        # Suspend then hibernate
        systemd.sleep.settings.Sleep.HibernateDelaySec = "15min";

        services.logind.settings.Login = {
          HandleLidSwitch = "suspend-then-hibernate";
          HandleLidSwitchExternalPower = "suspend";
        };

        services.fstrim.enable = true;
        hardware.brillo.enable = true;
      })
    ];
  };
}
