{
  config,
  pkgs,
  lib,
  ...
}: {
  programs.nushell = {
    enable = true;
    loadSessionVariables = false;
    configFile.source = ./config.nu;
    envFile.source = ./env.nu;
  };
}
