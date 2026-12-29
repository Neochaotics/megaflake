# Local Threat Model

This is a single-user workstation. The network is untrusted unless the
connection is authenticated; the local user session is not treated as root.

## Protections in the tree

- Inbound SSH server disabled. SSH client disables agent forwarding and hashes
  known hosts.
- Secrets are not stored in modules. Runtime credentials must come from the
  operator's secret path.
- No custom shell automation remains for service startup, model download,
  webcam control, display tools, or build helpers. Operational helpers are
  compiled binaries.
- Long-running local services use restart backoff, start limits, stop
  timeouts, and filesystem or process sandboxing.
- LACT configuration is read-only from the store.
- NetBird runs as two separate clients: buredo on `wt0` and bigmonkey on
  `wt1`. Forwarding between the two interfaces is dropped so the workstation
  cannot bridge the meshes.
- The Wi-Fi radio starts off. `radio-mode` gives only the `radio` group a
  socket to switch between off, station, and VR AP modes; only one owner can
  run at a time.
- The NetBird per-client UI remains enabled as a temporary exception until
  the agenix setup keys are provisioned. Automatic login units stay disabled
  until then.
- Nix-mineral provides the base hardening preset; workstation deviations are
  explicit in `system/hardening/workstation.nix`.

## Known gaps

- The user password hash remains committed until a replacement login path is
  provisioned and the password is rotated.
- DNSSEC split trust is owned by the router's Unbound instance. The
  workstation forwards only to the router and NetBird DNS, with public
  fallback resolvers removed.
- Sunshine opens firewall ports and uses `capSysAdmin` until the network path
  is moved to an authenticated path with least privilege.
- Paseo remains a temporary local service with its current relay setting.
- No central metrics or alert delivery is wired. Only journald output and
  systemd unit state exist today.
- Full-disk encryption uses the current LUKS setup; the bcachefs reimage and
  Secure Boot work are not complete.
- Backup and restore are not automated.
- Interactive shell configuration and user data are outside this threat model
  until their ownership policy is settled.
