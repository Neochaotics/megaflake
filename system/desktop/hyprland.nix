/*
  Hyprland user config (hjem).

  This module owns the Hyprland encoding: it turns a plain settings attrset and
  the typed display model into hl.* calls. Lua value serialization is nixpkgs'
  lib.generators.toLua; this file knows only Hyprland semantics. Hosts supply
  the settings, so the module defaults stay empty.
*/
{
  flake.modules.hjem.desktop-hyprland =
    {
      config,
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      cfg = config.desktops.hyprland;

      toLua = lib.generators.toLua { };

      luaString = toLua;
      luaNumberFromString = s: toLua (builtins.fromJSON s);
      luaTable = toLua;

      trim =
        s:
        let
          noLead =
            let
              m = builtins.match "^[[:space:]]*(.*)$" s;
            in
            if m == null then s else builtins.head m;
          noTrail = builtins.match "(.*[^[:space:]])[[:space:]]*$" noLead;
        in
        if noTrail == null then "" else builtins.head noTrail;

      splitComma = s: builtins.map trim (lib.splitString "," s);
      splitSpace = s: builtins.filter (x: x != "") (lib.splitString " " s);

      sectionNames = [
        "general"
        "decoration"
        "animations"
        "group"
        "input"
        "binds"
        "cursor"
        "misc"
        "xwayland"
        "ecosystem"
        "render"
        "quirks"
        "debug"
      ];

      specialKeys = [
        "bezier"
        "animation"
        "bind"
        "bindm"
        "monitor"
        "workspace"
        "windowrule"
      ];

      nonEmpty = v: v != { } && v != [ ] && v != "" && v != null;

      renderConfig =
        settings:
        let
          known = builtins.filter (n: builtins.hasAttr n settings && nonEmpty settings.${n}) sectionNames;
          extra = builtins.filter (
            n:
            builtins.hasAttr n settings
            && !(builtins.elem n (specialKeys ++ sectionNames))
            && nonEmpty settings.${n}
          ) (builtins.attrNames settings);
          sections = builtins.listToAttrs (
            builtins.map (n: lib.nameValuePair n settings.${n}) (known ++ extra)
          );
        in
        lib.optionalString (sections != { }) "hl.config(${luaTable sections})";

      renderCurve =
        spec:
        let
          parts = splitComma spec;
          name = builtins.head parts;
          points = builtins.tail parts;
        in
        assert builtins.length points == 4;
        "hl.curve(${luaString name}, ${
          luaTable {
            type = "bezier";
            points = [
              [
                (luaNumberFromString (builtins.elemAt points 0))
                (luaNumberFromString (builtins.elemAt points 1))
              ]
              [
                (luaNumberFromString (builtins.elemAt points 2))
                (luaNumberFromString (builtins.elemAt points 3))
              ]
            ];
          }
        })";

      renderAnimation =
        spec:
        let
          parts = splitComma spec;
          leaf = builtins.elemAt parts 0;
          enabled = (builtins.elemAt parts 1) == "1";
          speed = luaNumberFromString (builtins.elemAt parts 2);
          curve = builtins.elemAt parts 3;
          style = if builtins.length parts > 4 then builtins.elemAt parts 4 else null;
        in
        "hl.animation(${
          luaTable (
            {
              inherit leaf enabled speed;
              bezier = curve;
            }
            // lib.optionalAttrs (style != null) { inherit style; }
          )
        })";

      directionName =
        d:
        {
          l = "left";
          r = "right";
          u = "up";
          d = "down";
        }
        .${d} or (throw "hyprland: unknown focus direction ${d}");

      parseBind =
        spec:
        let
          raw = lib.splitString "," spec;
          rest = lib.drop 3 raw;
        in
        {
          mods = trim (builtins.elemAt raw 0);
          key = trim (builtins.elemAt raw 1);
          dispatcher = trim (builtins.elemAt raw 2);
          arg = if rest == [ ] then "" else trim (lib.concatStringsSep "," rest);
        };

      bindKeyString =
        b:
        let
          mods =
            if b.mods == "" then
              [ ]
            else
              [ (lib.concatStringsSep "+" (builtins.map lib.toUpper (splitSpace b.mods))) ];
        in
        lib.concatStringsSep " + " (mods ++ [ b.key ]);

      mapDispatcher =
        dispatcher: arg:
        if dispatcher == "exec" then
          "hl.dsp.exec_cmd(${luaString arg})"
        else if dispatcher == "killactive" then
          "hl.dsp.window.close()"
        else if dispatcher == "layoutmsg" then
          "hl.dsp.layout(${luaString arg})"
        else if dispatcher == "togglegroup" then
          "hl.dsp.group.toggle()"
        else if dispatcher == "pseudo" then
          "hl.dsp.window.pseudo()"
        else if dispatcher == "togglefloating" then
          ''hl.dsp.window.float({ action = "toggle" })''
        else if dispatcher == "fullscreen" then
          "hl.dsp.window.fullscreen(${
            luaTable {
              mode = if arg == "1" then "maximized" else "fullscreen";
              action = "toggle";
            }
          })"
        else if dispatcher == "pin" then
          "hl.dsp.window.pin()"
        else if dispatcher == "movefocus" then
          "hl.dsp.focus(${luaTable { direction = directionName arg; }})"
        else if dispatcher == "movewindow" then
          "hl.dsp.window.move(${luaTable { direction = directionName arg; }})"
        else if dispatcher == "resizeactive" then
          let
            xy = splitSpace arg;
          in
          "hl.dsp.window.resize(${
            luaTable {
              x = luaNumberFromString (builtins.elemAt xy 0);
              y = luaNumberFromString (builtins.elemAt xy 1);
              relative = true;
            }
          })"
        else if dispatcher == "workspace" then
          "hl.dsp.focus(${luaTable { workspace = arg; }})"
        else if dispatcher == "movetoworkspace" then
          "hl.dsp.window.move(${luaTable { workspace = arg; }})"
        else if dispatcher == "submap" then
          "hl.dsp.submap(${luaString arg})"
        else
          throw "hyprland: unsupported dispatcher ${dispatcher}";

      renderBind =
        spec:
        let
          b = parseBind spec;
        in
        "hl.bind(${luaString (bindKeyString b)}, ${mapDispatcher b.dispatcher b.arg})";

      renderMouseBind =
        spec:
        let
          b = parseBind spec;
          action =
            if b.dispatcher == "movewindow" then
              "hl.dsp.window.drag()"
            else if b.dispatcher == "resizewindow" then
              "hl.dsp.window.resize()"
            else
              throw "hyprland: unsupported mouse dispatcher ${b.dispatcher}";
        in
        "hl.bind(${luaString (bindKeyString b)}, ${action}, ${luaTable { mouse = true; }})";

      renderMonitor =
        display:
        let
          name =
            if display.identifiers.description != null then
              "desc:${display.identifiers.description}"
            else
              display.output;
          fields = lib.filterAttrs (_: v: v != null) {
            output = name;
            mode = "${toString display.resolution.width}x${toString display.resolution.height}@${toString display.framerate}";
            inherit (display)
              position
              scale
              transform
              mirror
              vrr
              ;
            bitdepth = if display.colorDepth == 10 then 10 else null;
            cm = display.colorProfile;
            sdrbrightness = display.sdrBrightness;
            sdrsaturation = display.sdrSaturation;
          };
        in
        "hl.monitor(${luaTable fields})";

      renderWorkspace =
        monitorName: workspace:
        "hl.workspace_rule(${
          luaTable {
            inherit workspace;
            monitor = monitorName;
          }
        })";

      boolRuleEffects = [
        "float"
        "pin"
        "fullscreen"
        "immediate"
        "no_blur"
        "no_anim"
        "no_dim"
      ];

      vec2RuleEffects = [
        "move"
        "size"
        "max_size"
        "min_size"
      ];

      intRuleEffects = [
        "rounding"
        "border_size"
      ];

      floatRuleEffects = [
        "scrolling_width"
        "rounding_power"
      ];

      boolOn =
        v:
        builtins.elem v [
          "on"
          "1"
          "true"
          "yes"
        ];

      renderRuleEffect =
        name: arg:
        if builtins.elem name boolRuleEffects then
          boolOn arg
        else if builtins.elem name vec2RuleEffects then
          arg
        else if builtins.elem name intRuleEffects then
          luaNumberFromString arg
        else if builtins.elem name floatRuleEffects then
          luaNumberFromString arg
        else
          arg;

      renderWindowRule =
        spec:
        let
          parts = splitComma spec;
          ruleTokens = splitSpace (builtins.head parts);
          effectName = builtins.head ruleTokens;
          effectArg = lib.concatStringsSep " " (builtins.tail ruleTokens);
          matchParts = builtins.tail parts;
          match = builtins.listToAttrs (
            builtins.map (
              m:
              let
                tokens = splitSpace m;
                prop = builtins.head tokens;
                value = lib.concatStringsSep " " (builtins.tail tokens);
                key = lib.removePrefix "match:" prop;
              in
              lib.nameValuePair key (if key == "xwayland" then boolOn value else value)
            ) matchParts
          );
        in
        "hl.window_rule(${
          luaTable (
            {
              inherit match;
            }
            // {
              ${effectName} = renderRuleEffect effectName effectArg;
            }
          )
        })";

      render =
        settings: monitors:
        let
          get = n: settings.${n} or [ ];
          sections = renderConfig settings;
          curves = builtins.map renderCurve (get "bezier");
          animations = builtins.map renderAnimation (get "animation");
          binds = builtins.map renderBind (get "bind");
          mouseBinds = builtins.map renderMouseBind (get "bindm");
          rules = builtins.map renderWindowRule (get "windowrule");
          monitorCalls = builtins.map renderMonitor monitors;
          workspaceCalls = lib.concatLists (
            builtins.map (m: builtins.map (renderWorkspace m.output) m.workspaces) monitors
          );
        in
        lib.concatStringsSep "\n\n" (
          builtins.filter (s: s != "") (
            [ sections ]
            ++ curves
            ++ animations
            ++ binds
            ++ mouseBinds
            ++ rules
            ++ monitorCalls
            ++ workspaceCalls
          )
        );

      defaultSessionEnvironment = ''
        export XDG_SESSION_TYPE=wayland
        export XDG_CURRENT_DESKTOP=Hyprland
        export GDK_BACKEND=wayland,x11
        export CLUTTER_BACKEND=wayland
        export QT_QPA_PLATFORM="wayland;xcb"
        export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
        export RADV_TEX_ANISO=16
        export QT_AUTO_SCREEN_SCALE_FACTOR=1
        export QT_SCALE_FACTOR=1
        export GDK_SCALE=1
        export MOZ_ENABLE_WAYLAND=1
        export ELECTRON_OZONE_PLATFORM_HINT=wayland
        export NIXOS_OZONE_WL=1
      '';

      defaultHyprlandEnvironment = ''
        export HYPRCURSOR_THEME=Bibata-Modern-Amber
      '';
    in
    {
      options.desktops.hyprland = {
        enable = lib.mkEnableOption "Hyprland configuration";

        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.hyprland;
          defaultText = lib.literalExpression "pkgs.hyprland";
          description = "The Hyprland compositor package to install in the user profile.";
        };

        portalPackage = lib.mkOption {
          type = lib.types.nullOr lib.types.package;
          default = null;
          description = "The xdg-desktop-portal-hyprland package to install in the user profile.";
        };

        settings = lib.mkOption {
          type = lib.types.attrsOf lib.types.unspecified;
          default = { };
          description = "Hyprland settings rendered to hypr/hyprland.lua.";
        };

        extraConfig = lib.mkOption {
          type = lib.types.lines;
          default = "";
          description = "Raw Lua appended after the generated calls.";
        };

        xwayland = {
          enable = lib.mkEnableOption "XWayland" // {
            default = true;
          };
        };

        sessionEnvironment = lib.mkOption {
          type = lib.types.lines;
          default = defaultSessionEnvironment;
          description = "POSIX shell fragment sourced by uwsm for the session environment.";
        };

        hyprlandEnvironment = lib.mkOption {
          type = lib.types.lines;
          default = defaultHyprlandEnvironment;
          description = "POSIX shell fragment sourced by uwsm for compositor-specific variables.";
        };
      };

      config = lib.mkIf cfg.enable {
        packages = [
          cfg.package
        ]
        ++ lib.optional cfg.xwayland.enable pkgs.xwayland
        ++ lib.optional (cfg.portalPackage != null) cfg.portalPackage
        ++ [ pkgs.hyprpolkitagent ]
        ++ lib.optional (cfg.portalPackage != null) pkgs.xdg-desktop-portal;

        xdg.config.files."hypr/hyprland.lua".text =
          render cfg.settings (
            lib.mapAttrsToList (
              name: display: display // { output = name; }
            ) osConfig.freedpom.hardware.displays
          )
          + lib.optionalString (cfg.extraConfig != "") "\n${cfg.extraConfig}";

        xdg.config.files."uwsm/env".text = cfg.sessionEnvironment;
        xdg.config.files."uwsm/env-hyprland".text = cfg.hyprlandEnvironment;

        system.session.variables = {
          EDITOR = "nvim";
          TERMINAL = "foot";
          RADV_TEX_ANISO = "16";
        };
      };
    };
}
