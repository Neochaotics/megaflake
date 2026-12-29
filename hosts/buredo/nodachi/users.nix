{
  configurations.nixos.nodachi.module =
    { pkgs, ... }:
    {
      users.users.quinno = {
        isNormalUser = true;
        uid = 1000;
        description = "Quinn";
        home = "/home/quinno";
        shell = pkgs.zsh;
        ignoreShellProgramCheck = true;
        hashedPassword = "$6$7RtObJM7MF7ADdlg$U7c5dOnR56Iigh2MafbA4VLY0IBbSS4dkOU6AmpMDFyr.XSLuSxL2HJWiYoml.WprP23p9JGqnKXPbwQxgrJD/";
        extraGroups = [
          "dialout"
          "gamemode"
          "i2c"
          "wheel"
        ];
        openssh.authorizedKeys.keys = [
          "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAICU1ToHVRo5curH9yPzJPhRsf2FkqKMtroVtojTJ6IOZAAAACnNzaDpzaGluanU= slaw_dormitory861@aleeas.com"
        ];
      };
    };
}
