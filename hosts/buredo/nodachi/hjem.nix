{
  flake.modules.hjem.nodachi =
    # Hjem user configuration for `quinno`.
    #
    # Option paths mirror what home-manager used, so the shape of this file is
    # recognisable: `rum.*` comes from hjem-rum, everything else from
    # `modules/hjem`.
    {
      pkgs,
      inputs,
      ...
    }:
    let
      /*
        Opt-in CRT post-process. Static (no time uniform), so damage tracking
        stays on; toggled at runtime with SUPER+CTRL+C.

        Deliberately geometry-free: no barrel warp, bezel or neighbour taps.
        Those displaced the cursor from the real pointer position and smeared
        the screen edges.
      */
      desktopCommand = "${
        inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.desktop-commands
      }/bin/desktop-command";

      crtShader = pkgs.writeText "crt.frag" ''
        #version 300 es
        precision mediump float;

        in vec2 v_texcoord;
        layout(location = 0) out vec4 fragColor;
        uniform sampler2D tex;

        const float SCANLINE = 0.12;
        const float MASK     = 0.04;
        const float VIGNETTE = 0.18;

        void main() {
            vec4 col = texture(tex, v_texcoord);

            col.rgb *= 1.0 - SCANLINE * (0.5 + 0.5 * cos(gl_FragCoord.y * 3.14159265));

            float ph = mod(gl_FragCoord.x, 3.0);
            if (ph < 1.0)
                col.r *= 1.0 - MASK;
            else if (ph < 2.0)
                col.g *= 1.0 - MASK;
            else
                col.b *= 1.0 - MASK;

            vec2 q = v_texcoord * (1.0 - v_texcoord.yx);
            col.rgb *= mix(1.0, clamp(q.x * q.y * 18.0, 0.0, 1.0), VIGNETTE);

            col.rgb *= vec3(1.03, 1.0, 0.96);

            fragColor = col;
        }
      '';

      /*
        Static wallpaper: warm-black base, faint amber grid, phosphor horizon
        and vignette. Crop-safe for the rotated 1080x1920 panel.
      */
      wallpaperSvg = pkgs.writeText "nodachi-wallpaper.svg" ''
        <svg xmlns="http://www.w3.org/2000/svg" width="3840" height="2160" viewBox="0 0 3840 2160">
          <defs>
            <linearGradient id="base" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stop-color="#0b0906"/>
              <stop offset="0.55" stop-color="#0f0c08"/>
              <stop offset="1" stop-color="#15100a"/>
            </linearGradient>
            <radialGradient id="glow" cx="0.5" cy="0.82" r="0.55">
              <stop offset="0" stop-color="#d79921" stop-opacity="0.18"/>
              <stop offset="0.45" stop-color="#a06a12" stop-opacity="0.07"/>
              <stop offset="1" stop-color="#0f0c08" stop-opacity="0"/>
            </radialGradient>
            <radialGradient id="vig" cx="0.5" cy="0.5" r="0.75">
              <stop offset="0.55" stop-color="#000000" stop-opacity="0"/>
              <stop offset="1" stop-color="#000000" stop-opacity="0.7"/>
            </radialGradient>
            <pattern id="grid" width="96" height="96" patternUnits="userSpaceOnUse">
              <path d="M 96 0 H 0 V 96" fill="none" stroke="#fabd2f" stroke-opacity="0.05" stroke-width="1.5"/>
            </pattern>
          </defs>
          <rect width="3840" height="2160" fill="url(#base)"/>
          <rect width="3840" height="2160" fill="url(#grid)"/>
          <rect width="3840" height="2160" fill="url(#glow)"/>
          <rect y="1768" width="3840" height="2" fill="#fabd2f" opacity="0.30"/>
          <rect y="1770" width="3840" height="8" fill="#fabd2f" opacity="0.06"/>
          <rect width="3840" height="2160" fill="url(#vig)"/>
        </svg>
      '';
      wallpaper = derivation {
        name = "nodachi-wallpaper.png";
        system = pkgs.stdenv.hostPlatform.system;
        builder = "${inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.svg-render}/bin/svg-render";
        args = [
          "--input"
          "${wallpaperSvg}"
          "--width"
          "3840"
          "--height"
          "2160"
        ];
      };
    in
    {
      system.session = {
        enable = true;
        variables.RADV_PERFTEST = "transfer_queue";
      };

      home.pointerCursor = {
        enable = true;
        package = pkgs.bibata-cursors;
        name = "Bibata-Modern-Amber";
        hyprcursor.enable = true;
      };

      programs = {
        bash = {
          enable = true;
          enableCompletion = true;
          historyControl = [ "ignoreboth" ];
          historySize = 1000;
          historyFileSize = 1000;
          historyIgnore = [
            "clear"
            "exit"
          ];
        };

        eza = {
          enable = true;
          git = true;
          icons = "auto";
        };

        firefox = {
          enable = true;
          package = pkgs.firefox;
          policies = {
            AppAutoUpdate = false;
            AutofillAddressEnabled = false;
            AutofillCreditCardEnabled = false;
            BackgroundAppUpdate = false;
            # CaptivePortal = true;
            DisableAppUpdate = true;
            DisableBuiltinPDFViewer = true;
            DisableFeedbackCommands = true;
            DisableFirefoxAccounts = true;
            DisableFirefoxScreenshots = true;
            DisableFirefoxStudies = true;
            DisableFormHistory = false;
            DisablePasswordReveal = true;
            DisablePocket = true;
            DisableProfileImport = true;
            DisableSafeMode = true;
            DisableSetDesktopBackground = true;
            DisableSystemAddonUpdate = true;
            DisableTelemetry = true;
            DNSOverHTTPS = {
              Enabled = true;
              ProviderURL = "https://dns.quad9.net/dns-query";
              Locked = true;
            };
            DontCheckDefaultBrowser = true;
            EnableTrackingProtection = {
              Value = true;
              Locked = true;
              Cryptomining = true;
              Fingerprinting = true;
              EmailTracking = true;
            };
            EncryptedMediaExtensions = {
              Enabled = true;
              Locked = true;
            };
            ExtensionUpdate = true;
            FirefoxHome = {
              Search = false;
              TopSites = false;
              SponsoredTopSites = false;
              Highlights = false;
              Pocket = false;
              SponsoredPocket = false;
              Snippets = false;
              Locked = true;
            };
            FirefoxSuggest = {
              WebSuggestions = false;
              SponsoredSuggestions = false;
              ImproveSuggest = false;
              Locked = true;
            };
            HardwareAcceleration = true;
            Homepage = {
              Locked = true;
              StartPage = "none";
            };
            HttpsOnlyMode = "force_enabled";
            NetworkPrediction = false;
            NewTabPage = true;
            NoDefaultBookmarks = true;
            OfferToSaveLogins = false;
            OverrideFirstRunPage = "";
            OverridePostUpdatePage = "";
            PasswordManagerEnabled = false;
            PDFjs = {
              Enabled = false;
              EnablePermissions = false;
            };
            PopupBlocking = {
              Default = true;
            };
            Permissions = {
              Camera = {
                BlockNewRequests = false;
                Locked = true;
              };
              Microphone = {
                BlockNewRequests = false;
                Locked = true;
              };
              Location = {
                BlockNewRequests = true;
                Locked = true;
              };
              Notifications = {
                BlockNewRequests = true;
                Locked = true;
              };
              Autoplay = {
                Default = "block-audio-video";
                Locked = true;
              };
            };
            PictureInPicture = {
              Enabled = false;
              Locked = true;
            };
            PostQuantumKeyAgreementEnabled = true;
            PrintingEnabled = true;
            SearchBar = "unified";
            SearchSuggestEnabled = false;
            ShowHomeButton = false;
            StartDownloadsInTempDirectory = true;
            SanitizeOnShutdown = {
              Cache = true;
              Cookies = true;
              History = true;
              Sessions = true;
              SiteSettings = true;
              Locked = true;
            };
            UserMessaging = {
              ExtensionRecommendations = false;
              FeatureRecommendations = false;
              UrlbarInterventions = false;
              SkipOnboarding = true;
              MoreFromMozilla = false;
              FirefoxLabs = false;
              Locked = true;
            };
            UseSystemPrintDialog = true;
            Preferences = {
              "widget.use-xdg-desktop-portal.file-picker" = 1;
              "widget.use-xdg-desktop-portal.location" = 0;
              "widget.use-xdg-desktop-portal.mime-handler" = 1;
              "widget.use-xdg-desktop-portal.open-uri" = 1;
              "widget.use-xdg-desktop-portal.settings" = 1;
            };
          };
          profiles.default = {
            id = 0;
            name = "default";
            path = "default";
            isDefault = true;
          };
          search = {
            profileName = "default";
            engines = {
              "Brave" = {
                urls = [
                  {
                    template = "https://search.brave.com/search";
                    params = [
                      {
                        name = "q";
                        value = "{searchTerms}";
                      }
                      {
                        name = "safesearch";
                        value = "off";
                      }
                    ];
                  }
                ];
                icon = "${pkgs.papirus-icon-theme}/share/icons/Papirus/64x64/apps/brave.svg";
                definedAliases = [ "@br" ];
              };
              "bing".metaData.hidden = true;
              "google".metaData.hidden = true;
              "Bookmarks".metaData.hidden = true;
              "LibRedirect".metaData.hidden = true;
            };
            default = "Brave";
            privateDefault = "Brave";
            order = [
              "Brave"
              "ddg"
            ];
          };
          extensions = {
            force = true;
            packages = with inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system}; [
              bitwarden
              aria2-integration
              proton-vpn
              auto-tab-discard
              cookie-autodelete
              darkreader
              libredirect
              linkhints
              skip-redirect
              ublock-origin
              stylus
              violentmonkey
            ];
          };
        };

        gitui.enable = true;

        fzf.enable = true;
        zoxide.enable = true;

        zsh = {
          enable = true;
          autosuggestion = {
            enable = true;
            strategy = [ "history" ];
          };
          history = {
            ignoreAllDups = true;
            ignoreSpace = true;
            size = 1000;
          };
          syntaxHighlighting.enable = true;
          autocd = true;
          enableCompletion = true;
          dotDir = "/home/quinno/.config/zsh";
        };

        yazi = {
          enable = true;
          enableBashIntegration = true;
          enableZshIntegration = true;
          shellWrapperName = "fm";
        };
      };

      services.sshAgent = {
        enable = true;
        defaultMaximumIdentityLifetime = 28800;
      };

      files.".ssh/config".text = ''
        Host github
          HostName github.com
          IdentityFile /home/quinno/.ssh/ssh_id_ed25519_key
          IdentitiesOnly yes
          AddKeysToAgent yes

        Host gitlab.com
          HostName gitlab.com
          IdentityFile /home/quinno/.ssh/id_isc_gitlab
          IdentitiesOnly yes
          AddKeysToAgent yes

        Host codeberg.org
          HostName codeberg.org
          IdentityFile /home/quinno/.ssh/id_codeberg
          IdentitiesOnly yes
          AddKeysToAgent yes

        Host capuchin-us-ne
          HostName 5.161.179.69
          IdentityFile /home/quinno/.ssh/id_codeberg
          IdentitiesOnly yes
          AddKeysToAgent yes

        Host kogatana
          HostName kogatana
          IdentityFile /home/quinno/.ssh/id_codeberg
          IdentitiesOnly yes
          AddKeysToAgent yes

        Host sk
          IdentityFile /home/quinno/.config/ssh/id_ed25519_key_sk

        Host *
          AddKeysToAgent confirm
          Compression no
          ControlMaster no
          ControlPath /home/quinno/.config/ssh/master-%r@%n:%p
          ControlPersist no
          ForwardAgent no
          HashKnownHosts yes
          IdentitiesOnly yes
          ServerAliveCountMax 3
          ServerAliveInterval 0
          UserKnownHostsFile /home/quinno/.config/ssh/known_hosts
      '';

      rum = {
        environment.hideWarning = true;

        programs = {
          foot = {
            enable = true;
            settings = {
              main = {
                font = "Terminess Nerd Font Mono:size=18";
                pad = "10x10";
                initial-color-theme = "dark";
              };
              cursor.blink = true;
              "colors-dark" = {
                background = "1d2021";
                foreground = "ebdbb2";
                regular0 = "a89984";
                regular1 = "fb4934";
                regular2 = "b8bb26";
                regular3 = "fabd2f";
                regular4 = "83a598";
                regular5 = "d3869b";
                regular6 = "8ec07c";
                regular7 = "d5c4a1";
                bright0 = "a89984";
                bright1 = "fb4934";
                bright2 = "b8bb26";
                bright3 = "fabd2f";
                bright4 = "83a598";
                bright5 = "d3869b";
                bright6 = "8ec07c";
                bright7 = "ebdbb2";
                "selection-foreground" = "1d2021";
                "selection-background" = "fabd2f";
                cursor = "1d2021 fabd2f";
              };
            };
          };

          fuzzel = {
            enable = true;
            settings.main = {
              dpi-aware = "no";
              font = "Terminess Nerd Font Mono:size=14";
              prompt = "'  '";
              placeholder = "...";
              fields = "filename,keywords,generic,name";
              match-mode = "fuzzy";
              width = 60;
              lines = 6;
              anchor = "top";
              y-margin = 240;
              horizontal-pad = 30;
              vertical-pad = 12;
              inner-pad = 3;
              launch-prefix = "uwsm app --";
            };
            settings.border = {
              width = 2;
              radius = 0;
            };
            settings.colors = {
              background = "1d2021ff";
              text = "ebdbb2ff";
              prompt = "fabd2fff";
              placeholder = "a89984ff";
              input = "ebdbb2ff";
              match = "fabd2fff";
              selection = "fabd2fff";
              "selection-text" = "1d2021ff";
              "selection-match" = "1d2021ff";
              counter = "a89984ff";
              border = "fabd2fff";
            };
          };

          git = {
            enable = true;
            settings = {
              user = {
                name = "Neochaotics";
                email = "72465280+Neochaotics@users.noreply.github.com";
              };
              core.editor = "nvim";
              color = {
                diff = "auto";
                interactive = "auto";
                pager = "true";
                status = "auto";
                branch = "auto";
                ui = "true";
              };
              gpg.format = "openpgp";
              gpg.openpgp.program = "${pkgs.gnupg}/bin/gpg";
              rerere = {
                enabled = "true";
                autoupdate = "true";
              };
              rebase.autoSquash = "true";
              push.default = "upstream";
              pull.rebase = "true";
            };
          };

          yazi = {
            enable = true;
            settings = {
              manager = {
                ratio = [
                  1
                  3
                  2
                ]; # 1/6 width for parent, 3/6 width for current, 2/6 width for preview
                sort_by = "mtime";
                sort_sensitive = false;
                sort_reverse = false;
                sort_dir_first = true;
                linemode = "size";
                show_hidden = true;
                show_symlink = true;
                scrolloff = 12;
              };
              preview = {
                wrap = "yes";
                tab_size = 2;
                max_width = 640;
                max_height = 480;
                image_filter = "lanczos3";
                image_quality = 75;
                sixel_fraction = 10;
              };
              input.cursor_blink = true;
              opener = {
                play = [
                  {
                    run = "mpv \"$@\"";
                    orphan = true;
                    for = "unix";
                  }
                ];
                edit = [
                  {
                    run = "$EDITOR \"$@\"";
                    block = true;
                    for = "unix";
                  }
                ];
                open = [
                  {
                    run = "xdg-open \"$@\"";
                    desc = "Openz";
                  }
                ];
              };
            };
          };

          hyprlock = {
            enable = true;
            settings = {
              general = {
                hide_cursor = true;
                ignore_empty_input = true;
              };
              "input-field" = {
                font_family = "Terminess Nerd Font Mono";
                size = 22;
                outline_thickness = 2;
                outer_color = "rgba(fabd2fff)";
                inner_color = "rgba(1d2021ff)";
                font_color = "rgba(ebdbb2ff)";
                check_color = "rgba(b8bb26ff)";
                fail_color = "rgba(fb4934ff)";
                capslock_color = "rgba(d79921ff)";
                numlock_color = "rgba(d79921ff)";
                bothlock_color = "rgba(d79921ff)";
              };
            };
          };

        };
      };

      desktops.hyprland = {
        enable = true;
        package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
        portalPackage =
          inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland;

        sunset = {
          enable = true;
          settings = {
            max-gamma = 150;

            profile = [
              {
                time = "7:30";
                identity = true;
              }
              {
                time = "21:00";
                temperature = 3700;
                gamma = 0.6;
              }
            ];
          };
        };

        settings = {
          general = {
            border_size = 3;
            gaps_in = 4;
            gaps_out = 8;
            gaps_workspaces = 0;
            col = {
              active_border = {
                colors = [
                  "rgba(fabd2fff)"
                  "rgba(d79921ff)"
                ];
                angle = 45;
              };
              inactive_border = "rgba(7c6f64ff)";
              nogroup_border = "rgba(7c6f64ff)";
              nogroup_border_active = "rgba(d79921ff)";
            };
            layout = "dwindle";
            no_focus_fallback = false;
            resize_on_border = true;
            extend_border_grab_area = 12;
            hover_icon_on_border = true;
            allow_tearing = true;
            resize_corner = 0;
            snap = {
              enabled = true;
              window_gap = 10;
              monitor_gap = 10;
              border_overlap = false;
            };
          };

          group = {
            auto_group = true;
            insert_after_current = true;
            focus_removed_window = true;
            drag_into_group = 2;
            merge_groups_on_drag = true;
            merge_groups_on_groupbar = true;
            merge_floated_into_tiled_on_groupbar = true;
            group_on_movetoworkspace = false;
            groupbar = {
              enabled = true;
              font_size = 12;
              gradients = false;
              height = 16;
              indicator_height = 4;
              stacked = false;
              priority = 3;
              render_titles = true;
              scrolling = true;
              rounding = 0;
              gradient_rounding = 0;
              text_padding = 4;
            };
          };

          decoration = {
            rounding = 0;
            rounding_power = 2.0;
            active_opacity = 1.0;
            inactive_opacity = 1.0;
            fullscreen_opacity = 1.0;
            dim_inactive = true;
            dim_strength = 0.08;
            dim_special = 0.0;
            dim_modal = false;
            dim_around = 0.0;
            border_part_of_window = false;

            blur = {
              enabled = false;
            };

            shadow = {
              enabled = true;
              range = 6;
              render_power = 3;
              sharp = false;
              offset = "0 2";
              color = "rgba(0f0b06cc)";
              color_inactive = "rgba(0f0b0699)";
              scale = 1.0;
            };
          };

          animations = {
            enabled = true;
            workspace_wraparound = true;
          };

          bezier = [
            "linear, 0, 0, 1, 1"
            "crton, 0.18, 0.86, 0.22, 1"
            "crtoff, 0.62, 0, 0.88, 0.12"
            "phosphor, 0.45, 0, 0.72, 0.38"
            "reflow, 0.82, 0, 0.38, 1"
          ];

          animation = [
            "global, 1, 2.2, crton"
            "windows, 1, 2.4, crton"
            "windowsIn, 1, 2.6, crton, popin 0%"
            "windowsOut, 1, 2.2, crtoff, popin 0%"
            "windowsMove, 1, 2, crton"
            "fade, 1, 2, crton"
            "fadeIn, 1, 2.4, crton"
            "fadeOut, 1, 4.6, phosphor"
            "fadeSwitch, 1, 1.6, crton"
            "fadeShadow, 1, 1.8, crton"
            "fadeGlow, 1, 1.8, crton"
            "fadeDim, 1, 1.8, crton"
            "fadeDpms, 1, 2.4, crton"
            "fadeLayers, 1, 2, crton"
            "fadeLayersIn, 1, 2.2, crton"
            "fadeLayersOut, 1, 1.4, phosphor"
            "fadePopups, 1, 1.4, crton"
            "fadePopupsIn, 1, 1.2, crton"
            "fadePopupsOut, 1, 0.8, phosphor"
            "border, 1, 1.8, linear"
            "layers, 1, 2, crton"
            "layersIn, 1, 2.2, crton, fade"
            "layersOut, 1, 1.4, phosphor, fade"
            "workspaces, 1, 2.6, crton, slidefade"
            "workspacesIn, 1, 2.6, crton, slidefade"
            "workspacesOut, 1, 2.2, crtoff, slidefade"
            "specialWorkspace, 1, 2.4, crton, slidefadevert"
            "specialWorkspaceIn, 1, 2.6, crton, slidefadevert"
            "specialWorkspaceOut, 1, 2, crtoff, slidefadevert"
            "zoomFactor, 1, 3.5, linear"
            "monitorAdded, 1, 3, crton"
            "borderangle, 0, 1, linear"
            "shadowangle, 0, 1, linear"
            "glowangle, 0, 1, linear"
          ];

          input = {
            numlock_by_default = false;
            resolve_binds_by_sym = false;
            repeat_rate = 25;
            repeat_delay = 600;
            sensitivity = 0.0;
            accel_profile = "flat";
            force_no_accel = false;
            left_handed = false;
            scroll_method = "no_scroll";
            scroll_button_lock = 0;
            scroll_factor = 1.0;
            natural_scroll = false;
            follow_mouse = 1;
            mouse_refocus = true;
            float_switch_override_focus = 1;
            special_fallthrough = false;
            off_window_axis_events = 1;
            emulate_discrete_scroll = 1;
            touchpad = {
              disable_while_typing = true;
              natural_scroll = true;
              tap_button_map = "lmr";
            };
          };

          binds = {
            pass_mouse_when_bound = false;
            scroll_event_delay = 300;
            workspace_back_and_forth = false;
            allow_workspace_cycles = false;
            workspace_center_on = 0;
            focus_preferred_method = 0;
            ignore_group_lock = false;
            movefocus_cycles_fullscreen = true;
            disable_keybind_grabbing = false;
            window_direction_monitor_fallback = true;
          };

          cursor = {
            sync_gsettings_theme = true;
            no_hardware_cursors = 1;
            no_break_fs_vrr = 2;
            min_refresh_rate = 30;
            hotspot_padding = 3;
            inactive_timeout = 20.0;
            no_warps = false;
            persistent_warps = false;
            warp_on_change_workspace = 2;
            default_monitor = "DP-2";
            zoom_factor = 1.0;
            zoom_rigid = false;
            enable_hyprcursor = true;
            hide_on_key_press = true;
            hide_on_touch = true;
          };

          misc = {
            disable_hyprland_logo = true;
            disable_splash_rendering = true;
            force_default_wallpaper = 0;
            background_color = "rgba(0f0c08ff)";
            splash_font_family = "Terminess Nerd Font Mono";
            vrr = 2;
            mouse_move_enables_dpms = false;
            key_press_enables_dpms = true;
            always_follow_on_dnd = true;
            layers_hog_keyboard_focus = false;
            animate_manual_resizes = false;
            animate_mouse_windowdragging = true;
            disable_autoreload = false;
            enable_swallow = true;
            swallow_regex = "foot";
            focus_on_activate = false;
            mouse_move_focuses_monitor = true;
            allow_session_lock_restore = false;
            close_special_on_empty = true;
            exit_window_retains_fullscreen = false;
            initial_workspace_tracking = 1;
            middle_click_paste = false;
            render_unfocused_fps = 60;
            disable_xdg_env_checks = false;
          };

          xwayland = {
            enabled = true;
            use_nearest_neighbor = true;
            force_zero_scaling = false;
          };

          layers = {
            allow_new_top_layers_over_existing_fullscreen = false;
          };

          ecosystem = {
            no_update_news = true;
            no_donation_nag = true;
          };

          render = {
            new_render_scheduling = true;
            cm_auto_hdr = 1;
            direct_scanout = 2;
            use_fp16 = 2;
          };

          quirks = {
            prefer_hdr = 2;
          };

          debug = {
            enable_stdout_logs = false;
          };

          bind = [
            "SUPER, R, exec, ${desktopCommand} fuzzel-toggle"
            "SUPER, B, exec, uwsm app -- firefox"
            "SUPER ALT, B, exec, uwsm app -- chromium"
            "SUPER, Return, exec, uwsm app -- foot"
            "SUPER, V, exec, uwsm app -- pavucontrol"

            "SUPER CTRL ALT, P, exec, systemctl poweroff"
            "SUPER CTRL ALT, R, exec, systemctl reboot"
            "SUPER CTRL ALT, L, exec, hyprlock"
            "SUPER CTRL ALT, K, exec, uwsm stop"
            "SUPER, W, killactive"
            "SUPER, S, layoutmsg, togglesplit"
            "SUPER, T, togglegroup"
            "SUPER, F9, pseudo"
            "SUPER, F10, togglefloating"
            "SUPER, F11, fullscreen, 0"
            "SUPER, F12, pin"
            "SUPER, N, exec, ${desktopCommand} hypr-sunset identity"
            "SUPER SHIFT, N, exec, ${desktopCommand} hypr-sunset warm"
            "SUPER CTRL, N, exec, makoctl mode -t do-not-disturb"

            "SUPER, H, movefocus, l"
            "SUPER, L, movefocus, r"
            "SUPER, K, movefocus, u"
            "SUPER, J, movefocus, d"

            "SUPER SHIFT, H, movewindow, l"
            "SUPER SHIFT, L, movewindow, r"
            "SUPER SHIFT, K, movewindow, u"
            "SUPER SHIFT, J, movewindow, d"

            "SUPER ALT, H, resizeactive, -50 0"
            "SUPER ALT, L, resizeactive, 50 0"
            "SUPER ALT, K, resizeactive, 0 -50"
            "SUPER ALT, J, resizeactive, 0 50"

            "SUPER, 1, workspace, 1"
            "SUPER, 2, workspace, 2"
            "SUPER, 3, workspace, 3"
            "SUPER, 4, workspace, 4"
            "SUPER, 5, workspace, 9"
            "SUPER ALT, 1, workspace, 5"
            "SUPER ALT, 2, workspace, 6"
            "SUPER ALT, 3, workspace, 7"
            "SUPER ALT, 4, workspace, 8"
            "SUPER ALT, 5, workspace, 10"

            "SUPER SHIFT, 1, movetoworkspace, 1"
            "SUPER SHIFT, 2, movetoworkspace, 2"
            "SUPER SHIFT, 3, movetoworkspace, 3"
            "SUPER SHIFT, 4, movetoworkspace, 4"
            "SUPER SHIFT, 5, movetoworkspace, 9"
            "SUPER SHIFT ALT, 1, movetoworkspace, 5"
            "SUPER SHIFT ALT, 2, movetoworkspace, 6"
            "SUPER SHIFT ALT, 3, movetoworkspace, 7"
            "SUPER SHIFT ALT, 4, movetoworkspace, 8"
            "SUPER SHIFT ALT, 5, movetoworkspace, 10"

            "Super, BracketLeft, workspace, -1"
            "Super, BracketRight, workspace, +1"

            "SUPER, G, workspace, name:G"
            "SUPER SHIFT, G, movetoworkspace, name:G"

            ", XF86AudioRaiseVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"
            ", XF86AudioLowerVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
            "ALT, XF86AudioRaiseVolume, exec, playerctl volume 0.1+"
            "ALT, XF86AudioLowerVolume, exec, playerctl volume 0.1-"

            ", XF86AudioMute, exec, wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
            ", XF86AudioPlay, exec, playerctl play-pause"
            ", XF86AudioPause, exec, playerctl pause"
            ", XF86AudioNext, exec, playerctl next"
            ", XF86AudioPrev, exec, playerctl previous"
            ", XF86AudioMicMute, exec, wpctl set-source-mute @DEFAULT_SOURCE@ toggle"

            ", XF86MonBrightnessUp, exec, monitor-brightness up 10"
            ", XF86MonBrightnessDown, exec, monitor-brightness down 10"

            "SUPER, PRINT, exec, hyprshot -m window"
            ", PRINT, exec, hyprshot -m output"
            "SUPER SHIFT, PRINT, exec, hyprshot -m region"
          ];

          bindm = [
            "SUPER, mouse:272, movewindow"
            "SUPER, mouse:273, resizewindow"
          ];

          windowrule = [
            "float on, match:title ^(Volume Control)$"
            "size 1050 500, match:title ^(Volume Control)$"
            "move 18 60, match:title ^(Volume Control)$"
            "pin on, match:title ^(Volume Control)$"
            "border_color rgb(1d2021), match:xwayland 1"
            "idle_inhibit fullscreen, match:class ^steam_app_.*"
            "idle_inhibit fullscreen, match:title ^(.*\\[Playing\\].*)$"
            "idle_inhibit fullscreen, match:class ^(com.stremio.stremio)$"
            "no_dim 1, match:class ^(mpv)$"
            "no_dim 1, match:class ^(com.stremio.stremio)$"
            "no_dim 1, match:class ^(steam_app_.*)$"
            "fullscreen 1, match:class ^(steam_app_.*)"
            "immediate 1, match:class ^(steam_app_.*)"
            "no_blur 1, match:class ^(steam_app_.*)"
            "no_anim 1, match:class ^(steam_app_.*)"
          ];
        };

        extraConfig = ''
          local crt = false
          hl.bind("SUPER + CTRL + C", function()
            crt = not crt
            hl.config({ decoration = { screen_shader = crt and "${crtShader}" or "" } })
          end)

          local motion = true
          hl.bind("SUPER + CTRL + A", function()
            motion = not motion
            hl.config({ animations = { enabled = motion } })
          end)

          local reflow_timer = nil
          local function restore_move()
            hl.animation({ leaf = "windowsMove", enabled = true, speed = 2, bezier = "crton" })
          end

          hl.on("window.close", function()
            hl.animation({ leaf = "windowsMove", enabled = true, speed = 3.6, bezier = "reflow" })
            if reflow_timer then
              reflow_timer:set_timeout(500)
            else
              reflow_timer = hl.timer(function()
                restore_move()
                reflow_timer = nil
              end, { timeout = 500, type = "oneshot" })
            end
          end)

          hl.on("window.open", function()
            restore_move()
          end)
        '';
      };

      desktops.waybar = {
        enable = true;

        style = ''
          * {
            border: none;
            border-radius: 0;
            min-height: 0;
            font-family: "Terminess Nerd Font Mono";
            font-size: 14px;
            font-weight: 400;
          }
          window#waybar {
            background: #1d2021;
            border-bottom: 1px solid #3c3836;
            color: #d5c4a1;
          }
          .modules-left > widget {
            padding: 0 4px;
          }
          .modules-right > widget {
            padding: 0 6px;
            min-width: 30px;
          }
          #workspaces button {
            padding: 0 6px;
            min-width: 24px;
            min-height: 26px;
            background: transparent;
            color: #d5c4a1;
          }
          #workspaces button.empty {
            color: #a89984;
          }
          #workspaces button.visible {
            color: #fabd2f;
            border-bottom: 2px solid #d79921;
          }
          #workspaces button.active {
            background: #fabd2f;
            color: #1d2021;
          }
          #workspaces button.urgent {
            background: rgba(251, 73, 52, 0.18);
            color: #fb4934;
          }
          #workspaces button.persistent {
            color: #d3869b;
          }
          #window {
            color: #ebdbb2;
          }
          #clock {
            color: #fabd2f;
          }
          #cpu, #memory, #battery, #wireplumber, #network, #idle_inhibitor {
            color: #d5c4a1;
          }
          #idle_inhibitor.activated {
            color: #fabd2f;
          }
          #battery.warning {
            color: #fabd2f;
          }
          #battery.critical {
            color: #fb4934;
          }
          #network.disconnected {
            color: #fb4934;
          }
          tooltip {
            background: #1d2021;
            border: 2px solid #fabd2f;
            padding: 6px 10px;
            color: #ebdbb2;
          }
        '';

        settings = [
          {
            height = 30;
            layer = "top";
            position = "top";
            spacing = 6;

            modules-left = [
              "hyprland/workspaces"
              "hyprland/window"
            ];

            modules-center = [ "clock" ];

            modules-right = [
              "idle_inhibitor"
              "cpu"
              "memory"
              "wireplumber"
              "network"
              "battery"
              "tray"
            ];

            clock = {
              format = "{:%a %d %b %H:%M}";
              tooltip-format = "{calendar}";
              interval = 10;
              calendar = {
                mode = "month";
                weeks-pos = "right";
                format = {
                  months = "<span color='#fabd2f'><b>{}</b></span>";
                  days = "<span color='#ebdbb2'>{}</span>";
                  weekdays = "<span color='#f5a97f'>{}</span>";
                  today = "<span color='#fabd2f'><b><u>{}</u></b></span>";
                };
              };
              actions = {
                on-click-right = "mode";
                on-scroll-up = "shift_up";
                on-scroll-down = "shift_down";
              };
            };

            battery = {
              format = "<span size='x-large'>{icon}</span>{capacity}%";
              format-icons = [
                "󰁺"
                "󰁻"
                "󰁼"
                "󰁽"
                "󰁾"
                "󰁿"
                "󰂀"
                "󰂁"
                "󰂂"
                "󰁹"
              ];
              states = {
                warning = 30;
                critical = 15;
              };
            };

            cpu = {
              format = "<span size='x-large'>󰻠</span> {usage}%";
              interval = 10;
            };

            memory = {
              format = "<span size='x-large'>󰍛</span> {percentage}%";
              interval = 30;
            };

            wireplumber = {
              format = "<span size='x-large'>{icon}</span>{volume}%";
              format-muted = "<span size='x-large'>󰝟</span>";
              format-icons.default = [
                "󰕿"
                "󰖀"
                "󰕾"
              ];
              on-click = "pavucontrol";
            };

            network = {
              format-wifi = "<span size='x-large'>󰖩</span> {bandwidthDownBits}";
              format-ethernet = "<span size='x-large'>󰈁</span> {bandwidthDownBits}";
              format-disconnected = "<span size='x-large'>󰈂</span>";
              tooltip-format = ''
                󰩟 {ipaddr}
                󰭴 {ifname}
              '';
            };

            idle_inhibitor = {
              format = "<span size='x-large'>{icon}</span>";
              format-icons = {
                activated = "󰅶";
                deactivated = "󰾪";
              };
              tooltip-format = "Idle: {status}";
            };

            tray = {
              icon-size = 18;
              spacing = 4;
            };

            "hyprland/workspaces" = {
              format = "<span size='x-large'>{icon}{windows}</span>";
              format-window-separator = " ";
              format-icons = {
                "1" = "󰬺";
                "2" = "󰬻";
                "3" = "󰬼";
                "4" = "󰬽";
                "5" = "󰬾";
                "6" = "󰬿";
                "7" = "󰭀";
                "8" = "󰭁";
                "9" = "󰭂";
                "10" = "󰿩";
                active = "●";
                default = "·";
                empty = "○";
                visible = "◆";
                urgent = "▲";
                persistent = "■";
                "G" = "·";
              };
              show-special = true;
              sort-by = "number";
              all-outputs = false;
              window-rewrite = {
                "class<firefox>" = "󰈹";
                "class<foot>" = "󰆍";
                "class<vscodium>" = "󰨞";
                "class<codium>" = "󰨞";
                "class<VSCodium>" = "󰨞";
                "class<com.stremio.stremio>" = "󰟴";
                "class<chromium-browser>" = "󰊯";
                "class<steam>" = "󰓓";
                "class<steam_app_.*>" = "󰊖";
                "class<obs>" = "󰻂";
                "class<com.obsproject.Studio>" = "󰻂";
                "class<Element>" = "󰘨";
                "class<element-desktop>" = "󰘨";
                "class<PrismLauncher>" = "󰍳";
                "class<org.prismlauncher.PrismLauncher>" = "󰍳";
                "class<r2modman.*>" = "󰏖";
                "class<sone>" = "󰝚";
                "class<.*warzone.*>" = "󰴺";
                "class<dolphin-emu>" = "󰥠";
                "class<bleachbit>" = "󰃢";
                "class<pavucontrol.*>" = "󰕾";
                "class<protontricks.*>" = "󰖷";
                "class<.*wivrn.*>" = "󰢔";
                "class<mpv>" = "󰕧";
              };
              window-rewrite-default = "󰖯";
              on-scroll-up = "workspace e+1";
              on-scroll-down = "workspace e-1";
            };

            "hyprland/window" = {
              separate-outputs = true;
              icon = false;
              format = " {title}";
              max-length = 60;
              all-outputs = false;
            };
          }
        ];
      };

      desktops.hypridle = {
        enable = true;
        settings = {
          general = {
            lock_cmd = "${desktopCommand} hyprlock-guard";
            after_sleep_cmd = "hyprctl dispatch dpms on";
          };

          listener = [
            {
              timeout = 900;
              on-timeout = "hyprlock";
            }
            {
              timeout = 1200;
              on-timeout = "hyprctl dispatch dpms off";
              on-resume = "hyprctl dispatch dpms on";
            }
          ];
        };
      };

      xdg = {
        enable = true;

        userDirs = {
          enable = true;
          createDirectories = true;
          extraConfig.SCREENSHOTS = "/home/quinno/Pictures/Screenshots";
        };

        mimeApps.enable = true;

        config.files = {
          "hypr/shaders/crt.frag".source = crtShader;

          "hypr/hyprpaper.conf".text = ''
            splash = false
            ipc = true

            wallpaper {
              monitor =
              path = ${wallpaper}
              fit_mode = cover
            }
          '';

          "mako/config".text = ''
            font=Terminess Nerd Font Mono 14
            background-color=#1d2021ff
            text-color=#ebdbb2ff
            border-color=#fabd2fff
            progress-color=over #d79921ff
            border-size=2
            border-radius=0
            padding=12
            outer-margin=40,10,10,10
            margin=8
            width=380
            height=180
            max-icon-size=48
            default-timeout=8000
            max-visible=3
            max-history=10
            anchor=top-right
            layer=top
            icons=1
            markup=1
            format=<b>%s</b>\n%b

            [mode=do-not-disturb]
            invisible=1
          '';
        };
      };

      systemd.services = {
        hyprpaper = {
          description = "Hyprland wallpaper daemon";
          partOf = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          wantedBy = [ "graphical-session.target" ];
          startLimitIntervalSec = 300;
          startLimitBurst = 10;
          unitConfig.ConditionEnvironment = "WAYLAND_DISPLAY";
          serviceConfig = {
            ExecStart = "${pkgs.hyprpaper}/bin/hyprpaper";
            Restart = "on-failure";
            RestartSec = "2s";
            RestartSteps = 5;
            RestartMaxDelaySec = "120s";
            TimeoutStopSec = "10s";
          };
        };

        mako = {
          description = "Lightweight Wayland notification daemon";
          partOf = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          wantedBy = [ "graphical-session.target" ];
          startLimitIntervalSec = 300;
          startLimitBurst = 10;
          unitConfig.ConditionEnvironment = "WAYLAND_DISPLAY";
          serviceConfig = {
            ExecStart = "${pkgs.mako}/bin/mako";
            Restart = "on-failure";
            RestartSec = "2s";
            RestartSteps = 5;
            RestartMaxDelaySec = "120s";
            TimeoutStopSec = "10s";
          };
        };
      };

      fonts.fontconfig = {
        enable = true;
        antialiasing = true;
        hinting = "slight";
        # The HDMI panel is rotated 90 degrees; RGB subpixels would fringe.
        subpixelRendering = "none";
        defaultFonts.monospace = [ "Terminess Nerd Font Mono" ];
      };

      packages = with pkgs; [
        inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.desktop-commands
        inputs.freedpom.packages.${pkgs.stdenv.hostPlatform.system}.sone-patched
        stremio-linux-shell
        warzone2100
        bleachbit
        gh
        nil
        nixd
        openssh
        wireguard-tools
        nvd
        nix-output-monitor
        p7zip
        unzip
        xz
        ungoogled-chromium
        man-db
        xdg-user-dirs
        nerd-fonts.terminess-ttf
        hyprpaper
        mako
        mpv
        hyprshot
        playerctl
      ];
    };
}
