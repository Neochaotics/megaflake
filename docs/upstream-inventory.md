# Upstream Inventory

Where each local module should go before `nodachi` moves into the main
freedpom flake. Paseo is backburner work and is not an upstream candidate.

## Use existing freedpom modules

These aspects come from the freedpom input and are not local copies:

- `ananicy`
- `desktop-hyprland-portal`
- `locale`
- `nix-daemon`
- `nix-mineral`
- `ntpd`
- `performance`
- `pipewire`
- `security-access`
- `steam`
- `tcp-tuning`
- `vr`
- `vr-ap`
- `zram`

`system/network/tcp-tuning.nix` is a local overlay for workstation-only sysctl
values, not a replacement for freedpom's module.

## Upstream candidates

Move these only after they meet the local cleanup rules.

| Module | State |
| --- | --- |
| `system/desktop/rocm.nix` | Ready after review and host-independent tests. |
| `system/desktop/displays.nix` | Shell helpers replaced with compiled tools; display data still needs module cleanup. |
| `system/desktop/webcam.nix` | Shell one-shot replaced with a Go reconciler. |
| `_packages/display-tools` | Go EDID and brightness tools. |
| `_packages/bench-gpu` | Go GPU benchmark runner. |
| `_packages/desktop-commands` | Compiled helpers for session commands previously chained through a shell. |
| `_packages/install-tree` | Compiled file-tree builder for derivations. |
| `_packages/firefox-search-build` | Compiled Firefox search-data builder. |
| `_packages/svg-render` | Compiled SVG wallpaper renderer. |
| `_packages/webcam-controls` | Go webcam reconciler. |
| `_packages/model-store-reconcile` | Go private model-store reconciler. |
| `_packages/radio-mode` | Go Wi-Fi mode controller for station, VR AP, and off. |
| `system/models/store.nix` | Reconciler wiring; module still needs tests and cleanup. |
| `system/ai/local-llm.nix` | Needs configuration review and tests. |
| `system/ai/opencode-local.nix` | Depends on the model store and local endpoint access policy. |
| `system/desktop/lact.nix` | Reads a read-only config from the store; local admin control still needs removal. |
| `system/desktop/sunshine` settings in `host.nix` | Not ready: UI-managed configuration, firewall opening, and `capSysAdmin` remain. |
| `system/desktop/hypridle.nix`, `hyprsunset.nix`, `waybar.nix` | Large home-manager ports; review and split before moving. |
| `system/home/*` | Large ports; keep local until shell configuration and tests are settled. |
| `system/opencode/paseo.nix` | Excluded. Paseo stays local and untouched for now. |

## Local only

- `system/network/workstation.nix`: local workstation DNS, iwd, iwmenu, and NetBird settings.
- `hosts/buredo/nodachi/gpu.nix`: hardware tuning and LACT profile data at stock voltage.
- `hosts/buredo/nodachi/hardware.nix`, `disks.nix`: host hardware data.
- `hosts/buredo/nodachi/hjem.nix`: remaining fonts, packages, and service
  units; `hjem-hyprland.nix`, `hjem-user.nix`, `hjem-rum.nix`, and
  `hjem-waybar.nix` hold the split feature config.
- `system/network/tcp-tuning.nix`: local sysctl overlay.
- `system/desktop/uwsm-session.nix`: local copy differs from upstream; reconcile after local cleanup.
- `system/boot/loader.nix`, `quiet.nix`: bootloader choice stays until the reimage.

## Removed or pending

- Inbound SSH server module removed.
- Stale `PLAN.md` moved to `docs/benchmarks/2026-08-26-gpu-thermal.md`.
- Password hash still needs a secret-backed replacement and password rotation.
- Interactive shell modules still generate shell initialization; decide before
  moving any shell-related module.
- LACT configuration, Sunshine state, and host service monitoring still need
  the declarative and zero-trust work listed in the plan.
