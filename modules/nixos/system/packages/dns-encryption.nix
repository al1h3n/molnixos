# dns-encryption.nix - Quad9 through systemd-resolved with DNSSEC and DNS-over-TLS.
# Use it instead of ../dns.nix. `#dns.quad9.net` is the name the TLS
# certificate is checked against (without it, DoT cannot verify the server).
{ ... }:
let
  quad9 = import ../dns-servers.nix;
in {
  networking = {
    nameservers = map (ip: "${ip}#dns.quad9.net") quad9;
    networkmanager.dns = "systemd-resolved";
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSSEC = "true";
      DNSOverTLS = "true";
      Domains = [ "~." ];
      FallbackDNS = quad9;
    };
  };
}
