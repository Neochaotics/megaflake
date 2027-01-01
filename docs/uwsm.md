# UWSM and Slices

The graphical session is started with `uwsm start`. Applications are launched
with `uwsm app`, using UWSM's nested graphical slices.

## Slice assignments

- `app-graphical.slice`: interactive applications launched through `uwsm app`.
- `background-graphical.slice`: `waybar`, `mako`, `hypridle`, `hyprsunset`,
  `hyprpaper`, `sunshine`, and `wivrn`.
- `session-graphical.slice`: PipeWire, WirePlumber, and the XDG desktop
  portals.
- `gaming.slice`: Steam and the games it launches. It is nested under
  `app-graphical.slice` with a higher CPU and I/O weight.

Non-graphical services such as `ssh-agent` stay outside the graphical slices.

## Fuzzel and launchers

Fuzzel prepends `uwsm app -s a --` to launched desktop entries. `iwmenu` and
Fuzzel itself are launched through `uwsm app -s a --` from the Hyprland Lua
configuration.

## Hyprland Lua commands

Custom commands live in the Hyprland Lua configuration rather than in a
separate helper package:

- `SUPER + R` launches Fuzzel.
- `SUPER + N` and `SUPER + SHIFT + N` drive Hyprsunset.
- `SUPER + ALT + G` focuses the `steam` workspace and starts Steam through
  `uwsm app -s gaming.slice -- steam` when no Steam window exists.
- Steam windows are placed on the `steam` workspace.
- Steam games (`steam_app_*`) are placed on the `G` workspace, focused with
  `SUPER + G`.

Steam is not an autostart program; it starts only when the Steam workspace is
opened.
