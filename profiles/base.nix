# base - what every MolniOS machine gets: shells, editor, CLI tools, updates.
{
  apps = [
    "cli" "nix-tools" "topgrade"
    "fish" "zsh"
    "lazyvim" "yazi" "shells" "fonts"
    "config-cleanup"
  ];
}
