# gecko.nix - LibreWolf and Firefox (both Gecko) from one config. Not a
# registry app itself: librewolf.nix and firefox.nix are one-line wrappers
# that pick the browser (`import ./gecko.nix "librewolf"`).
#
# Only values that differ from the browser's own default are set. Most of
# Firefox's list is therefore missing on LibreWolf: its librewolf.cfg and
# policies.json (lib/librewolf/ in the package) already lock telemetry, crash
# reports, Firefox Account, studies and messaging, enable strict tracking
# protection and RFP, and it ships uBlock Origin itself.
# Checked against Firefox 162.0.1 and LibreWolf 162.0.1-1: every value read
# from the running browser's default branch (librewolf.cfg and policies.json
# included), with Marionette's own test prefs off (remote.prefs.recommended).
#
# Dropped as default: fission.autostart, full-screen transitions on Linux,
# webgl.disabled = false, every JIT / WebAssembly pref set to true,
# javascript.options.jit_trustedprincipals = false (unset means false).
# Dropped as dead - no default in the browser and no Firefox code names them
# (not in libxul.so nor omni.ja): services.sync.enabled (Sync follows the
# account: identity.fxaccounts.enabled), extensions.allowPrivateBrowsingByDefault
# (per-extension permission since Firefox 67), javascript.options.asmjs,
# toolkit.crashreporter.infoURL, security.ssl.errorReporting.automatic,
# browser.tabs.crashReporting.email{,Me}, extensions.pocket.* (Pocket shut down
# July 2025), dom.ipc.plugins.* (NPAPI removed in Firefox 85),
# network.http.pipelining* (removed with HTTP/1 pipelining), network.dns.ecg,
# network.allow-experiments, toolkit.telemetry.hybridContent.enabled.
browser:
{ pkgs, lib, molni, variables, ... }:
let
  librewolf = browser == "librewolf";
  firefox = !librewolf;
  addons = pkgs.nur.repos.rycee.firefox-addons;

  # Both profiles.
  common = {
    "extensions.autoDisableScopes" = 0; # enable the extensions installed below (default 15)
    "browser.uidensity" = 1; # compact
    "full-screen-api.warning.timeout" = 0;
    "privacy.donottrackheader.enabled" = true;
    "nglayout.initialpaint.delay" = 0; # paint at once (default 5 ms)
  }
  # Linux already defaults to "0 0"; macOS animates (200 ms).
  // lib.optionalAttrs molni.isDarwin {
    "full-screen-api.transition-duration.enter" = "0 0";
    "full-screen-api.transition-duration.leave" = "0 0";
  }
  # Firefox Account + Sync: on by default in Firefox, off in LibreWolf.
  // lib.optionalAttrs librewolf {
    "identity.fxaccounts.enabled" = true;
  }
  # LibreWolf locks all of these already.
  // lib.optionalAttrs firefox {
    "privacy.trackingprotection.enabled" = true; # LibreWolf: strict category

    # Telemetry
    "toolkit.telemetry.archive.enabled" = false;
    "toolkit.telemetry.bhrPing.enabled" = false;
    "toolkit.telemetry.cachedClientID" = "";
    "toolkit.telemetry.firstShutdownPing.enabled" = false;
    "toolkit.telemetry.newProfilePing.enabled" = false;
    "toolkit.telemetry.previousBuildID" = "";
    "toolkit.telemetry.reportingpolicy.firstRun" = false;
    "toolkit.telemetry.server" = "";
    "toolkit.telemetry.server_owner" = "";
    "toolkit.telemetry.shutdownPingSender.enabled" = false;
    "toolkit.telemetry.unified" = false;
    "toolkit.telemetry.updatePing.enabled" = false;

    # Data reporting
    "datareporting.healthreport.infoURL" = "";
    "datareporting.healthreport.uploadEnabled" = false;
    "datareporting.policy.dataSubmissionEnabled" = false;
    "datareporting.policy.firstRunURL" = "";

    # Crash reporting
    "browser.tabs.crashReporting.sendReport" = false;
    "breakpad.reportURL" = "";
  };

  # PROFILE 1: PRIVACY - no JavaScript JIT, no WebGL. WebAssembly stays at
  # Gecko's defaults (javascript.options.wasm plus both compilers, Baseline
  # for instant start and Ion for speed): the Bitwarden extension needs it,
  # and every WebAssembly speed feature (relaxed SIMD, lazy tiering, threads)
  # is already on by default.
  privacy = {
    # JavaScript: interpreter only
    "javascript.options.blinterp" = false;
    "javascript.options.baselinejit" = false;
    "javascript.options.ion" = false;

    # WebAssembly off for the browser's own code only (not sites or extensions)
    "javascript.options.wasm_trustedprincipals" = false;
  }
  // lib.optionalAttrs firefox {
    "privacy.resistFingerprinting" = true; # LibreWolf default
    # LibreWolf sets webgl.disabled = false with pref() in librewolf.cfg, which
    # overrides user.js on every start: there its per-site WebGL prompt is the
    # guard instead.
    "webgl.disabled" = true;
  };

  # PROFILE 2: PROJECTS - JIT, WebAssembly and WebGL are Gecko defaults; only
  # what LibreWolf turns off is turned back on here, plus WebGPU.
  projects = {
    "dom.webgpu.enabled" = true; # wgpu (off by default on Linux and in LibreWolf)
    "javascript.options.wasm_trustedprincipals" = false;
  }
  // lib.optionalAttrs librewolf {
    "privacy.resistFingerprinting" = false;
    "librewolf.webgl.prompt" = false; # no "allow WebGL?" on every page
  };

  # Policies: LibreWolf's own policies.json sets exactly these already.
  policies = lib.optionalAttrs firefox {
    DisableFirefoxStudies = true;
    DontCheckDefaultBrowser = true;
    UserMessaging = {
      ExtensionRecommendations = false;
      FeatureRecommendations = false;
      UrlbarInterventions = false;
      SkipOnboarding = true;
      MoreFromMozilla = false;
      WhatsNew = false;
    };
  };

  # MIME types the default browser opens.
  mimeTypes = [
    "text/html"
    "x-scheme-handler/http"
    "x-scheme-handler/https"
    "x-scheme-handler/about"
    "x-scheme-handler/unknown"
  ];

  # LibreWolf ships uBlock Origin (policies.json).
  ublock = lib.optional firefox addons.ublock-origin;

  label = if librewolf then "LibreWolf" else "Firefox";
