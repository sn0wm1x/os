# Local bumps for packages from github:numtide/llm-agents.nix.
# Reuses upstream definitions and only swaps version and hashes.
final: prev:
let
  # inherit (final) lib;

  # t3code =
  #   let
  #     version = "0.1.13";
  #     hashes = {
  #       src = "sha256-Frk9YQmkR5MrIo0+eMmYqFkit/Y2tf3JkOXy1c6srbs=";
  #       pnpmDeps = "sha256-8MrqLkOu5wjprmkhZieZT+ZV/3D/azIPiJoFccoVFWQ=";
  #       t3code-resource-monitor = "sha256-QartZALjE2BxgfKcV3CJjtG6oSNE/Vcbz2ESx1UrRbk=";
  #       t3code-hyprland-snap-shot = "sha256-oki1DAzUJ/8YIFhaJlw2wOukiQMcAaexdJqxDcFXFW4=";
  #       t3code-kde-snap-shot = "sha256-ZbetrRAvnNLLS51IwR9xLb1NhnpFQB4J1ahn4CthJy0=";
  #     };
  #     upstream = prev.llm-agents.t3code;

  #     # src / pnpmDeps / Rust subpackages are let-bound in upstream's unwrapped.nix,
  #     # so patch the fetchers they are built with instead of the derivation itself.
  #     unwrapped =
  #       (upstream.unwrapped.override (old: {
  #         fetchFromGitHub =
  #           args:
  #           old.fetchFromGitHub (
  #             args
  #             // lib.optionalAttrs (args.repo == "t3code") {
  #               tag = "v${version}";
  #               hash = hashes.src;
  #             }
  #           );
  #         fetchPnpmDeps =
  #           args:
  #           old.fetchPnpmDeps (
  #             args
  #             // {
  #               inherit version;
  #               hash = hashes.pnpmDeps;
  #             }
  #           );
  #         rustPlatform = old.rustPlatform // {
  #           buildRustPackage =
  #             args:
  #             old.rustPlatform.buildRustPackage (
  #               args
  #               // {
  #                 inherit version;
  #                 cargoHash = hashes.${args.pname};
  #               }
  #             );
  #         };
  #       })).overrideAttrs
  #         (old: {
  #           inherit version;
  #           __intentionallyOverridingVersion = true;
  #           # Release tags don't bump package.json; upstream stamps the version here.
  #           preBuild =
  #             let
  #               stamp = v: "update-release-package-versions.ts ${v}";
  #             in
  #             assert lib.hasInfix (stamp upstream.version) old.preBuild;
  #             builtins.replaceStrings [ (stamp upstream.version) ] [ (stamp version) ] old.preBuild;
  #           meta = old.meta // {
  #             changelog = "https://github.com/pingdotgg/t3code/releases/tag/v${version}";
  #           };
  #         });
  #   in
  #   lib.warnIf (lib.versionAtLeast upstream.version version)
  #     "overlays/llm-agents: upstream t3code is ${upstream.version}, remove the local bump to ${version}"
  #     (upstream.override { t3code-unwrapped = unwrapped; });
in
{
  # llm-agents = prev.llm-agents // {
  #   inherit t3code;
  # };
}
