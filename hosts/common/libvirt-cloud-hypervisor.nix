# The libvirtd module puts pkgs.cloud-hypervisor on virtchd.service's PATH.
# cloud-hypervisor 53.1 on release-26.05 is marked insecure
# (GHSA-v7p5-939x-236r), so take the fixed 55.0 from nixpkgs-unstable instead
# of permitting the insecure package.
# Drop this module once the backport lands on release-26.05:
# https://github.com/NixOS/nixpkgs/pull/605351
{ lib, pkgs, ... }:

{
  systemd.services.virtchd.path = lib.mkForce [ pkgs.unstable.cloud-hypervisor ];
}
