{
  flake.modules.homeManager.noctalia-panel = {
    programs.noctalia.settings = {
      accessibility = {
        font_scale = 1.0;
        high_contrast = false;
        ui_scale = 1.0;
      };

      audio = {
        colorize_icons = false;
        enable_notification_sounds = true;
        enable_overdrive = false;
        enable_power_sounds = true;
        enable_screenshot_sounds = true;
        enable_sounds = true;
        enable_volume_sounds = true;
        sound_theme = "freedesktop";
        sound_volume = 0.5;
        spectrum_frame_rate = 144;
      };

      backdrop = {
        blur_intensity = 0.5;
        enabled = true;
        tint_intensity = 0.30000001192092896;
      };

      bar = {
        default = {
          auto_hide = false;
          auto_hide_delay_ms = 0;
          auto_hide_reserve_space = false;
          background_opacity = 1.0;
          border = "outline_variant";
          border_width = 0.0;
          capsule = true;
          capsule_border_width = 1.0;
          capsule_fill = "surface_container";

          capsule_group = [
            {
              accordion = false;
              accordion_direction = "end";
              border_width = 1.0;
              enabled = true;
              fill = "surface_container";
              id = "ai_usage";

              members = [
                "codex_icon"
                "ai_usage_codex"
                "claude_icon"
                "ai_usage_claude"
              ];

              opacity = 1.0;
              padding = 8.0;
              radius = 8.0;
            }
            {
              accordion = false;
              accordion_direction = "end";
              border_width = 1.0;
              enabled = true;
              fill = "surface_container";
              id = "g1";

              members = [
                "network"
                "bluetooth"
                "volume"
                "battery"
              ];

              opacity = 1.0;
              padding = 8.0;
              radius = 8.0;
            }
            {
              accordion = false;
              accordion_direction = "end";
              border_width = 1.0;
              enabled = true;
              fill = "surface_container";
              id = "g2";

              members = [
                "clock"
                "date"
              ];

              opacity = 1.0;
              padding = 8.0;
              radius = 8.0;
            }
            {
              accordion = false;
              accordion_direction = "end";
              border_width = 1.0;
              enabled = true;
              fill = "surface_container";
              id = "g3";

              members = [
                "cpu"
                "sysmon"
                "ram"
              ];

              opacity = 1.0;
              padding = 8.0;
              radius = 8.0;
            }
            {
              accordion = false;
              accordion_direction = "end";
              border_width = 1.0;
              enabled = true;
              fill = "surface_container";
              id = "g4";

              members = [
                "privacy"
                "cast_window"
              ];

              opacity = 1.0;
              padding = 8.0;
              radius = 8.0;
            }
          ];

          capsule_opacity = 1.0;
          capsule_padding = 8.0;
          capsule_radius = 8.0;
          capsule_thickness = 0.7599999904632568;

          center = [
            "audio_visualizer"
            "group:g2"
            "weather"
          ];

          compositor_blur = true;
          concave_edge_corners = true;
          contact_shadow = false;
          dead_zone.click_through = false;
          enabled = true;

          end = [
            "todo"
            "clipboard"
            "brightness"
            "notifications"
            "caffeine"
            "group:ai_usage"
            "group:g1"
            "session"
          ];

          font_scale = 1.0;
          font_weight = 500;
          hover_highlight = true;
          layer = "top";
          margin_edge = 0;
          margin_ends = 0;
          margin_opposite_edge = 0;
          padding = 14;
          panel_overlap = 1;
          position = "left";
          radius = 12;
          radius_bottom_left = 12;
          radius_bottom_right = 12;
          radius_top_left = 12;
          radius_top_right = 12;
          reserve_space = true;
          scale = 1.0;
          shadow = true;
          show_on_workspace_switch = true;
          show_tooltip = true;
          smart_auto_hide = false;

          start = [
            "help"
            "workspaces"
            "group:g4"
            "group:g3"
            "hue"
          ];

          thickness = 44;
          widget_spacing = 8;
        };

        order = [
          "default"
        ];
      };

      battery = {
        device = {
          "/org/freedesktop/UPower/devices/battery_hidpp_battery_0".warning_threshold = 5;
          "/org/freedesktop/UPower/devices/mouse_hidpp_battery_0".warning_threshold = 5;
        };

        warning_threshold = 10;
      };

      bluetooth = {
        connect_when_enabled = true;
        connection_notifications = true;
      };

      brightness = {
        enable_ddcutil = false;
        enable_scheduled_brightness = false;
        ignore_mmids = [];
        minimum_brightness = 0.0;
        scheduled_day_brightness = 1.0;
        scheduled_night_brightness = 0.5;
        sync_all_monitors = true;
      };

      calendar = {
        account = {
          calendars = {
            calendars = [];
            client_cert_file = "";
            client_key_file = "";
            color = "primary";
            credential_source = "secret-service";
            name = "Vdir Calendars";
            password_file = "";
            path = "/home/derethil/.local/share/calendars";
            provider = "";
            server_url = "";
            type = "vdir";
            username = "";
          };

          icloud = {
            calendars = [];
            client_cert_file = "";
            client_key_file = "";
            color = "secondary";
            credential_source = "secret-service";
            name = "iCloud";
            password_file = "";
            path = "";
            provider = "icloud";
            server_url = "";
            type = "caldav";
            username = "madisonglenn@pm.me";
          };
        };

        dedupe_events = false;
        dedupe_ignore_patterns = [];
        enabled = true;
        event_date_format = "%A %e %B";
        event_time_format = "{:%I:%M %p}";
        refresh_minutes = 15;

        reminders = {
          all_day_digest_time = "09:00";
          default_lead_minutes = 5;
          enabled = true;
          use_event_reminders = false;
        };
      };

      control_center = {
        calendar = {
          hide_past_events = false;
          past_events_threshold_minutes = 30;
          show_events_card = true;
          show_events_location = false;
          show_week_numbers = false;
        };

        hidden_tabs = [];
        media.show_visualizer = true;

        shortcuts = [
          {
            type = "wifi";
          }
          {
            type = "derethil/hue-manager:hue-toggle";
          }
          {
            type = "bluetooth";
          }
          {
            type = "caffeine";
          }
          {
            type = "nightlight";
          }
          {
            type = "notification";
          }
        ];

        show_avatar_border = true;
        show_session_button = true;
        show_shortcut_labels = true;
        sidebar = "full";
        sidebar_section = "full";
        width = 700;
      };

      desktop_widgets = {
        enabled = true;

        grid = {
          cell_size = 16;
          major_interval = 4;
          visible = true;
        };

        schema_version = 2;
      };

      dock = {
        active_monitor_only = false;
        active_opacity = 1.0;
        active_scale = 1.0;
        auto_hide = false;
        auto_hide_reveal_delay_ms = 0;
        background_opacity = 0.8799999952316284;
        border = "outline_variant";
        border_width = 0.0;
        colorize_icons = false;
        compositor_blur = true;
        concave_edge_corners = true;
        cross_axis_padding = 8;
        enabled = true;
        icon_saturation = 1.0;
        icon_shadow = false;
        icon_size = 48;
        inactive_opacity = 0.8500000238418579;
        inactive_scale = 0.8500000238418579;
        item_spacing = 6;
        launcher_custom_image = "";
        launcher_custom_image_colorize = false;
        launcher_icon = "grid-dots";
        launcher_position = "start";
        layer = "overlay";
        magnification = true;
        magnification_scale = 1.2999999523162842;
        main_axis_padding = 16;
        margin_edge = 0;
        margin_ends = 0;

        pinned = [
          "footclient"
          "firefox"
          "codex-desktop"
          "vesktop"
          "Mattermost.Desktop"
          "bruno"
          "md.obsidian.Obsidian"
          "steam"
          "org.prismlauncher.PrismLauncher"
          "steam_app_3316541660"
          "com.stremio.Stremio"
          "spotify"
        ];

        position = "bottom";
        radius = 16;
        radius_bottom_left = 16;
        radius_bottom_right = 16;
        radius_top_left = 16;
        radius_top_right = 16;
        reserve_space = false;
        shadow = true;
        show_dots = true;
        show_instance_count = true;
        show_running = true;
        smart_auto_hide = true;
      };

      hooks = {
        battery_charging = [];
        battery_discharging = [];
        battery_percentage_changed = [];
        battery_plugged = [];
        bluetooth_disabled = [];
        bluetooth_enabled = [];

        colors_changed = [
          "noctalia msg plugin derethil/hue-manager:bridge all sync-accent"
        ];

        logging_out = [];
        power_profile_changed = [];
        rebooting = [];
        session_locked = [];
        session_unlocked = [];
        shutting_down = [];
        started = [];
        theme_mode_changed = [];
        wallpaper_changed = [];
        wifi_disabled = [];
        wifi_enabled = [];
      };

      hot_corners = {
        bottom_left = {
          action = "none";
          command = "";
        };

        bottom_right = {
          action = "none";
          command = "";
        };

        delay_ms = 0;
        enabled = false;

        top_left = {
          action = "none";
          command = "";
        };

        top_right = {
          action = "none";
          command = "";
        };
      };

      idle = {
        behavior = {
          lock = {
            action = "lock";
            command = "";
            enabled = true;
            locked_timeout = 0.0;
            resume_command = "";
            timeout = 600.0;
          };

          lock-and-suspend = {
            action = "lock_and_suspend";
            command = "";
            enabled = true;
            locked_timeout = 0.0;
            resume_command = "";
            timeout = 900.0;
          };

          screen-off = {
            action = "screen_off";
            command = "";
            enabled = true;
            locked_timeout = 0.0;
            resume_command = "";
            timeout = 660.0;
          };
        };

        behavior_order = [
          "lock"
          "screen-off"
          "lock-and-suspend"
        ];

        pre_action_fade_seconds = 2.0;
      };

      keybinds = {
        cancel = [
          "Escape"
        ];

        category_next = [
          "Ctrl+Tab"
        ];

        category_previous = [
          "Ctrl+Shift+ISO_Left_Tab"
        ];

        copy = [
          "Ctrl+c"
        ];

        delete = [
          "Delete"
        ];

        down = [
          "Down"
          "Ctrl+n"
        ];

        left = [
          "Left"
        ];

        right = [
          "Right"
        ];

        save = [
          "Ctrl+s"
        ];

        select_all = [
          "Ctrl+a"
        ];

        tab_next = [
          "Tab"
        ];

        tab_previous = [
          "Shift+ISO_Left_Tab"
        ];

        up = [
          "Up"
          "Ctrl+p"
        ];

        validate = [
          "Return"
          "KP_Enter"
          "space"
          "Ctrl+y"
        ];
      };

      location = {
        address = "";
        auto_locate = true;
        custom_schedule = false;
        sunrise = "";
        sunset = "";
      };

      lockscreen = {
        allow_empty_password = false;
        blur_intensity = 0.5999999642372131;
        blurred_desktop = true;
        dnd = false;
        edge_smoothness = 0.30000001192092896;
        enabled = true;
        fingerprint = true;
        grace_period_seconds = 0;
        lock_before_suspend = true;
        monitors = [];
        tint_color = "surface";
        tint_intensity = 0.3999999761581421;

        transition = [
          "fade"
        ];

        transition_duration = 500.0;
        wallpaper = "";
      };

      lockscreen_widgets = {
        enabled = true;

        grid = {
          cell_size = 16;
          major_interval = 4;
          visible = true;
        };

        schema_version = 2;

        widget = {
          "lockscreen-login-box@DP-2" = {
            box_height = 196.0;
            box_width = 810.0;
            cx = 1720.0;
            cy = 1258.0;
            enabled = true;
            output = "DP-2";
            placement_height = 1440.0;
            placement_width = 3440.0;
            rotation = 0.0;

            settings = {
              background_color = "surface_container";
              background_opacity = 0.88;
              background_radius = 12;
              center_password_text = false;
              input_opacity = 1;
              input_radius = 6;
              layout = "regular";
              show_caps_lock = true;
              show_keyboard_layout = true;
              show_login_button = true;
              show_media = true;
              show_session_buttons = true;
              show_unlock_hint = true;
              show_weather = true;
            };

            type = "login_box";
          };

          lockscreen-widget-0000000000000003 = {
            box_height = 144.0;
            box_width = 832.0;
            cx = 1704.0;
            cy = 312.0;
            enabled = true;
            output = "DP-2";
            placement_height = 1440.0;
            placement_width = 3440.0;
            rotation = 0.0;

            settings = {
              background = false;
              font_family = "Inter Display Black";
              format = "{:%I:%M %p}";
              shadow = true;
            };

            type = "clock";
          };

          lockscreen-widget-0000000000000004 = {
            box_height = 144.0;
            box_width = 192.0;
            cx = 1411.0;
            cy = 576.0;
            enabled = true;
            output = "DP-2";
            placement_height = 1440.0;
            placement_width = 3440.0;
            rotation = 0.0;
            settings.background = true;
            type = "fancy_audio_visualizer";
          };

          lockscreen-widget-0000000000000007 = {
            box_height = 432.0;
            box_width = 624.0;
            cx = 1832.0;
            cy = 720.0;
            enabled = true;
            output = "DP-2";
            placement_height = 1440.0;
            placement_width = 3440.0;
            rotation = 0.0;

            settings = {
              background = true;
              show_events = true;
            };

            type = "calendar";
          };

          lockscreen-widget-0000000000000008 = {
            box_height = 272.0;
            box_width = 192.0;
            cx = 1411.0;
            cy = 800.0;
            enabled = true;
            output = "DP-2";
            placement_height = 1440.0;
            placement_width = 3440.0;
            rotation = 0.0;
            settings.layout = "vertical";
            type = "media_player";
          };

          lockscreen-widget-0000000000000009 = {
            box_height = 144.0;
            box_width = 192.0;
            cx = 1411.0;
            cy = 576.0;
            enabled = true;
            output = "DP-2";
            placement_height = 1440.0;
            placement_width = 3440.0;
            rotation = 0.0;

            settings = {
              background = true;
              color = "on_surface";

              command = ''
                noctalia msg caffeine-toggle &&
                  if systemd-inhibit --list --json=short | jq -e 'any(.[]; .who == "noctalia" and .what == "idle" and .why == "Caffeine" and .mode == "block")' >/dev/null; then
                    noctalia msg config-set lockscreen_widgets.widget.lockscreen-widget-0000000000000009.settings.glyph "'caffeine-on'" &&
                      noctalia msg config-set lockscreen_widgets.widget.lockscreen-widget-0000000000000009.settings.color "'primary'"
                  else
                    noctalia msg config-set lockscreen_widgets.widget.lockscreen-widget-0000000000000009.settings.glyph "'caffeine-off'" &&
                      noctalia msg config-set lockscreen_widgets.widget.lockscreen-widget-0000000000000009.settings.color "'on_surface'"
                  fi
              '';

              glyph = "caffeine-off";
              hover_background = "surface_container";
              label = "";
              variant = "default";
            };

            type = "button";
          };
        };

        widget_order = [
          "lockscreen-widget-0000000000000004"
          "lockscreen-login-box@DP-2"
          "lockscreen-widget-0000000000000003"
          "lockscreen-widget-0000000000000007"
          "lockscreen-widget-0000000000000008"
          "lockscreen-widget-0000000000000009"
        ];
      };

      nightlight = {
        enabled = false;
        force = false;
        temperature_day = 6500;
        temperature_night = 4000;
      };

      notification = {
        background_opacity = 0.9700000286102295;
        border = true;
        border_color = "outline_variant";
        border_width = 1.0;
        collapse_on_dismiss = true;
        colorize_icons = false;
        enable_daemon = true;
        follow_focused_output = false;
        group_by_app = true;
        history_retention_hours = 0;
        keep_dismissed_in_history = true;
        layer = "overlay";
        max_visible = 0;
        monitors = [];
        newest_on_edge = true;
        offset_x = 20;
        offset_y = 8;
        position = "top_center";
        scale = 1.0;
        show_actions = true;
        show_app_name = true;
        show_progress_bar = true;
        width = 360;
      };

      osd = {
        background_opacity = 0.9700000286102295;
        border = true;
        border_color = "outline_variant";
        border_width = 1.0;
        enabled = true;
        follow_focused_output = false;
        hide_delay_ms = 1400;

        kinds = {
          bluetooth = true;
          brightness = true;
          caffeine = true;
          custom = true;
          dnd = true;
          keyboard_backlight = true;
          keyboard_layout = true;
          lock_keys = true;
          media = true;
          media_volume = true;
          nightlight = true;
          power_profile = true;
          privacy = true;
          volume = true;
          volume_input = true;
          volume_output = true;
          wifi = true;
        };

        monitors = [];
        offset_x = 20;
        offset_y = 8;
        orientation = "horizontal";
        position = "bottom_center";
        position_vertical = "center_right";
        scale = 1.100000023841858;
      };

      shell = {
        animation = {
          enabled = true;
          speed = 1.25;
        };

        app_icon_source = "desktop";
        avatar_path = "";
        button_borders = true;
        card_borders = true;
        circular_avatar = true;
        clipboard_auto_paste = "auto";
        clipboard_confirm_clear_history = true;
        clipboard_enabled = true;
        clipboard_history_max_entries = 100;
        clipboard_image_action_command = "";
        clipboard_keep_from_closed_apps = true;
        corner_radius_scale = 1.0;
        date_format = "%A, %x";
        disable_mipmaps = false;
        external_ip_enabled = true;
        font_family = "Inter Medium";
        greeter_sync.auto_sync = true;
        input_borders = true;
        keyboard_layout = {};
        launch_apps_as_systemd_services = true;
        launch_apps_custom_command = "";

        launcher = {
          app_grid = false;
          auto_paste = "auto";
          categories = true;
          category_icons_only = false;
          colorize_icons = false;
          compact = true;
          default_view = "recent";
          dmenu = {};
          fetch_exchange_rates = true;
          ignore_mouse = false;
          layout = "full";

          panels.ignored = [
            "polkit"
            "setup-wizard"
            "test"
            "launcher"
          ];

          pinned = [
            "firefox"
          ];

          provider_prefix = "/";
          search_position = "bottom";
          show_app_actions = true;
          show_app_origin_indicator = true;
          show_icons = true;
          show_navigation_labels = true;
          show_session_button = true;
          show_settings_button = true;
          sort_by_usage = true;
          track_usage = true;
          width = 760;
        };

        mpris.blacklist = [];
        niri_overview_close_on_launch_enabled = false;
        niri_overview_type_to_launch_enabled = true;
        offline_mode = false;

        panel = {
          border_color = "outline_variant";
          border_width = 1.0;
          borders = true;
          clipboard_placement = "floating";
          clipboard_position = "center";
          control_center_placement = "attached";
          control_center_position = "auto";
          floating_layer = "overlay";
          floating_offset = 8;
          launcher_placement = "floating";
          launcher_position = "center";
          list_item_background = false;
          open_near_click_clipboard = false;
          open_near_click_control_center = true;
          open_near_click_launcher = false;
          open_near_click_session = true;
          open_near_click_wallpaper = false;
          polkit_placement = "floating";
          polkit_position = "center";
          session_placement = "attached";
          session_position = "center";
          shadow = true;
          transparency_mode = "solid";
          wallpaper_placement = "attached";
          wallpaper_position = "auto";
          wallpaper_show_names = true;
        };

        password_style = "random";
        polkit_agent = true;
        polkit_colorize_icons = false;
        popup_borders = true;
        popup_shadows = true;

        privacy = {
          cam_filter_regex = "";
          mic_filter_regex = "";
          screen_filter_regex = "";
        };

        readline_shortcuts = false;

        screen_corners = {
          enabled = true;
          size = 32;
        };

        screen_time_colorize_icons = false;
        screen_time_enabled = true;

        screenshot = {
          annotate = false;
          append_mode_suffix = true;
          confirm_region = true;
          copy_to_clipboard = true;
          directory = "/home/derethil/Pictures/screenshots";
          filename_pattern = "";
          format = "png";
          freeze_screen = true;
          pipe_command = "";
          pipe_to_command = true;
          quality = 90;
          region_border_width = 2.0;
          region_dim_opacity = 0.6499999761581421;
          region_modifier = "none";
          remember_last_region = false;
          save_to_file = false;
          show_cursor = true;
          show_region_dimensions = true;
          show_region_hint = true;
          skip_annotate_on_copy_save = false;
        };

        session = {
          actions = [
            {
              action = "lock";
              command = "";
              countdown_seconds = 0.0;
              enabled = true;
              glyph = "";
              label = "";
              lockscreen_shortcut = "";
              shortcut = "1";
              variant = "default";
            }
            {
              action = "logout";
              command = "";
              countdown_seconds = 0.0;
              enabled = true;
              glyph = "";
              label = "";
              lockscreen_shortcut = "";
              shortcut = "2";
              variant = "default";
            }
            {
              action = "lock_and_suspend";
              command = "";
              countdown_seconds = 0.0;
              enabled = true;
              glyph = "";
              label = "";
              lockscreen_shortcut = "";
              shortcut = "3";
              variant = "default";
            }
            {
              action = "command";
              command = "systemctl restart --user noctalia.service";
              countdown_seconds = 0.0;
              enabled = true;
              glyph = "noctalia";
              label = "Restart Noctalia";
              lockscreen_shortcut = "";
              shortcut = "4";
              variant = "default";
            }
            {
              action = "reboot";
              command = "";
              countdown_seconds = 1.0;
              enabled = true;
              glyph = "";
              label = "";
              lockscreen_shortcut = "";
              shortcut = "5";
              variant = "destructive";
            }
            {
              action = "shutdown";
              command = "";
              countdown_seconds = 1.0;
              enabled = true;
              glyph = "";
              label = "";
              lockscreen_shortcut = "";
              shortcut = "6";
              variant = "destructive";
            }
          ];

          grid = false;
          grid_columns = 2;
          power = {};
          show_shortcuts = true;
        };

        settings_expand_all_groups = true;
        settings_show_advanced = false;
        settings_window_translucent = false;
        setup_wizard_enabled = true;

        shadow = {
          alpha = 0.550000011920929;
          direction = "down";
        };

        shared_gl_context = true;
        show_close_buttons = true;
        show_location = true;
        telemetry_enabled = false;
        time_format = "{:%I:%M %p}";
        umbriel_audio_provider_enabled = false;
        umbriel_overview_close_on_launch_enabled = false;
        umbriel_overview_type_to_launch_enabled = false;

        window_switcher = {
          colorize_icons = false;
          current_workspace_only = false;
          mru = false;
          show_all_outputs = true;
          show_app_icon = true;
          show_caption = true;
          show_count = true;
          style = "carousel";
        };
      };

      storage = {
        key_file = "";
        key_source = "secret-service";
      };

      system.monitor = {
        cpu_freq_activity_threshold = 2.5;
        cpu_freq_critical_threshold = 4.5;
        cpu_poll_seconds = 2.0;
        cpu_temp_activity_threshold = 60.0;
        cpu_temp_critical_threshold = 85.0;
        cpu_temp_sensor_path = "";
        cpu_usage_activity_threshold = 50.0;
        cpu_usage_critical_threshold = 90.0;
        disk_free_activity_threshold = 80.0;
        disk_free_critical_threshold = 95.0;
        disk_free_pct_activity_threshold = 80.0;
        disk_free_pct_critical_threshold = 95.0;
        disk_poll_seconds = 10.0;
        disk_used_activity_threshold = 80.0;
        disk_used_critical_threshold = 95.0;
        disk_used_pct_activity_threshold = 80.0;
        disk_used_pct_critical_threshold = 95.0;
        enabled = true;
        gpu_poll_seconds = 5.0;
        gpu_temp_activity_threshold = 60.0;
        gpu_temp_critical_threshold = 85.0;
        gpu_usage_activity_threshold = 50.0;
        gpu_usage_critical_threshold = 95.0;
        gpu_vram_activity_threshold = 50.0;
        gpu_vram_critical_threshold = 90.0;
        memory_poll_seconds = 2.0;
        net_rx_activity_threshold = 1.0;
        net_rx_critical_threshold = 50.0;
        net_tx_activity_threshold = 1.0;
        net_tx_critical_threshold = 50.0;
        network_poll_seconds = 3.0;
        ram_pct_activity_threshold = 60.0;
        ram_pct_critical_threshold = 90.0;
        swap_pct_activity_threshold = 20.0;
        swap_pct_critical_threshold = 80.0;
      };

      theme = {
        builtin = "Kanagawa";
        community_palette = "Kanagawa Dragon";
        custom_palette = "";
        mode = "dark";
        pure_black_dark = false;
        shell_mode = "follow";
        source = "community";
        sync_color_scheme = true;

        templates = {
          builtin_ids = [];
          community_ids = [];
          enable_builtin_templates = false;
          enable_community_templates = true;
        };

        terminal_colors = "palette";
        wallpaper_scheme = "m3-content";
      };

      wallpaper = {
        automation = {
          enabled = false;
          interval_seconds = 1800;
          order = "random";
          pause_on_fullscreen = false;
          recursive = false;
        };

        default.path = "/home/derethil/Pictures/wallpapers/fuji-bird.jpeg";
        directory = "/home/derethil/Pictures/wallpapers";
        directory_dark = "";
        directory_light = "";
        edge_smoothness = 0.30000001192092896;
        enabled = true;
        fill_color = "";
        fill_mode = "crop";
        last.path = "/home/derethil/Pictures/wallpapers/fuji-bird.jpeg";
        monitors.DP-2.path = "/home/derethil/Pictures/wallpapers/fuji-bird.jpeg";
        per_monitor_directories = false;
        sync_transitions = true;

        transition = [
          "disc"
        ];

        transition_duration = 1500.0;
        transition_on_startup = true;
      };

      weather = {
        effects = true;
        enabled = true;
        refresh_minutes = 30;
        unit = "imperial";
      };

      widget = {
        active_window = {
          colorize_icons = false;
          icon_size = 14;
          max_length = 260;
          min_length = 80;
          title_scroll = "none";
          type = "active_window";
        };

        ai_usage_claude = {
          account = "";
          extras = "none";
          font_scale = 0.85;
          provider_limit = 1;
          show_glyph = false;
          show_value = true;
          type = "felipeartur/ai-usagebar:bar";
          vendor = "anthropic";
          visualization = "none";
        };

        ai_usage_codex = {
          account = "";
          capsule_border_width = 1.5;
          extras = "none";
          font_scale = 0.85;
          provider_limit = 1;
          show_glyph = false;
          show_value = true;
          type = "felipeartur/ai-usagebar:bar";
          vendor = "openai";
          visualization = "none";
        };

        audio_visualizer = {
          actions = {
            back = "media previous";
            forward = "media next";
            left = "panel-toggle control-center media";
            right = "media toggle";
            scroll_down = "media previous";
            scroll_up = "media next";
          };

          show_when_idle = true;
          type = "audio_visualizer";
        };

        cast_window = {
          color = "primary";
          inactive_mode = "hide";
          type = "derethil/cast-window:cast";
        };

        claude_icon = {
          glyph = "asterisk-simple";
          tooltip = "Claude";
          type = "custom_button";
        };

        clock = {
          actions = {
            left = "panel-toggle control-center";
            right = "panel-toggle control-center calendar";
          };

          font_family = "GeistMono NF";
          format = "{:%I:%M}";
          tooltip_format = "{:%I:%M %p on %A, %B %-d}";
          type = "clock";
        };

        codex_icon = {
          glyph = "brand-openai";
          tooltip = "Codex";
          type = "custom_button";
        };

        cpu = {
          label_show_units = false;
          stat = "cpu_temp";
          type = "sysmon";
        };

        date = {
          color = "primary";
          font_family = "GeistMono NF";
          format = "{:%m %d}";
          type = "clock";
        };

        help = {
          actions.left = "panel-toggle kenn/keybind-cheatsheet:cheatsheet";
          glyph = "help";
          tooltip = "Open Help";
          type = "custom_button";
        };

        hue.type = "derethil/hue-manager:hue";

        input_volume = {
          device = "input";
          type = "volume";
        };

        keyboard_layout = {
          hide_when_single_layout = false;
          type = "keyboard_layout";
        };

        launcher = {
          glyph = "grid-dots";
          type = "launcher";
        };

        lock_keys = {
          display = "short";
          hide_when_off = false;
          show_caps_lock = true;
          show_num_lock = true;
          show_scroll_lock = false;
          type = "lock_keys";
        };

        media = {
          art_size = 16;
          max_length = 220;
          min_length = 80;
          title_scroll = "none";
          type = "media";
        };

        network = {
          show_label = false;
          type = "network";
        };

        network_rx = {
          stat = "net_rx";
          type = "sysmon";
        };

        network_tx = {
          stat = "net_tx";
          type = "sysmon";
        };

        output_volume = {
          device = "output";
          type = "volume";
        };

        ram = {
          label_show_units = false;
          stat = "ram_pct";
          type = "sysmon";
        };

        spacer = {
          interactive = false;
          type = "spacer";
        };

        sysmon = {
          glyph = "gpu-usage";
          label_show_units = false;
          stat = "gpu_temp";
          type = "sysmon";
        };

        taskbar = {
          colorize_icons = false;
          type = "taskbar";
        };

        temp = {
          stat = "cpu_temp";
          type = "sysmon";
        };

        todo = {
          show_label = false;
          type = "nightwatch75/todo:todo";
        };

        tray = {
          colorize_icons = false;
          enabled = true;

          hidden = [
            "easyeffects"
          ];

          type = "tray";
        };

        volume = {
          show_label = false;
          type = "volume";
        };

        weather = {
          font_scale = 0.95;
          type = "weather";
        };

        workspaces = {
          colorize_icons = false;
          font_family = "Inter ExtraBold";
          hide_when_empty = false;
          show_labels = false;
          type = "workspaces";
        };
      };
    };
  };
}
