{ pkgs, variables, ... }: {
  # ly starts every session, its "shell" one too, through the NixOS session
  # wrapper. With logToJournal (default on) that wrapper sends the session's
  # output to the journal, so the shell runs but prints nothing: only a
  # blinking cursor. Compositor logs are kept anyway: niri-session runs niri as
  # a systemd user service (journal), Hyprland writes its own hyprland.log.
  services.displayManager.logToJournal = false;

  services.displayManager.ly = {
    enable = true;

    settings = {
      # 1. Design
      border_fg = "0x80FFFFFF";
      hide_borders = false;

      margin_box_h = 1;
      margin_box_v = 0;
      input_len = 25;

      # animation = "dur_file";
      animation = "matrix";

      # 1.3.2. DOOM (fire)
      doom_fire_spread = 2;
      doom_top_color = "0x009F2707";
      doom_middle_color = "0x00C78F17";
      doom_bottom_color = "0x00FFFFFF";
      doom_fire_height = 5;

      # 1.3.3. Game of life
      gameoflife_entropy_interval = 0;
      gameoflife_fg = "0x0000FF00";
      gameoflife_frame_delay = 1;
      gameoflife_initial_density = "0.4";

      # 1.3.4. Color mix
      colormix_col1 = "0x003b3b3b";
      colormix_col2 = "0x00222222";
      colormix_col3 = "0x00808080";

      # 1.3.5. Custom .dur file
      dur_file_path = "${variables.lshared}/images/blackhole.dur";

      # 1.4. Elements.
      corner_top_left = "version,tty";
      # corner_top_right = null;
      corner_bottom_left = null;
      corner_bottom_right = null;

      # 2. Password
      asterisk = "0x2022";
      auth_fails = 10;
      clear_password = false;

      # 3. Information

      # Might be irritating.
      # battery_id = "BAT0";

      bigclock = "en";
      bigclock_seconds = true;
      clock = "%A, %B %-d";

      box_title = "MOLNIX OS";
      initial_info_text = "Follow the white rabbit.";

      # 4. Functionality
      default_input = "password";
      hide_key_hints = true;

      brightness_down_cmd = "sh ${variables.lshared}/scripts/brightness.sh -10%";
      brightness_down_key = "F5";
      brightness_up_cmd = "sh ${variables.lshared}/scripts/brightness.sh +10%";
      brightness_up_key = "F6";

      hibernate_key = "F3";
      # Plain suspend: hibernate/hybrid-sleep need resume= on the kernel
      # cmdline, which this config does not set.
      hibernate_cmd = "systemctl suspend";
      sleep_key = "F4";
      sleep_cmd = "systemctl sleep";
      inactivity_cmd = "systemctl sleep";
      inactivity_delay = 120;

      # 5. Misc (system).
      # null = syslog, which overflows ly 1.5's 1024-byte message buffer (NoSpaceLeft).
      # /dev/null discards logs entirely.
      ly_log = "/dev/null";
      session_log = null;
    };
  };
}