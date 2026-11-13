# dns.nix - Quad9 DNS (same servers as modules/nixos/system/dns.nix).
{ ... }: {
  networking = {
    knownNetworkServices = [ "Wi-Fi" "Ethernet" "Thunderbolt Ethernet" ];
    dns = [
      "9.9.9.9"
      "149.112.112.112"
      "2620:fe::fe"
      "2620:fe::9"
    ];
  };
}
