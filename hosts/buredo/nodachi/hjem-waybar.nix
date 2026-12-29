{
  flake.modules.hjem.nodachi-waybar = _: {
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

  };
}
