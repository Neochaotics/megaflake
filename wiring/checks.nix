{
  inputs,
  ...
}:
{
  perSystem = {
    checks.nodachi-system = inputs.self.nixosConfigurations.nodachi.config.system.build.toplevel;
  };
}
