# OCR: Tesseract with the languages below. Distros and macOS get the same
# languages natively (registry.nix `native`).
# To add Simplified Chinese, uncomment "chi_sim" here and add the native
# package: tesseract-data-chi_sim (pacman), tesseract-ocr-chi-sim (apt),
# tesseract-ocr-data-chi_sim (apk); brew already has it in tesseract-lang.
{ lib, pkgs, molni, ... }: {
  home.packages = lib.optional (molni.useNix "ocr") (pkgs.tesseract5.override {
    enableLanguages = [ "eng" "rus" ]; # "chi_sim"
  });
}
