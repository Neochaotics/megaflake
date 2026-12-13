_: {
  flake.modules.hjem.dolphin-emu =
    # Dolphin Emulator configuration.
    #
    # Like the other feature modules in this tree, importing this is what turns
    # it on; there is no `enable` option. The preset is derived from the
    # nixos-facter report and the freedpom display declarations instead of
    # hardcoding this host, so a 1080p or 4K machine gets a sensible scale too.
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      facter = lib.attrByPath [ "hardware" "facter" "report" ] { } osConfig;

      cpus = lib.attrByPath [ "hardware" "cpu" ] [ ] facter;
      cpu = if cpus == [ ] then { } else builtins.head cpus;
      cpuUnits = cpu.units or 2;

      graphicsCards = lib.attrByPath [ "hardware" "graphics_card" ] [ ] facter;
      hasGpu = graphicsCards != [ ];

      displays = lib.attrByPath [ "freedpom" "hardware" "displays" ] { } osConfig;
      hasDisplay = displays != { };
      displayValues = lib.attrValues displays;
      maxWidth = lib.foldl' (acc: d: lib.max acc (d.resolution.width or 640)) 0 displayValues;
      maxHeight = lib.foldl' (acc: d: lib.max acc (d.resolution.height or 528)) 0 displayValues;

      # Dolphin's 1x framebuffer is 640x528. 1440p lands on 4x, 1080p on 3x,
      # and 4K on 6x; the display definitions are the source of truth for the
      # panel size, since facter's EDID only reports the low fallback modes.
      irScale = lib.max 1 (lib.min 8 (lib.max (maxWidth / 640) (maxHeight / 528)));

      # MSAA costs bandwidth, so back it off at 6x and above.
      msaa =
        if !hasGpu then
          1
        else if irScale < 6 then
          4
        else
          2;

      # Async ubershaders are worthwhile once there are enough cores to keep up
      # with shader compilation; smaller CPUs get the safer hybrid mode.
      shaderCompilationMode = if cpuUnits >= 8 then 2 else 1;

      # Dolphin parses `True`/`False`, while Nix's toString renders booleans as
      # `1` and the empty string (which would make every `false` unparseable).
      ini = pkgs.formats.ini {
        mkKeyValue =
          key: value:
          "${key} = ${if builtins.isBool value then (if value then "True" else "False") else toString value}";
      };

      settings = {
        Core = {
          GFXBackend = "Vulkan";
          CPUThread = cpuUnits >= 4;
          DSPHLE = true;
        };

        DSP.Backend = "Cubeb";

        Display = {
          Fullscreen = hasDisplay;
          FullscreenDisplayRes = "Auto";
        };

        Interface.ConfirmStop = true;

        General = {
          ISOPaths = 1;
          ISOPath0 = "/games/roms/wii";
        };

        Analytics = {
          Enabled = false;
          # Suppress the first-run telemetry prompt; do not phone home.
          PermissionAsked = true;
        };
      };

      graphics = {
        Hardware.VSync = hasDisplay;

        Settings = {
          InternalResolution = irScale;
          MSAA = msaa;
          SSAA = false;
          AspectRatio = 0; # Auto (correct 4:3/16:9 pillarboxing)
          ShaderCompilationMode = shaderCompilationMode;
          WaitForShadersBeforeStarting = false;
          FastDepthCalc = true;
          BackendMultithreading = true;
          # The Henriko 4K pack is installed in Load/Textures/GPV.
          HiresTextures = true;
          CacheHiresTextures = true;
        };

        # 4 == force 16x, -1 == driver default.
        Enhancements.MaxAnisotropy = if hasGpu then 4 else -1;

        Hacks = {
          EFBAccessEnable = false;
          BBoxEnable = false;
          EFBToTextureEnable = true;
          XFBToTextureEnable = true;
          DeferEFBCopies = true;
          SkipDuplicateXFBs = true;
          EarlyXFBOutput = true;
          EFBScaledCopy = true;
          FastTextureSampling = true;
          VertexRounding = false;
          ImmediateXFBEnable = false;
          EFBEmulateFormatChanges = false;
        };
      };
    in
    {
      packages = [ pkgs.dolphin-emu ];

      xdg.config.files = {
        "dolphin-emu/Dolphin.ini".source = ini.generate "Dolphin.ini" settings;
        "dolphin-emu/GFX.ini".source = ini.generate "GFX.ini" graphics;
      };
    };

  flake.modules.nixos.dolphin-emu =
    # Install Dolphin's udev rules so the GameCube adapter and Wii remotes get
    # `uaccess` permissions for the seat user, and keep the ROM library path
    # present on the secondary disk.
    { pkgs, ... }:
    {
      services.udev.packages = [ pkgs.dolphin-emu ];
      systemd.tmpfiles.rules = [ "d /games/roms/wii 0755 quinno users -" ];
    };
}
