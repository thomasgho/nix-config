# NVIDIA driver. Each machine selects its driver branch and, for hybrid
# graphics, the GPU bus IDs used for PRIME offload.
{ config, lib, ... }:
let
  cfg = config.nixcfg.nvidia;
in
{
  options.nixcfg.nvidia = {
    enable = lib.mkEnableOption "the NVIDIA driver";
    package = lib.mkOption {
      type = lib.types.str;
      default = "stable";
      description = "Attribute of nvidiaPackages; cards older than RTX 20 need a legacy branch.";
    };
    open = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Use the open kernel modules (RTX 20 series and newer).";
    };
    prime = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        intelBusId = "PCI:0:2:0";
        nvidiaBusId = "PCI:1:0:0";
      };
      description = "GPU bus IDs for render offload on a machine with hybrid graphics.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.graphics.enable = true;
    hardware.nvidia = {
      modesetting.enable = true;
      open = cfg.open;
      package = config.boot.kernelPackages.nvidiaPackages.${cfg.package};
      powerManagement.enable = true;
      prime = lib.mkIf (cfg.prime != { }) (
        cfg.prime
        // {
          offload.enable = true;
          offload.enableOffloadCmd = true;
        }
      );
    };

    # Without this profile niri holds on to video memory (niri wiki, "Nvidia").
    environment.etc."nvidia/nvidia-application-profiles-rc.d/50-niri.json".text = builtins.toJSON {
      rules = [
        {
          pattern = {
            feature = "procname";
            matches = "niri";
          };
          profile = "Limit Free Buffer Pool On Wayland Compositors";
        }
      ];
      profiles = [
        {
          name = "Limit Free Buffer Pool On Wayland Compositors";
          settings = [
            {
              key = "GLVidHeapReuseRatio";
              value = 0;
            }
          ];
        }
      ];
    };
  };
}