in
{
  # Default handler only when this is THE default browser (distro.nix `browser`);
  # installing both is fine, the other one just stays a normal app.
  xdg.mimeApps = lib.mkIf (molni.isLinux && variables.browser == browser) {
    enable = true;
    defaultApplications = lib.genAttrs mimeTypes (_: "${browser}.desktop");
  };

  # Launcher straight into Projects: the plain icon always opens Privacy (the
  # default profile), where WebAssembly sites such as chess engines cannot run.
  xdg.desktopEntries = lib.mkIf molni.isLinux {
    "${browser}-projects" = {
      name = "${label} (Projects)";
      genericName = "Web Browser";
      exec = "${browser} -P Projects %U";
      icon = browser;
      categories = [ "Network" "WebBrowser" ];
    };
  };

  # Pywalfox
  home.packages = [ pkgs.pywalfox-native ];

  programs.${browser} = {
    enable = true;
    package = if molni.useNix browser then pkgs.${browser} else null;
    nativeMessagingHosts = [ pkgs.pywalfox-native ];
    inherit policies;

    profiles = {
      privacy = {
        id = 0;
        name = "Privacy";
        settings = common // privacy;
        extensions.packages = ublock ++ (with addons; [
          # Privacy
          canvasblocker
          privacy-badger
          smart-referer

          # Performance
          onetab

          # Style
          nighttab
          # darkreader
        ]);
      };

      projects = {
        id = 1;
        name = "Projects";
        settings = common // projects;
        # No CanvasBlocker: it fakes canvas/WebGL readback (readPixels,
        # toDataURL), which breaks WebGL and wgpu pages this profile is for.
        extensions.packages = ublock ++ (with addons; [
          privacy-badger
          smart-referer
        ]);
      };
    };
  };
}
