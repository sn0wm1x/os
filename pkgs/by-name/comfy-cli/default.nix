{
  lib,
  python3Packages,
  fetchPypi,
}:

python3Packages.buildPythonApplication (finalAttrs: {
  pname = "comfy-cli";
  version = "1.29.0";
  pyproject = true;

  src = fetchPypi {
    pname = "comfy_cli";
    inherit (finalAttrs) version;
    hash = "sha256-pKUoNQZa9k5Df7c/W3TYJyyLIOxYa0gIio90lJr6uRM=";
  };

  build-system = with python3Packages; [ setuptools ];

  # nixpkgs is a little ahead of (or behind) these pins.
  pythonRelaxDeps = [
    "blake3"
    "mixpanel"
    "semver"
  ];

  dependencies = with python3Packages; [
    blake3
    certifi
    charset-normalizer
    cookiecutter
    gitpython
    httpx
    imageio-ffmpeg
    mixpanel
    packaging
    pathspec
    posthog
    psutil
    pyyaml
    questionary
    requests
    rich
    ruff
    semver
    tomlkit
    typer
    typing-extensions
    uv
    websocket-client
  ];

  pythonImportsCheck = [ "comfy_cli" ];

  meta = {
    description = "Command line tool for installing and managing ComfyUI";
    homepage = "https://github.com/Comfy-Org/comfy-cli";
    license = lib.licenses.gpl3Only;
    mainProgram = "comfy";
  };
})
