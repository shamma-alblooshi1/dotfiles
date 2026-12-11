# SPDX-License-Identifier: MIT
#
# Reverse engineering / binary analysis + forensics devshell.
# Adapted from Brian McGillion's dotfiles:
#   https://github.com/brianmcgillion/dotfiles/blob/75cabbcf/nix/devshells/reverse-engineering.nix
#
# Enter with: `nix develop .#reverse-engineering`
#
{inputs, ...}: {
  perSystem = {
    system,
    lib,
    ...
  }: let
    # DEVIATION FROM UPSTREAM: the seclab-pkgs toolsets assert that their own
    # overlay is applied to `pkgs` (they need ghidra-re, mcp-reva, libtriton,
    # ...). Rather than apply that overlay to this flake's global `pkgs` (which
    # would pull it into every `nixos-rebuild` for every host), we build a
    # devshell-local `pkgs` here so the overlay's blast radius is just this
    # shell. Same tools, nothing else in the config changes.
    #
    # Built from the pinned seclab-nixpkgs (flake input), the revision the
    # overlay is known to evaluate and build against. See the input comment in
    # flake.nix for why this specific pin.
    pkgs = import inputs.seclab-pkgs.inputs.nixpkgs {
      inherit system;
      config.allowUnfree = true;
      overlays = [inputs.seclab-pkgs.overlays.default];
    };

    inherit (inputs.seclab-pkgs.lib) toolsets;

    # pwntools ships a bin/checksec and pulls in ropgadget, so the python env
    # provides both bins too and buildEnv refuses the collision.
    binary-analysis = lib.subtractLists [pkgs.checksec pkgs.ropgadget] (
      toolsets.binary-analysis {inherit pkgs;}
    );

    # rizin and cutter each wrap their own rz-ghidra build, so their copies of
    # lib/rizin/plugins and rz_ghidra.pc differ and buildEnv refuses the collision.
    # Both tools load plugins through their own NIX_RZ_PREFIX, so which copy wins
    # in the merged tree does not matter.
    cutter = pkgs.cutter.withPlugins (ps: [ps.rz-ghidra]);
    reversing = lib.remove cutter (toolsets.reversing {inherit pkgs;}) ++ [(lib.lowPrio cutter)];
  in {
    devshells.reverse-engineering = {
      devshell = {
        name = "reverse-engineering";
        meta.description = "Binary analysis: ghidra+ReVa, angr, rizin, gdb+pwndbg, frida, pwntools";
        # For a disk image, reach for qemu-nbd plus sleuthkit before mounting
        # anything: `qemu-nbd -r -c /dev/nbd0 image.vdi` exposes any format qemu
        # knows as a read-only block device, and sleuthkit (fls, icat) walks and
        # extracts from NTFS by inode without a filesystem mount at all.
        packages =
          binary-analysis
          ++ reversing
          ++ toolsets.debugging {inherit pkgs;}
          ++ toolsets.forensics {inherit pkgs;}
          ++ toolsets.python {inherit pkgs;}
          ++ [
            # keep-sorted start
            pkgs.binutils
            pkgs.binwalk
            pkgs.file
            pkgs.hexyl
            pkgs.mcp-reva
            pkgs.patchelf
            pkgs.scanmem
            # open-source ST-LINK tools: st-info, st-flash, st-util. lowPrio
            # because stlink and stm32cubeprogrammer both ship the same
            # lib/udev/rules.d/49-stlinkv2.rules and buildEnv refuses the clash.
            (lib.lowPrio pkgs.stlink)
            # Prebuilt in the ghaf-dev cache (see flake.nix substituters), so no
            # ST zip needed: requireFile only triggers on a cache miss.
            pkgs.stm32cubeprogrammer
            pkgs.unixtools.xxd
            #pkgs.unblob
            pkgs.upx
            pkgs.yara
            # keep-sorted end
          ];
      };

      env =
        [
          # mcp-reva and pyghidra locate Ghidra through these two.
          {
            name = "GHIDRA_INSTALL_DIR";
            value = "${pkgs.ghidra-re}/lib/ghidra";
          }
          {
            name = "JAVA_HOME";
            value = pkgs.openjdk21.home;
          }
          # libtriton installs outside the python env.
          {
            name = "PYTHONPATH";
            prefix = "${pkgs.libtriton}/${pkgs.python3.sitePackages}";
          }
        ]
        ++ lib.optional pkgs.stdenv.hostPlatform.isx86_64 {
          name = "DynamoRIO_DIR";
          value = "${pkgs.dynamorio}/cmake";
        };
    };
  };
}
