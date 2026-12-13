# EDID blobs for nodachi

Dump the live monitor EDIDs with the `edid-dump` helper:

```bash
edid-dump /etc/nixos/hosts/buredo/nodachi/edid
```

It maps DRM connectors to i2c buses through `ddcutil detect`, reads the
base block plus every extension block (`i2ctransfer`), and writes `<OUT>.bin`
and a `<OUT>.txt` `di-edid-decode` report.

`hardware.nix` references `DP-2.bin` and `HDMI-A-1.bin` directly, installs them
through `hardware.display.edid.packages`, and emits:

```
drm.edid_firmware=DP-2:edid/DP-2.bin,HDMI-A-1:edid/HDMI-A-1.bin
video=DP-2:2560x1440@180e
```

The EDID files are copied into the initrd automatically by nixpkgs'
`modules-closure.sh`, so no `boot.initrd.extraFirmwarePaths` entry is needed.

## Editing

Use `wxedid` for manual edits and keep the `.txt` decode next to the blob as the
review artifact. Every patched blob must decode cleanly (`di-edid-decode`, no
checksum failures) before rebooting. Overrides only take effect on reboot,
because DRM reads them at connector probe time.

Keep the base block's PNP ID, product code, and serial unchanged unless the goal
is explicitly to change monitor identity.

## Provenance

Dumped 2026-12-08 with `edid-dump`; the shipped blobs are byte-identical to the
live monitors (no patching yet).

### DP-2 — `/dev/i2c-10` (AMDGPU DM aux hw bus 1), 384 bytes, 3 blocks

- LG ULTRAGEAR, serial `408BOPY0S704`, panel week 34/2024
- Base EDID 1.4, 10 bits per primary channel, DP interface
- CTA-861 rev 3: HDR static metadata (ST2084, 301.8 / 301.8 nits),
  AMD FreeSync vendor block, 2ch LPCM
- DisplayID 1.2: 2560x1440@179.96 preferred timing (719.55 MHz)
- Conformance: CTA VCDB/underscan quirk (vendor, unchanged)

### HDMI-A-1 — `/dev/i2c-7` (AMDGPU DM hw bus 3), 256 bytes, 2 blocks

- LG FULL HD, model 23519, serial `0x0003e5fc`, panel week 5/2024
- Base EDID 1.3, CTA-861 rev 3
- No HDR, no VRR, range 48-75 Hz, max dotclock 180 MHz
- Conformance: detailed-timing ordering quirk (vendor, unchanged)

`di-edid-decode`: libdisplay-info 0.4.0.

## Panel matching (DDC, no colorimeter)

Both panels run sRGB in SDR (`colorProfile = "srgb"`); HDR fullscreen still
switches DP-2 through `render:cm_auto_hdr`. This DDC baseline was applied
2026-12-08:

| VCP | DP-2 (bus 10) | HDMI-A-1 (bus 7) |
|---|---|---|
| `0x14` color preset | 6500 K | 6500 K |
| `0x10` brightness | 60 | 60 |
| `0x12` contrast | 70 | 70 |
| `0x16/18/1A` RGB gain | 50/50/50 | 50/50/50 |
| `0x87` sharpness | n/a | 50 |
| `0x6C/6E/70` RGB black | n/a | 50/50/50 |

```bash
for b in 10 7; do
  ddcutil --bus "$b" setvcp 0x14 0x05
  ddcutil --bus "$b" setvcp 0x10 60
  ddcutil --bus "$b" setvcp 0x12 70
  for v in 0x16 0x18 0x1a; do ddcutil --bus "$b" setvcp "$v" 50; done
done
for v in 0x87 0x6c 0x6e 0x70; do ddcutil --bus 7 setvcp "$v" 50; done
```

The HDMI unit rejects `setvcp 0x14 0x05` verification (`DDCRC_VERIFY`);
`--noverify` writes it and a readback confirms 6500 K. These values live in the
monitor, so no boot service is needed; `monitor-brightness` adjusts both panels.
