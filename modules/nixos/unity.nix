{
  outputs,
  config,
  lib,
  ...
}:
let
  cfg = config.sn0wm1x.unity;
in
{
  options.sn0wm1x.unity = {
    enable = lib.mkEnableOption "SN0WM1X Unity configurations";
  };

  config = lib.mkIf cfg.enable {
    systemd.tmpfiles.rules = [
      "d /opt/Unity 0755 kwa users -"
    ];

    home-manager = {
      sharedModules = [ outputs.homeManagerModules.unity ];
      users.kwa.sn0wm1x.unity.enable = true;
    };
  };
}
