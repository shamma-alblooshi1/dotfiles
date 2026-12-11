# SPDX-License-Identifier: MIT
 { self, config, lib, pkgs, ... }:
 
 {
  #Set the baseline with common.nix
  imports = [self.nixosModules.common-client self.nixosModules.sshd];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  # Origionally in hardware-configuration.nix
  boot = {
    initrd.availableKernelModules = ["xhci_pci" "thunderbolt" "nvme" "uas" "sd_mod" "rtsx_pci_sdmmc" ];
    initrd.kernelModules = [];
    kernelModules = ["kvm-intel"];
    extraModulePackages = [];
  };

  fileSystems."/" =
    { device = "/dev/disk/by-uuid/9cc4b50e-5534-45e2-b256-fbf4d4757f22";
      fsType = "ext4";
    };

  fileSystems."/boot" =
    { device = "/dev/disk/by-uuid/5B35-DEA5";
      fsType = "vfat";
      options = [ "fmask=0022" "dmask=0022" ];
    };

  swapDevices = [];

 
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

  # VirtualBox host
  virtualisation.virtualbox.host = {
    enable = true;
    enableExtensionPack = true;
  };

  # ST-LINK/V2 (0483:3748) USB access without sudo/chmod: stlink ships
  # 49-stlinkv2.rules (MODE:="0666"), so the probe is read-write on every
  # plug-in. Used by st-info/st-flash and STM32CubeProgrammer.
  services.udev.packages = [ pkgs.stlink ];

  # Fix: VirtualBox (Qt) crashes (SIGABRT) when opening a native file dialog
  # — e.g. the ISO picker in New/Add — because the GTK3 file chooser can't find
  # its "org.gtk.Settings.FileChooser" GSettings schema in the GNOME session env.
  # Expose GTK3's schema dir to the session so the native dialog works.
  environment.sessionVariables.XDG_DATA_DIRS = [
    "${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}"
  ];

  # The global useDHCP flag is deprecated, therefore explicitly set to false
  # here. Per-interface useDHCP will be mandatory in the future, so this
  # generated config replicates the default behaviour.
  #networking.interfaces.wlp0s20f3.useDHCP = true;

  #TODO Replace this with the name of the nixosConfiguration so it can be common
  # Define your hostname
  networking.hostName = "lenovo";

  networking = {
  firewall.enable = true;
  firewall.extraCommands =  '' 
        '';
};


 

  # Configure keymap in X11
  services.xserver.xkb = {
    # services.xserver.xkb.layout = "us";
    # services.xserver.xkb.options = "eurosign:e,caps:escape";
  };
  

  
   

  # This also enable the gpclient.
 

  console.useXkbConfig = true;

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "23.05";
}
