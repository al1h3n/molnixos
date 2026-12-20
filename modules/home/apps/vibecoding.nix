{ lib, pkgs, config, molni, ... }:
let
  # Agents the skills are linked into. At least two are required: the `skills` CLI
  # only picks symlink mode - and so only writes canonical
  # ~/.agents/skills store - when targets resolve to more than one skills
  # directory. With claude-code alone it switches to copy mode straight into
  # ~/.claude/skills and never populates store, which is only place
  # opencode reads from. Antigravity reads its linked skills from
  # ~/.gemini/antigravity/skills.
  agents = [ "claude-code" "opencode" ]; # antigravity still points to old IDE so run:
  # home.file.".gemini/config/skills".source =
  # config.lib.file.mkOutOfStoreSymlink
  #   "${config.home.homeDirectory}/.agents/skills";

  # npm package name; bunx caches the CLI between sync runs.
  skillsCli = "skills";

  # Canonical on-disk store the `skills` CLI writes to. ~/.claude/skills is
  # symlinks into this, and opencode auto-loads it directly.
  # Kept unquoted here and quoted at each use site.
  skillsStore = ''$HOME/.agents/skills'';

  # Every entry names its skills explicitly, as `skill` or `skills`, either a
  # bare string or list.
  skillNames = entry:
    let names = entry.skills or entry.skill; in
    if builtins.isList names then names else [ names ];

  skills = [
    # Discovery & Meta
    { repo = "vercel-labs/skills"; skill = "find-skills"; }

    # NixOS & Systems
    { repo = "lihaoze123/my-claude-code"; skill = "nixos-best-practices"; }
    { repo = "apollographql/skills"; skill = "rust-best-practices"; }

    # Web & Full-Stack Best Practices
    { repo = "vercel-labs/agent-skills"; skill = "vercel-react-best-practices"; }
    { repo = "https://github.com/anthropics/skills/tree/main/skills/frontend-design"; skill = "frontend-design"; }
    { repo = "addyosmani/web-quality-skills"; skill = "best-practices"; }
    { repo = "addyosmani/agent-skills"; skill = "ci-cd-and-automation"; }
    # Direct paths for skills outside CLI's default discovery depth.
    { repo = "https://github.com/jwynia/agent-skills/tree/main/skills/tech/development/tooling/electron-best-practices"; skill = "electron-best-practices"; }
    # `partme-ai/full-stack-skills` no longer ships a SKILL.md. The skills
    # moved to dedicated repos under the `full-stack-skills` org.
    { repo = "full-stack-skills/electron-skills"; skill = "electron"; }
    { repo = "full-stack-skills/tauri-skills"; skill = "tauri"; }

    # Matt Pocock Skills (multi-skill bundle)
    {
      repo = "mattpocock/skills";
      skills = [
        "ask-matt"
        "diagnosing-bugs"
        # Shared implementations used by wrapper skills below.
        "grilling"
        "domain-modeling"
        "codebase-design"
        "grill-me"
        "grill-with-docs"
        "improve-codebase-architecture"
      ];
    }

    # Code Quality, Auditing & Review
    { repo = "https://github.com/cursor/plugins/tree/main/cursor-team-kit/skills/thermo-nuclear-code-quality-review"; skill = "thermo-nuclear-code-quality-review"; }
    { repo = "shadcn/improve"; skill = "improve"; }

    # Roblox
    { repo = "sentinelcore/roblox-skills"; skill = "roblox-animations"; }
    { repo = "tabooharmony/roblox-brain"; skill = "roblox-npc-ai"; }

    # Personas & Agent Modes
    { repo = "juliusbrussee/caveman"; skill = "caveman"; }
    # `godmode` lives under `optional-skills/`, which the CLI does not
    # auto-scan, so it needs tree URL pointing straight at skill dir.
    { repo = "https://github.com/NousResearch/hermes-agent/tree/main/optional-skills/security/godmode"; skill = "godmode"; }
    { repo = "dietrichgebert/ponytail"; skill = "ponytail"; }
    { repo = "ayghri/i-have-adhd"; skill = "i-have-adhd"; }

    # Repos / Tools / MCP
    { repo = "https://uizze.com"; skills = [ "anti-ui-slop" "ui-design" "ui-radar" ]; }
    { repo = "edm115/skills"; skill = "rtk"; }
    { repo = "github/awesome-copilot"; skill = "codebase-memory-mcp"; }

    # Obsidian
    { repo = "al1h3n/obsidian-skills"; skills = [ "daily-brief" "analyze-connections" ]; }
    { repo = "al1h3n/apple-skills"; skills = [ "liquid-glass" "ios" "apple-ui" ]; }
  ];

  allSkillNames = lib.concatMap skillNames skills;

  addCmd = repo: skillList:
    "bunx --bun ${skillsCli} add ${lib.escapeShellArg repo}"
    + lib.concatMapStrings (s: " --skill ${lib.escapeShellArg s}") skillList
    + " --global"
    + lib.concatMapStrings (a: " --agent ${lib.escapeShellArg a}") agents
    + " --yes";

  # One shell block per manifest entry. Each block is no-op once its
  # skills exist on disk, so retry after partial failure only touches
  # what is still missing and a steady-state run spawns no `bunx` at all.
  # Any failure sets `failed=1`.
  installSkill = entry: ''
    if ! { ${lib.concatMapStringsSep " && " (s: ''test -d "${skillsStore}/${s}"'') (skillNames entry)}; }; then
      echo "agent-skills: installing ${entry.repo} (${lib.concatStringsSep ", " (skillNames entry)})"
      ${addCmd entry.repo (skillNames entry)} || { echo "agent-skills: FAILED ${entry.repo}" >&2; failed=1; }
    fi
  '';

  syncScript = pkgs.writeShellApplication {
    name = "agent-skills-sync";
    runtimeInputs = [ pkgs.bun pkgs.git pkgs.coreutils pkgs.findutils ];
    text = ''
      # Background job: a missing or private repo must fail, not pop up a login dialog.
      export GIT_TERMINAL_PROMPT=0
      unset SSH_ASKPASS GIT_ASKPASS
      failed=0

      # Dropping entry from manifest has to uninstall it,
      # otherwise manifest can only ever grow.
      keep=(${lib.concatStringsSep " " (map lib.escapeShellArg allSkillNames)})
      for dir in "${skillsStore}"/*/; do
        [ -d "$dir" ] || continue
        name=$(basename "$dir")
        if [[ " ''${keep[*]} " != *" $name "* ]]; then
          echo "agent-skills: removing $name (no longer in manifest)"
          rm -rf "$dir"
        fi
      done
      # Sweep agent links removals above left dangling.
      find "$HOME/.claude/skills" -maxdepth 1 -xtype l -delete 2>/dev/null || true

      ${lib.concatMapStringsSep "\n" installSkill skills}

      if [ "$failed" -eq 0 ]; then
        echo "agent-skills: sync complete"
      else
        echo "agent-skills: some installs failed, will retry" >&2
        exit 1
      fi
    '';
  };
  # Defaults for ~/.claude/settings.json. Seeds only: keys Claude already wrote
  # win, and permission allow-lists are unioned, so runtime changes survive.
  claudeDefaults = pkgs.writeText "claude-settings-defaults.json" (builtins.toJSON {
    theme = "dark";
    permissions = {
      defaultMode = "acceptEdits";
      allow = [
        "Bash(git diff:*)"
        "Bash(git status:*)"
        "Edit"
      ];
    };
  });
in {
  # Off activation / boot critical path: oneshot fired 2 min after
  # login and retried hourly. Gated by manifest hash, so steady-state
  # runs are instant no-op with no network access. failed run (no
  # network yet, transient clone error) leaves hash unwritten and is
  # retried on next hourly tick.
  systemd.user.services.agent-skills-sync = lib.mkIf molni.hasSystemd {
    Unit.Description = "Sync agent skills from the vibecoding manifest";
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe syncScript;
    };
  };
  systemd.user.timers.agent-skills-sync = lib.mkIf molni.hasSystemd {
    Unit.Description = "Sync agent skills from the vibecoding manifest";
    Timer = {
      OnStartupSec = "2min";
      OnUnitInactiveSec = "1h";
    };
    Install.WantedBy = [ "timers.target" ];
  };

  programs = {
    # zed-editor.enable = true;
    opencode = {
      enable = true;
      # web.enable = true; # just use 'opencode web' instead.
      settings = {
        permission = {
          "*" = "allow";
        };
        # opencode.json key is `plugin` (HM has no `plugins` option); npm name, fetched by opencode.
        plugin = [ "opencode-claude-auth@latest" ];
      };
    };
    # No `settings` here on purpose: HM would symlink ~/.claude/settings.json
    # into the read-only store (EROFS), so /model, /config, etc. cannot save.
    # Defaults are merged into a real writable file by the activation below.
    claude-code.enable = true;
  };

  # After linkGeneration so any stale store symlink is already gone.
  home.activation.claudeSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    f="$HOME/.claude/settings.json"
    run mkdir -p "$HOME/.claude"
    # Old generations left a read-only store symlink: replace with a real copy.
    if [ -L "$f" ]; then
      run cp --remove-destination "$(readlink -f "$f")" "$f"
      run chmod u+w "$f"
    fi
    [ -f "$f" ] || echo '{}' > "$f"
    tmp=$(mktemp)
    if ${pkgs.jq}/bin/jq -s '
         .[0] as $def | .[1] as $cur
         | ($def * $cur)
         | .permissions.allow = ((($def.permissions.allow // []) + ($cur.permissions.allow // [])) | unique)
       ' ${claudeDefaults} "$f" > "$tmp"; then
      run install -m 600 "$tmp" "$f"
    fi
    rm -f "$tmp"
  '';

  home = {
    file.".gemini/config/skills" = {
      source = config.lib.file.mkOutOfStoreSymlink
        "${config.home.homeDirectory}/.agents/skills";
      recursive = false;
    };

    packages = with pkgs; [
      # Skills related
      rtk
      # Also on PATH so macOS can run it by hand (no systemd timer there).
      syncScript

      # Pairs Claude Code and Codex sessions cleanly together
      happy-coder
    ] ++ lib.optionals molni.isLinux [
      # Standalone Antigravity 2 app (Google ships it as "antigravity-hub"),
      # not antigravity-ide or antigravity-cli. From nixpkgs now; the
      # antigravity-nix flake was one release ahead but is one more input.
      antigravity-hub
    ];
  };
}
