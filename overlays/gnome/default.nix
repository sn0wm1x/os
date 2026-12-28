final: prev: {
  # gnomeExtensions = prev.gnomeExtensions // {
  #   # https://github.com/NixOS/nixpkgs/issues/587794
  #   paperwm = prev.gnomeExtensions.paperwm.overrideAttrs (old: rec {
  #     version = "51.0.0";
  #     src = final.fetchFromGitHub {
  #       owner = "paperwm";
  #       repo = "PaperWM";
  #       tag = "v${version}";
  #       hash = "sha256-m01roFOC/iGHWlKer6X/Qn+MWDl6NJ1YG0KPz3IiqH4=";
  #     };
  #   });
  # };
}
