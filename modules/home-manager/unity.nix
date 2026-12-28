{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.sn0wm1x.unity;

  unity-fhs = pkgs.writeShellScriptBin "unity-fhs" ''
    exec ${pkgs.unityhub.fhsEnv}/bin/unityhub-fhs-env "$@"
  '';

  unity-editor = pkgs.writeShellScriptBin "unity-editor" ''
    set -euo pipefail
    version="''${UNITY_VERSION:-2022.3.22f1}"
    editor="''${UNITY_EDITOR_PATH:-/opt/Unity/$version/Editor/Unity}"
    exec ${pkgs.unityhub.fhsEnv}/bin/unityhub-fhs-env "$editor" "$@"
  '';
in
{
  options.sn0wm1x.unity = {
    enable = lib.mkEnableOption "SN0WM1X Unity configurations";
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      unityhub
      alcom
      vrc-get
      unity-fhs
      unity-editor
    ];

    home.persistence."/persist".directories = [
      ".config/unityhub"
      ".config/unity3d"
      ".local/share/unity3d"
      ".cache/unity3d"
      ".local/share/VRChatCreatorCompanion"
    ];
  };
}
