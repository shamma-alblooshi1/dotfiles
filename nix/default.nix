# SPDX-License-Identifier: Apache-2.0
{inputs, ...}: {
  imports = [
    # numtide devshell flake module: enables the `devshells.<name>` option used
    # by ./devshells/reverse-engineering.nix.
    inputs.devshell.flakeModule
    ./checks.nix
    ./devshell.nix
    ./devshells/reverse-engineering.nix
    ./nixpkgs.nix
    ./treefmt.nix
  ];
}
