{
  config,
  inputs,
  lib,
  outputs,
  ...
}:
{
  nixpkgs.config.allowUnfree = true;
  # TODO: remove this
  nixpkgs.config.permittedInsecurePackages = [ "pnpm-10.29.2" ];
  nixpkgs.overlays = [
    # Use llm-agents' pinned nixpkgs so its binary cache can be reused.
    # Must come before outputs.overlays, which bump packages in it.
    (final: _: {
      llm-agents = inputs.llm-agents.packages.${final.stdenv.hostPlatform.system};
    })
  ]
  ++ builtins.attrValues outputs.overlays
  ++ [
    # https://github.com/nix-community/nix-vscode-extensions#overlay
    inputs.nix-vscode-extensions.overlays.default
  ];

  programs.nh = {
    enable = true;
    clean.enable = true;
    clean.extraArgs = "--keep-since 7d --keep 3";
    flake = "/persist/home/kwa/.os";
  };

  # This will add each flake input as a registry
  # To make nix3 commands consistent with your flake
  nix.registry = (lib.mapAttrs (_: flake: { inherit flake; })) (
    (lib.filterAttrs (_: lib.isType "flake")) inputs
  );
  # This will additionally add your inputs to the system's legacy channels
  # Making legacy nix commands consistent as well, awesome!
  nix.settings.nix-path = [ "/etc/nix/path" ];
  environment.etc = lib.mapAttrs' (name: value: {
    name = "nix/path/${name}";
    value.source = value.flake;
  }) config.nix.registry;
}
