{ config, pkgs, lib, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  sops.age.keyFile = "/etc/sops/age/keys.txt";

  sops.secrets.wpa_supplicant_secret = {
    sopsFile = ./wpa_supplicant_secret;
    format = "binary";
  };
  sops.secrets.wg_conf_secret = {
    sopsFile = ./wg_conf_secret;
    format = "binary";
  };
  sops.secrets.k3s_token_secret = {
    sopsFile = ./k3s_token_secret;
    format = "binary";
  };
  sops.secrets.wg_home_secret = {
    sopsFile = ./wg_home_secret;
    format = "binary";
  };

  # Installed with nixos/default.nix stateVersion "25.11" (1e78c76); keep it pinned.
  system.stateVersion = lib.mkForce "25.11";

  boot.supportedFilesystems = [ "nfs" ];

  security.pam.enableFscrypt = true;
  services.openssh.enable = true;
  services.openssh.settings.KbdInteractiveAuthentication = false;
  services.resolved.settings.Resolve.DNSStubListenerExtra = "192.168.172.1";
  services.k3s = {
    enable = true;
    tokenFile = config.sops.secrets.k3s_token_secret.path;
    role = "agent";
    serverAddr = "https://192.168.219.150:6443";
    extraFlags = "--node-external-ip=192.168.1.123";
  };

  programs.mosh.enable = true;

  boot.kernel.sysctl = {
    "net.ipv4.ip_forward" = true;
  };

  networking.useNetworkd = true;
  networking.useDHCP = false;
  networking.hostName = "kang-odyssey";
  networking.nameservers = [ "192.168.219.150" ];
  networking.bridges.br-internal.interfaces = [ "enp2s0" "enp3s0" ];

  networking.wireless.enable = true;
  networking.wireless.secretsFile = config.sops.secrets.wpa_supplicant_secret.path;
  networking.wireless.networks = {
    kang_5G.pskRaw = "ext:psk_kang";
  };

  networking.wg-quick.interfaces.wg-vxlan = {
    configFile = config.sops.secrets.wg_conf_secret.path;
  };

  systemd.network.networks."20-wlo" = {
    enable = true;

    matchConfig = {
      Name = "wlo2";
    };

    networkConfig = {
      DHCP = "ipv4";
      IPv4Forwarding = true;
      DNSDefaultRoute = false;
    };

    dhcpV4Config = { UseDNS = false;  };
    dhcpV6Config = { UseDNS = false;  };
  };

  systemd.network.networks."20-br-internal" = {
    enable = true;

    matchConfig = {
      Name = "br-internal";
    };

    networkConfig = {
      Address = "192.168.172.1/24";
      DHCPServer = true;
      IPv4Forwarding = true;
    };

    dhcpServerConfig = {
      DNS = "192.168.172.1";
    };

    linkConfig = {
      RequiredForOnline = "no";
    };
  };

  # Keep traffic from br-internal out of k3s' PREROUTING/FORWARD handling.
  # k3s (kube-proxy/flannel) re-inserts its jumps at the top on restart, so the
  # RETURN rules must be re-asserted idempotently, both on k3s (re)start and by timer.
  systemd.services.k3s-exclude-routing = let
    script = pkgs.writeShellApplication {
      name = "k3s-exclude-routing";
      runtimeInputs = [ pkgs.iptables pkgs.gawk ];
      text = ''
        comment="odyssey-br-internal-bypass"

        # ensure <table> <chain>: our RETURN rule must come before any k3s jump
        # (KUBE-*, FLANNEL*, CNI-*). KUBE-ROUTER-* is ignored because the netpol
        # controller always forces itself to position 1.
        ensure() {
          local table="$1" chain="$2"
          local rule=(-i br-internal -m comment --comment "$comment" -j RETURN)
          local ours first_k3s
          ours=$(iptables -t "$table" -S "$chain" | awk -v c="$comment" 'NR>1 && index($0, c) { print NR-1; exit }')
          first_k3s=$(iptables -t "$table" -S "$chain" | awk 'NR>1 && / -j (KUBE-|FLANNEL|CNI-)/ && !/ -j KUBE-ROUTER-/ { print NR-1; exit }')

          if [ -n "$ours" ] && { [ -z "$first_k3s" ] || [ "$ours" -lt "$first_k3s" ]; }; then
            return 0
          fi

          while iptables -t "$table" -C "$chain" "''${rule[@]}" 2>/dev/null; do
            iptables -t "$table" -D "$chain" "''${rule[@]}"
          done
          iptables -t "$table" -I "$chain" 1 "''${rule[@]}"
          echo "re-inserted RETURN rule at $table/$chain:1"
        }

        ensure nat PREROUTING
        ensure filter FORWARD
      '';
    };
  in {
    description = "Exclude br-internal traffic from k3s PREROUTING/FORWARD chains";
    after = [ "k3s.service" ];
    partOf = [ "k3s.service" ];
    wantedBy = [ "k3s.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = lib.getExe script;
    };
  };

  systemd.timers.k3s-exclude-routing = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "1min";
      OnUnitActiveSec = "30s";
    };
  };

  networking.firewall = {
    allowedUDPPorts = [ 67 68 53 51845 ];
  };

  networking.wg-quick.interfaces.wg-home = {
    address = [ "192.168.123.1/24" ];
    listenPort = 51845;
    privateKeyFile = config.sops.secrets.wg_home_secret.path;
    postUp = ''
      ${pkgs.iptables}/bin/iptables -t nat -C POSTROUTING -s 192.168.123.0/24 -j MASQUERADE 2>/dev/null || \
        ${pkgs.iptables}/bin/iptables -t nat -I POSTROUTING 1 -s 192.168.123.0/24 -j MASQUERADE
    '';
    preDown = ''
      ${pkgs.iptables}/bin/iptables -t nat -D POSTROUTING -s 192.168.123.0/24 -j MASQUERADE || true
    '';
    peers = [
      {
        publicKey = "KSY+aV+oqhKm1rrX8CJlY9hHNClwjpQrI/glFoLHmhM=";
        allowedIPs = [ "192.168.123.3/32" ];
      }
    ];
  };
}
