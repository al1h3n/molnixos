# Regression test for the two Hypr3D patches (pkgs/hypr3d-*.patch): renders
# two tiny glTF files headless (Mesa llvmpipe, surfaceless EGL) and reads the
# pixels back. Fails when upstream changes break the patched sampling code.
#   nix build .#checks.x86_64-linux.hypr3d-sampling
{ stdenv, pkg-config, python3, hyprgraphics, hyprutils, cairo, libglvnd, mesa, hypr3d }:
stdenv.mkDerivation {
  pname = "hypr3d-sampling-check";
  version = "1";
  # The plugin's own source and patches, so the test covers exactly what is installed.
  inherit (hypr3d) src patches;
  nativeBuildInputs = [ pkg-config python3 ];
  buildInputs = [ hyprgraphics hyprutils cairo libglvnd ];
  dontConfigure = true;
  buildPhase = ''
    runHook preBuild
    $CXX -std=c++23 -O2 -pthread -I. -Isrc \
      ${./tests/hypr3d-sampling.cpp} src/Render/MapModel.cpp \
      src/Render/PlayerModel.cpp src/World/MapCollision.cpp src/World/Camera.cpp \
      $(pkg-config --cflags --libs hyprgraphics hyprutils cairo) -lGLESv2 -lEGL \
      -o check-sampling
    runHook postBuild
  '';
  doCheck = true;
  checkPhase = ''
    runHook preCheck
    python3 ${./tests/hypr3d-sampling-fixtures.py} fixtures
    # No /run/opengl-driver in the sandbox: point glvnd at Mesa's software renderer.
    __EGL_VENDOR_LIBRARY_FILENAMES=${mesa}/share/glvnd/egl_vendor.d/50_mesa.json \
    LIBGL_ALWAYS_SOFTWARE=1 \
      ./check-sampling fixtures/authored.glb fixtures/default.glb
    runHook postCheck
  '';
  installPhase = ''
    install -Dm755 check-sampling $out/bin/check-sampling
  '';
}
