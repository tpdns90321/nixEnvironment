{ config, lib, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../k3sCluster
  ];

  services.openssh.enable = true;
  programs.mosh.enable = true;

  # Headless storage host: no graphical terminal or screen locker.
  home-manager.users.kang.programs.foot.enable = lib.mkForce false;
  home-manager.users.kang.programs.swaylock.enable = lib.mkForce false;
}
