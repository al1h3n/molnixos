# hosts.nix - adds molnios-shared/config/hosts to /etc/hosts.
#
# nix-darwin has no `networking.extraHosts` (maconlyos used one, which does not
# exist), and taking over /etc/hosts with environment.etc would need the hash
# of Apple's stock file. So the lines go between two marker comments instead:
# re-running replaces only that block, everything else in /etc/hosts stays.
{ variables, ... }: {
  system.activationScripts.postActivation.text = ''
    echo "molnios: updating /etc/hosts block" >&2
    begin='# >>> molnios >>>'
    end='# <<< molnios <<<'
    tmp=$(mktemp)
    # Drop the old block (if any), then append the current one.
    /usr/bin/sed "/^$begin\$/,/^$end\$/d" /etc/hosts > "$tmp"
    { echo "$begin"; cat ${variables.hosts}; echo "$end"; } >> "$tmp"
    cat "$tmp" > /etc/hosts
    rm -f "$tmp"
  '';
}
