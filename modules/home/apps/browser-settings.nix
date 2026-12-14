# browser-settings.nix - about:config prefs shared by firefox.nix and
# librewolf.nix (a plain attrset, not a module): one place to edit both.
#
# Dropped as dead prefs (nothing reads them any more): Pocket (service shut
# down in July 2025), Flash/NPAPI plugin crash reporting (plugins removed in
# Firefox 85), network.allow-experiments, toolkit.telemetry.hybridContent,
# fission.autostart (on by default since Firefox 94).
{
  common = {
    # Firefox Account & Sync
    "identity.fxaccounts.enabled" = false;
    "services.sync.enabled" = false;

    # Extensions
    "extensions.allowPrivateBrowsingByDefault" = true;
    "extensions.autoDisableScopes" = 0;

    # UI
    "browser.uidensity" = 1;

    # Fullscreen
    "full-screen-api.transition-duration.enter" = "0";
    "full-screen-api.transition-duration.leave" = "0";
    "full-screen-api.warning.timeout" = 0;

    # Tracking protection
    "privacy.trackingprotection.enabled" = true;
    "privacy.donottrackheader.enabled" = true;

    # Telemetry
    "toolkit.telemetry.archive.enabled" = false;
    "toolkit.telemetry.bhrPing.enabled" = false;
    "toolkit.telemetry.cachedClientID" = "";
    "toolkit.telemetry.firstShutdownPing.enabled" = false;
    "toolkit.telemetry.newProfilePing.enabled" = false;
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
    "security.ssl.errorReporting.automatic" = false;
    "toolkit.crashreporter.infoURL" = "";
  };

  # PROFILE 1: PRIVACY
  privacy = {
    # Fingerprinting protection
    "privacy.resistFingerprinting" = true;

    # WebGL
    "webgl.disabled" = true;

    # JavaScript JIT
    "javascript.options.baselinejit" = false;
    "javascript.options.ion" = false;
    "javascript.options.jit_trustedprincipals" = false;

    # WebAssembly
    "javascript.options.wasm_trustedprincipals" = false;
    "javascript.options.wasm_baselinejit" = false;
    "javascript.options.wasm_optimizingjit" = false;

    # asm.js
    "javascript.options.asmjs" = false;
    "javascript.options.blinterp" = false;
  };

  # PROFILE 2: PROJECTS
  projects = {
    # Relax fingerprinting protection for compatibility
    "privacy.resistFingerprinting" = false;

    # WebGL
    "webgl.disabled" = false;

    # WebGPU
    "dom.webgpu.enabled" = true;

    # JavaScript JIT
    "javascript.options.baselinejit" = true;
    "javascript.options.ion" = true;
    "javascript.options.jit_trustedprincipals" = false;

    # WebAssembly
    "javascript.options.wasm_trustedprincipals" = false;
    "javascript.options.wasm_baselinejit" = true;
    "javascript.options.wasm_optimizingjit" = true;

    # asm.js
    "javascript.options.asmjs" = true;
    "javascript.options.blinterp" = true;
  };

  # Policies both browsers get.
  policies = {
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
}
