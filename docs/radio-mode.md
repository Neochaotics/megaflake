# Radio Modes

`nodachi` has one Wi-Fi radio, `wlp14s0`. `iwd` station mode and the VR
`hostapd` access point cannot own it at the same time.

`radio-mode` is a root controller with a group-controlled Unix socket. It
disables automatic startup of `iwd`, `hostapd`, and `dnsmasq`, then owns their
lifecycle.

## Commands

```text
radio-mode off
radio-mode wifi
radio-mode vr-ap
radio-mode toggle
radio-mode status
```

`toggle` cycles `off -> wifi -> vr-ap -> off`.

## Modes

- `off`: stops all three services, masks `iwd` at runtime, brings the link
  down, and rfkill-blocks Wi-Fi. This is the boot default. Bluetooth is not
  changed.
- `wifi`: stops the access point and DHCP/DNS, unmasks and starts `iwd`, and
  leaves the link to station mode.
- `vr-ap`: stops and runtime-masks `iwd`, puts the link in managed mode, then
  starts `hostapd` and `dnsmasq`.

The `radio` group can use the socket. `quinno` is a member.
