# State Ownership

What the tree owns and what must stay outside it.

## Configuration owned by Nix

- NixOS and Hjem files, including Hyprland, Waybar, Firefox policy, SSH client
  settings, shell startup files, and desktop service units.
- The LACT YAML loaded from `/nix/store` through `/etc/lact/config.yaml`.
- The model catalog and pinned model manifest in `system/models/store.nix`.
- Display EDID packages and kernel parameters in `system/desktop/displays.nix`.
- Webcam control values in the systemd unit configuration.

## Secrets not stored in the repository

- The user password hash and any replacement login credential.
- SSH private keys and security-key PINs.
- LUKS passphrases or recovery keys.
- NetBird enrollment credentials and private machine state. The two client
  instances use separate agenix secrets and state directories: buredo on
  `wt0`, bigmonkey on `wt1`.
- Sunshine pairing keys and client credentials.
- Model-provider API keys.
- Backup repository credentials.

The repository may name the runtime path or secret provider. It must not
contain the value.

## User data

- Browser profiles, game saves, documents, media, and project checkouts.
- Application state that cannot be regenerated, including Hjem state that is
  intentionally preserved across generations.

These need backup and restore procedures, not Nix declarations.

## Rebuildable state

- The private model store contents. The pinned manifest and hashes are the
  source of truth; the reconciler recreates the trees.
- Caches, thumbnail stores, font caches, and compiled shader caches.
- Generated wallpaper and EDID firmware packages.

## Known temporary exceptions

- Paseo data and its relay stay local while Paseo is on the backburner.
- NetBird enrollment is temporarily UI-driven until the two agenix setup keys
  are provisioned; the automatic login units are disabled until then.
- iwd wireless profiles live in `/var/lib/iwd`; wireless credentials are not
  declared in Nix until they move to agenix.
- The router remains the DNS resolver and owns DoH and DNSSEC split trust.
- The current user password hash remains in the repository until a secret-backed
  login path is provisioned and the password is rotated.
- Sunshine configuration is still editable through its UI until the network
  access policy and pairing workflow are decided.
