# Manual Handoff

Steps that require the operator, hardware, or a live deployment.

## Before switching a generation

1. Confirm the replacement login path for `quinno` exists and can be tested
   from the console. The committed password hash must be removed after that
   path works, and the password must be rotated.
1. Review the pending network policy: DNSSEC and the private zone, NetBird
   enrollment, Sunshine access, and the firewall path for Moonlight.
1. Confirm backup destinations and credentials are available.
1. Test the new generation with `nixos-rebuild build` and keep the previous
   generation for rollback.
1. Apply with `nixos-rebuild switch` only when the console is reachable.

## Hardware checks after applying

- Webcam controls on boot and after replug.
- Both displays, EDID firmware, resolution, rotation, and HDR.
- DDC and sysfs brightness controls.
- GPU fan curve, power cap, and thermal profile switching.
- Audio routing, microphone, and OBS capture.
- Suspend, resume, screen lock, and Wayland session restart.
- Sunshine pairing and Moonlight streaming.
- Steam, VR, and game launches.
- Model download, cancellation, and restart recovery.
- SSH client authentication with the agent and security key after the
  environment change.

## Reimage work

Do not start until the operator has a tested backup and recovery path.

1. Implement and prove encrypted bcachefs with TPM2 or FIDO2 unlock and a
   tested recovery key.
1. Add a Secure Boot path for the selected bootloader and sign the kernel,
   initrd, and required out-of-tree modules.
1. Prove the disk layout, first boot, rollback, and restore in a VM or on a
   spare disk.
1. Reimage with the freedpom installer, restore user data, and verify every
   service before retiring the old installation.

## Still blocked by policy or inputs

- Secret storage and password rotation.
- NetBird enrollment and remote access policy.
- DNS validation and private-zone trust.
- Backup credentials and observability endpoints.
- Interactive shell code boundary.
- Paseo replacement and phone control.
