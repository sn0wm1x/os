{
  pkgs,
  lib,
  inputs,
  # outputs,
  ...
}:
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

  # hfHub = "${home}/.cache/huggingface/hub";
  # Download by hand into the shared cache (as kwa, `hf download <repo> <files>`);
  # ComfyUI follows whatever snapshot each repo's main points at on start.
  # comfyModels = {
  #   # hf download Comfy-Org/Krea-2 diffusion_models/krea2_turbo_int8_convrot.safetensors \
  #   #   text_encoders/qwen3vl_4b_int8_convrot.safetensors vae/qwen_image_vae.safetensors
  #   "Comfy-Org/Krea-2" = {
  #     diffusion_models = "diffusion_models";
  #     text_encoders = "text_encoders";
  #     vae = "vae";
  #   };
  #   # hf download lvladikov/Krea2-Turbo-Distill-4step-LoRA \
  #   #   krea2_turbo_4step_rank_64_lora_comfyui.safetensors krea2_turbo_4step_lora_t2i.json
  #   "lvladikov/Krea2-Turbo-Distill-4step-LoRA".loras = ".";
  # };
  # hfSnapshot =
  #   repo:
  #   let
  #     dir = "${hfHub}/models--${lib.replaceStrings [ "/" ] [ "--" ] repo}";
  #   in
  #   "${dir}/snapshots/$(cat ${dir}/refs/main)";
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

  # https://huggingface.co/lvladikov/Krea2-Turbo-Distill-4step-LoRA
  # Krea 2 Turbo, INT8 ConvRot DiT and text encoder + 4-step LoRA, at
  # http://127.0.0.1:8188. Open the "krea2-turbo-int8-4step" workflow.
  # services.comfyui = {
  #   enable = true;
  #   extraArgs = [ "--extra-model-paths-config=/var/lib/comfyui/extra_model_paths.yaml" ];
  # };

  # `comfy run --workflow <api.json>` talks to the server above.
  # environment.systemPackages = [ outputs.packages.${pkgs.stdenv.hostPlatform.system}.comfy-cli ];

  # systemd.services.comfyui = {
  #   unitConfig.RequiresMountsFor = [ hfHub ];
  #   # Snapshot symlinks point into ../../blobs, so expose the whole hub.
  #   serviceConfig.BindReadOnlyPaths = [ hfHub ];
  #   preStart = lib.mkAfter (
  #     ''
  #       yaml=/var/lib/comfyui/extra_model_paths.yaml
  #       : > "$yaml"
  #     ''
  #     + lib.concatStrings (
  #       lib.imap0 (i: repo: ''
  #         if [[ -f ${hfHub}/models--${lib.replaceStrings [ "/" ] [ "--" ] repo}/refs/main ]]; then
  #           {
  #             echo ${lib.escapeShellArg "hf${toString i}:"}
  #             echo "  base_path: ${hfSnapshot repo}"
  #             ${lib.concatStrings (
  #               lib.mapAttrsToList (k: v: ''
  #                 echo ${lib.escapeShellArg "  ${k}: ${v}"}
  #               '') comfyModels.${repo}
  #             )}
  #           } >> "$yaml"
  #         fi
  #       '') (lib.attrNames comfyModels)
  #     )
  #     + ''

  #       # The upstream workflow, pointed at the INT8 builds.
  #       lora=${hfHub}/models--lvladikov--Krea2-Turbo-Distill-4step-LoRA
  #       if [[ -f $lora/refs/main ]]; then
  #         workflow=$lora/snapshots/$(cat "$lora/refs/main")/krea2_turbo_4step_lora_t2i.json
  #         if [[ -f $workflow ]]; then
  #           mkdir -p /var/lib/comfyui/user/default/workflows
  #           sed -e 's/"krea2_turbo_bf16.safetensors"/"krea2_turbo_int8_convrot.safetensors"/' \
  #             -e 's/"qwen3vl_4b_bf16.safetensors"/"qwen3vl_4b_int8_convrot.safetensors"/' \
  #             "$workflow" > /var/lib/comfyui/user/default/workflows/krea2-turbo-int8-4step.json
  #         fi
  #       fi
  #     ''
  #   );
  # };

  environment.persistence."/persist".directories = [
    {
      directory = "/var/lib/comfyui";
      user = "comfyui";
      group = "comfyui";
      mode = "0700";
    }
  ];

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

  systemd.services.naiveproxy = {
    description = "NaiveProxy";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    wantedBy = [ "network-online.target" ];
    serviceConfig = {
      LoadCredential = "config.json:/opt/naive.json";
      ExecStart = "${lib.getExe inputs.sn0wm1x.packages.${pkgs.system}.naiveproxy} %d/config.json";
      Restart = "on-failure";
      RestartSec = "3s";
      DynamicUser = true;
    };
  };

  systemd.services.dae = {
    after = [ "naiveproxy.service" ];
    wants = [ "naiveproxy.service" ];
  };

  services.dae = {
    enable = true;
    config = ''
      global {
        wan_interface: auto
        log_level: info
        auto_config_kernel_parameter: true
        dial_mode: domain
        fallback_resolver: '223.5.5.5:53'
      }

      node {
        naive: 'socks5://127.0.0.1:10888'
      }

      dns {
        ipversion_prefer: 4
        upstream {
          alidns: 'https://223.5.5.5:443/dns-query'
          googledns: 'https://8.8.8.8:443/dns-query'
        }
        routing {
          request {
            qname(geosite:cn, geosite:private, suffix:010032.xyz) -> alidns
            fallback: googledns
          }
        }
      }

      group {
        proxy {
          policy: fixed(0)
        }
      }

      routing {
        pname(naive, naiveproxy) -> must_direct
        pname(NetworkManager) -> direct

        dip(224.0.0.0/3, 'ff00::/8') -> direct
        dip(geoip:private) -> direct
        dport(123) -> direct

        domain(geosite:cn) -> direct
        dip(geoip:cn) -> direct

        l4proto(udp) -> block

        fallback: proxy
      }
    '';
  };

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
