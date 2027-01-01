{
  flake.modules.hjem.nodachi-rum =
    { pkgs, ... }:
    {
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
              launch-prefix = "uwsm app -s a --";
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

    };
}
