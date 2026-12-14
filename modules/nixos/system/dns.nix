# dns.nix - Custom DNS configuration using Quad9.
# Quad9 filters malicious domains by default.
# When WARP is enabled -> WARP's DNS, when disabled -> these ones.
{ ... }: {
  networking = {
    # Cloudflare instead: "1.1.1.3" "1.0.0.3" "2606:4700:4700::1113" "2606:4700:4700::1003"
    nameservers = import ./dns-servers.nix;

    # NetworkManager must not overwrite /etc/resolv.conf with the router's DNS.
    # (It also disables dhcpcd, so no dhcpcd option is needed.)
    networkmanager.dns = "none";
  };
}
