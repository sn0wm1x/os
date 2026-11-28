{ pkgs, lib, ... }:
let
  home = "/persist/home/kwa";
  # Shared with the host. The image only runs as root, so whatever it wrote is
  # handed back to kwa periodically and when the container stops.
  shared = {
    "${home}/Documents/Training" = "/workspace/host";
    "${home}/.cache/huggingface" = "/workspace/.cache/huggingface";
  };
  chownShared = ''
    ${lib.getExe pkgs.findutils} ${lib.escapeShellArgs (lib.attrNames shared)} \
      -xdev -uid 0 -exec ${lib.getExe' pkgs.coreutils "chown"} -h kwa:users {} +
  '';
in
{
  services.ollama = {
    enable = true;
    package = pkgs.ollama-cuda;
    # sudo chown -R ollama:ollama /opt/ollama
    home = "/opt/ollama";
    user = "ollama";
    environmentVariables = {
      OLLAMA_ORIGINS = "*";
      OLLAMA_CONTEXT_LENGTH = "131072"; # 128K
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_KV_CACHE_TYPE = "q8_0";
    };
  };

  # https://unsloth.ai/docs/get-started/install/docker
  virtualisation.oci-containers.containers.unsloth = {
    # unsloth/unsloth:nightly-2026.11.26
    # Update: pick a new digest from https://hub.docker.com/r/unsloth/unsloth/tags
    image = "unsloth/unsloth@sha256:a3dac0478ff31c1f5d6a3c124f97b2724e0de982678fffe3757428009cf06eb0";
    ports = [
      "127.0.0.1:8000:8000" # Unsloth Studio
      "127.0.0.1:8888:8888" # JupyterLab (root shell in the container)
    ];
    volumes = lib.mapAttrsToList (host: container: "${host}:${container}") shared ++ [
      "triton-cache:/workspace/.cache/triton"
      "unsloth-studio:/opt/unsloth-studio"
      "unsloth-notebooks:/workspace/unsloth-notebooks"
    ];
    devices = [ "nvidia.com/gpu=all" ];
    extraOptions = [
      "--ipc=host"
      "--ulimit=memlock=-1:-1"
      "--ulimit=stack=67108864"
    ];
  };

  systemd.services.docker-unsloth = {
    postStop = lib.mkAfter chownShared;
    unitConfig.RequiresMountsFor = lib.attrNames shared;
  };

  systemd.services.unsloth-chown = {
    description = "Hand files written by the Unsloth container back to kwa";
    unitConfig.RequiresMountsFor = lib.attrNames shared;
    serviceConfig = {
      Type = "oneshot";
      Nice = 19;
      IOSchedulingClass = "idle";
    };
    script = chownShared;
  };

  systemd.timers.unsloth-chown = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "5min";
      OnUnitActiveSec = "5min";
    };
  };

  systemd.tmpfiles.rules = map (dir: "d ${dir} 0755 kwa users -") (lib.attrNames shared);

  # services.llama-cpp = {
  #   enable = true;
  #   package = pkgs.llama-cpp;
  #   settings = {
  #     model = "/persist/home/kwa/.cache/huggingface/hub/models--Qwen--Qwen3-Embedding-4B-GGUF/snapshots/f4602530db1d980e16da9d7d3a70294cf5c190be/Qwen3-Embedding-4B-Q4_K_M.gguf";
  #     embedding = true;
  #     pooling = "last";
  #     # On the GPU beside hyperqwen; its GPU_UTIL leaves room for this.
  #     n-gpu-layers = 99;
  #     flash-attn = "on";
  #     cache-type-k = "q8_0";
  #     cache-type-v = "q8_0";
  #     parallel = 4;
  #     ctx-size = 8192;
  #     batch-size = 2048;
  #     ubatch-size = 2048;
  #     threads = 16;
  #     host = "127.0.0.1";
  #     port = 11435;
  #   };
  # };

  # virtualisation.oci-containers.containers.hyperqwen = {
  #   image = "ghcr.io/syv-ai/hyperqwen:sha-f382342";
  #   cmd = [ "batch" ];
  #   ports = [ "127.0.0.1:18020:18020" ];
  #   volumes = [
  #     "/opt/hyperqwen/models:/app/models"
  #     "/opt/hyperqwen/cache:/cache"
  #   ];
  #   devices = [ "nvidia.com/gpu=0" ];
  #   environment = {
  #     HOME = "/cache";
  #     HF_HUB_DISABLE_XET = "1";
  #     HOST = "0.0.0.0";
  #     VLLM_API_KEY = "correcthorsebatterystaple";
  #     KV = "fp8";
  #     # Leave ~4 GiB of the 24 GiB card for the llama-cpp embedder.
  #     GPU_UTIL = "0.78";
  #     MAX_LEN = "65536";
  #     INT8_LAYERS = ".";
  #     PREFIX_CACHE = "1";
  #     FAST_VARIANT = "0";
  #     DFLASH2 = "0";
  #   };
  #   extraOptions = [ "--ipc=host" ];
  # };

  # systemd.tmpfiles.rules = [
  #   "d /opt/hyperqwen/models 0750 root root -"
  #   "d /opt/hyperqwen/cache 0750 root root -"
  # ];

  # virtualisation.oci-containers.containers.strata = {
  #   image = "ghcr.io/niko1221/strata:0.2.8-cuda13";
  #   ports = [ "127.0.0.1:11535:8080" ];
  #   volumes = [ "/opt/strata:/data" ];
  #   devices = [ "nvidia.com/gpu=0" ];
  #   environment = {
  #     API_KEY = "correcthorsebatterystaple";
  #     FAMILY = "qwen";
  #     MODEL = "IQ2_XS";
  #     CONTEXT = "256k";
  #     PARALLEL = "4";
  #     VISION = "cpu";
  #     KV = "int8";
  #     STRATA_SET = "kv-resident=32768 batch-mtp=on spec=4 adapt-async=1 pool-affinity=measure";
  #     TUNE = "quick";
  #   };
  #   extraOptions = [
  #     "--ulimit=memlock=-1:-1"
  #     "--shm-size=2g"
  #     "--stop-timeout=120"
  #   ];
  # };

  # systemd.tmpfiles.rules = [ "d /opt/strata 0750 root root -" ];
  # systemd.services.docker-strata.serviceConfig.Restart = lib.mkForce "always";
}
