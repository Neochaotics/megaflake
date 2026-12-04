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

        ssh = {
          enable = true;
          enableDefaultConfig = true;
          matchBlocks = {
            github = {
              hostname = "github.com";
              identityFile = [ "/home/quinno/.ssh/ssh_id_ed25519_key" ];
              identitiesOnly = true;
              addKeysToAgent = "yes";
            };
            "gitlab.com" = {
              hostname = "gitlab.com";
              identityFile = [ "/home/quinno/.ssh/id_isc_gitlab" ];
              identitiesOnly = true;
              addKeysToAgent = "yes";
            };
            "codeberg.org" = {
              hostname = "codeberg.org";
              identityFile = [ "/home/quinno/.ssh/id_codeberg" ];
              identitiesOnly = true;
              addKeysToAgent = "yes";
            };
            "capuchin-us-ne" = {
              hostname = "5.161.179.69";
              identityFile = [ "/home/quinno/.ssh/id_codeberg" ];
              identitiesOnly = true;
              addKeysToAgent = "yes";
            };
            kogatana = {
              hostname = "kogatana";
              identityFile = [ "/home/quinno/.ssh/id_codeberg" ];
              identitiesOnly = true;
              addKeysToAgent = "yes";
            };
            "*" = {
              addKeysToAgent = "yes";
              compression = false;
              controlMaster = "no";
              controlPath = "/home/quinno/.config/ssh/master-%r@%n:%p";
              controlPersist = "no";
              forwardAgent = true;
              hashKnownHosts = false;
              identitiesOnly = true;
              serverAliveCountMax = 3;
              serverAliveInterval = 0;
              userKnownHostsFile = "/home/quinno/.config/ssh/known_hosts";
            };
            sk = {
              identityFile = [ "/home/quinno/.config/ssh/id_ed25519_key_sk" ];
            };
          };
        };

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

      services.sshAgent.enable = true;

      rum = {
        environment.hideWarning = true;

        programs = {
          foot = {
            enable = true;
            settings = {
              main.font = "OverpassM Nerd Font Mono:size=18";
              cursor.blink = true;
            };
          };

          fuzzel = {
            enable = true;
            settings.main = {
              dpi-aware = "no";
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
            settings.border.width = 2;
            settings.border.radius = 6;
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
            border_size = 4;
            gaps_in = 5;
            gaps_out = 12;
            gaps_workspaces = 0;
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
              gradients = true;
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
            inactive_opacity = 0.95;
            fullscreen_opacity = 1.0;
            dim_inactive = true;
            dim_strength = 0.08;
            dim_special = 0.0;
            dim_around = 0.3;
            border_part_of_window = false;

            blur = {
              enabled = true;
              size = 4;
              passes = 2;
              ignore_opacity = false;
              new_optimizations = true;
              xray = false;
              noise = 0.002;
              contrast = 0.65;
              brightness = 0.7;
              vibrancy = 0.15;
              vibrancy_darkness = 0.1;
              special = false;
              popups = false;
              popups_ignorealpha = 0.2;
            };

            shadow = {
              enabled = true;
              range = 5;
              render_power = 3;
              sharp = false;
              offset = "0, 1";
              scale = 1.3;
            };
          };

          animations = {
            enabled = true;
            workspace_wraparound = true;
          };

          bezier = [
            "linear, 0, 0, 1, 1"
            "smoothOut, 0.36, 0, 0.66, -0.56"
            "smoothIn, 0.25, 1, 0.5, 1"
            "overshot, 0.05, 0.9, 0.1, 1.1"
            "crazyshot, 0.1, 1.5, 0.76, 0.92"
            "softAcDecel, 0.26, 0.26, 0.15, 1"
            "decel, 0.05, 0.9, 0.1, 1.0"
            "accel, 0.3, 0, 0.8, 0.15"
            "woodie, 0.05, 0.03, 0, 0.97"
            "expo, 0.01, 1.56, 0.06, 1"
          ];

          animation = [
            "windows, 1, 1.5, smoothOut, popin 70%"
            "windowsIn, 1, 1.5, smoothOut, popin 70%"
            "windowsOut, 1, 1.5, smoothIn, popin 50%"
            "border, 1, 8, default"
            "fade, 1, 1.5, decel"
            "fadeIn, 1, 1.5, decel"
            "fadeOut, 1, 1, accel"
            "fadeSwitch, 1, 1.5, decel"
            "layersIn, 1, 1.5, decel, slide"
            "layersOut, 1, 1, accel"
            "fadeLayersIn, 1, 1.5, decel"
            "fadeLayersOut, 1, 1, accel"
            "workspaces, 1, 2, decel, slide"
            "specialWorkspace, 1, 1.5, decel, slidevert"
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
            render_unfocused_fps = 15;
            disable_xdg_env_checks = false;
          };

          xwayland = {
            enabled = true;
            use_nearest_neighbor = true;
            force_zero_scaling = false;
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
            "SUPER, R, exec, pkill fuzzel || uwsm app -- fuzzel"
            "SUPER, B, exec, uwsm app -- firefox"
            "SUPER ALT, B, exec, uwsm app -- chromium"
            "SUPER, Return, exec, uwsm app -- foot"
            "SUPER, V, exec, uwsm app -- pavucontrol"
            "SUPER, D, exec, uwsm app -- legcord"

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
            "SUPER, N, exec, hyprctl hyprsunset gamma 100 && hyprctl hyprsunset identity"
            "SUPER SHIFT, N, exec, hyprctl hyprsunset gamma 60 && hyprctl hyprsunset temperature 3700"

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
            "idle_inhibit focus, match:class ^(tidal-hifi)$"
            "fullscreen 1, match:class ^(steam_app_.*)"
            "immediate 1, match:class ^(steam_app_.*)"
            "no_blur 1, match:class ^(steam_app_.*)"
            "no_anim 1, match:class ^(steam_app_.*)"
          ];
        };
      };

      desktops.waybar = {
        enable = true;

        style = ''
          * {
            border: none;
            border-radius: 0;
            min-height: 0;
            font-family: "Overpass Nerd Font Mono";
            font-size: 12px;
            font-weight: bold;
          }
          window#waybar {
            background: #282828;
            border-bottom: 1px solid #3c3836;
            color: #ebdbb2;
          }
          .modules-right > widget {
            padding: 0 3px;
            min-width: 38px;
          }
          #workspaces button {
            padding: 0 4px;
            min-width: 20px;
            background: transparent;
            color: #a89984;
            border: 1px solid #3c3836;
          }
          #workspaces button.active {
            background: transparent;
            border-color: #fabd2f;
          }
          #workspaces button.visible {
            background: rgba(131,165,152,0.3);
            box-shadow: inset 0 -2px #83a598;
          }
          #workspaces button.urgent {
            background: rgba(251,73,52,0.3);
            box-shadow: inset 0 -2px #fb4934;
          }
          #workspaces button.persistent {
            background: rgba(211,134,155,0.3);
            box-shadow: inset 0 -2px #d3869b;
          }
          #windowcount { color: #ebdbb2; }
          #cpu { color: #d79921; }
          #memory { color: #b16286; }
          #battery { color: #8ec07c; }
          #wireplumber { color: #8be9fd; }
          #network { color: #b8bb26; }
          #clock { color: #fabd2f; }
          #idle_inhibitor.activated { color: #fabd2f; }
          tooltip {
            background: #282828;
            border: 1px solid #fabd2f;
            padding: 5px 8px;
            color: #ebdbb2;
          }
        '';

        settings = [
          {
            height = 22;
            layer = "top";
            position = "top";
            spacing = 1;

            modules-left = [
              "hyprland/workspaces"
              "hyprland/windowcount"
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
              format = "{:%a %d %b %H:%M:%S}";
              tooltip-format = "{calendar}";
              interval = 1;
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
              format = "{icon}{capacity}%";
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
              format = "󰻠 {usage}%";
              interval = 10;
            };

            memory = {
              format = "󰍛 {percentage}%";
              interval = 30;
            };

            wireplumber = {
              format = "{icon}{volume}%";
              format-muted = "󰝟";
              format-icons.default = [
                "󰕿"
                "󰖀"
                "󰕾"
              ];
              on-click = "pavucontrol";
            };

            network = {
              format-wifi = "󰖩 {bandwidthDownBits}";
              format-ethernet = "󰈁 {bandwidthDownBits}";
              format-disconnected = "󰈂";
              tooltip-format = ''
                󰩟 {ipaddr}
                󰭴 {ifname}
              '';
            };

            idle_inhibitor = {
              format = "{icon}";
              format-icons = {
                activated = "󰅶";
                deactivated = "󰾪";
              };
              tooltip-format = "Idle: {status}";
            };

            tray = {
              icon-size = 14;
              spacing = 4;
            };

            "hyprland/workspaces" = {
              format = "<sup>{icon}</sup>{windows}";
              format-window-separator = " ";
              format-icons = {
                "1" = "一";
                "2" = "二";
                "3" = "三";
                "4" = "四";
                "5" = "五";
                "6" = "六";
                "7" = "七";
                "8" = "八";
                "9" = "九";
                "10" = "十";
                active = "●";
                default = "";
                empty = "○";
                visible = "◎";
                urgent = "⚠";
                persistent = "⬡";
              };
              show-special = true;
              sort-by = "number";
              all-outputs = false;
              window-rewrite = {
                "class<firefox>" = "󰈹";
                "class<foot>" = "";
                "class<dev.zed.Zed>" = "";
                "class<com.stremio.stremio>" = "";
                "class<chromium-browser>" = "󰊯";
                "class<steam>" = "󰓓";
                "class<legcord>" = "";
              };
              window-rewrite-default = "";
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

            "hyprland/windowcount" = {
              format = "[{}]";
              format-empty = "[0]";
              separate-outputs = true;
            };
          }
        ];
      };

      desktops.hypridle = {
        enable = true;
        settings = {
          general = {
            lock_cmd = "pidof hyprlock || hyprlock";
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
      };

      fonts.fontconfig.enable = true;

      packages = with pkgs; [
        inputs.freedpom.packages.${pkgs.stdenv.hostPlatform.system}.sone-patched
        stremio-linux-shell
        bleachbit
        gh
        nil
        nixd
        wireguard-tools
        nvd
        nix-output-monitor
        p7zip
        unzip
        xz
        ungoogled-chromium
        man-db
        xdg-user-dirs
      ];
    };
}
