{
  pkgs,
  lib,
  config,
  ...
}: {
  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "usb_storage"
    "usbhid"
    "thunderbolt"
    "sdhci_pci"
    "sd_mod"
  ];
  fileSystems."/" = {
    device = "/dev/mapper/luks-06b9a610-32df-4506-8f3c-ea15a6c11a3e";
    fsType = "ext4";
    options = ["noatime"];
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/FB70-07B8";
    fsType = "vfat";
    options = [
      "fmask=0022"
      "dmask=0022"
    ];
  };
  boot.initrd.luks.devices."luks-06b9a610-32df-4506-8f3c-ea15a6c11a3e" = {
    device = "/dev/disk/by-uuid/06b9a610-32df-4506-8f3c-ea15a6c11a3e";
    allowDiscards = true;
    bypassWorkqueues = true;
  };

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

  # Laptop battery runtime PM + faster lid holdoff after resume
  dreamingoptimal.optimization.battery.enable = true;
  services.logind.settings.Login.HoldoffTimeoutSec = "10s";

  environment.systemPackages = with pkgs; [nrfutil];
  nixpkgs.config.segger-jlink.acceptLicense = true;

  # Enable CUDA support scoped exclusively to the RTX 4060 Max-Q (AD107M, SM 8.9).
  # Avoid global rocmSupport: no binary cache covers ROCm-tainted closures broadly.
  nixpkgs.config.cudaSupport = true;
  nixpkgs.config.cudaCapabilities = ["8.9"];
  nixpkgs.config.cudaForwardCompat = false;

  # TODO: Remove UCX overlay once UCX 1.21.0 GDAKI build issue is fixed upstream
  # or patched in nixpkgs. See https://github.com/openucx/ucx/issues/11591
  nixpkgs.overlays = [
    (final: prev: {
      # SEGGER requires a license-acceptance POST. curl rejects POST with
      # fetchurl's resume flags ("HTTP upload cannot be resumed"). Keep the
      # upstream URL/hash and disable resume only for this package's fetches.
      segger-jlink = prev.segger-jlink.override {
        fetchurl = args: (prev.fetchurl args).overrideAttrs (old: {
          builder = prev.writeText "segger-fetchurl-no-resume.sh" (
            builtins.replaceStrings ["--continue-at -" "-C -"] ["" ""]
            (builtins.readFile old.builder)
          );
        });
      };
      segger-jlink-headless = final.segger-jlink.override {headless = true;};

      ucx = prev.ucx.overrideAttrs (old: {
        configureFlags =
          (old.configureFlags or [])
          ++ [
            "--without-gda"
          ];
        postPatch =
          (old.postPatch or "")
          + ''
            rm -f src/uct/ib/mlx5/gdaki/*.c
            rm -f src/uct/ib/mlx5/gdaki/*.cuh
            rm -f src/uct/ib/mlx5/gdaki/*.h
            rm -rf src/uct/ib/mlx5/gdaki/gpunetio/
            cat > src/uct/ib/mlx5/gdaki/Makefile.am <<'MKEOF'
            # Intentionally empty - GDAKI disabled (missing DOCA gpunetio headers)
            EXTRA_DIST =
            MKEOF
          '';
      });
    })
  ];

  boot.kernelModules = ["kvm-amd"];
  boot.kernelParams = [
    "nvidia.NVreg_PreserveVideoMemoryAllocations=1"
    # AMD panel flicker fixes
    "amdgpu.dcdebugmask=0x410"
    "amdgpu.abmlevel=0"
    "amdgpu.dcfeaturemask=0x2"
  ];

  hardware.nvidia-container-toolkit.enable = true;

  hardware.graphics = {
    enable = true;
  };

  services.xserver.videoDrivers = [
    "nvidia"
    "amdgpu"
  ];

  # asusctl
  services.asusd = {
    enable = true;
  };

  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;
    powerManagement.finegrained = true;
    open = true;
    nvidiaSettings = false;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  hardware.keyboard.qmk.enable = true;
  services.udev.packages = with pkgs; [
    nrf-udev
    pkgs.keychron-udev-rules
  ];

  # Keychron Q6 Pro + Saleae (HID autosuspend fix lives in dreamingoptimal.optimization.battery)
  services.udev.extraRules = ''
    # Keychron Q6 Pro - world read/write for WebHID browser access
    KERNEL=="hidraw*", ATTRS{idVendor}=="3434", ATTRS{idProduct}=="0660", MODE="0666", GROUP="plugdev", TAG+="uaccess"
    # Saleae Logic analyzers
    SUBSYSTEM=="usb", ATTR{idVendor}=="0925", ATTR{idProduct}=="3881", MODE="0666"
    SUBSYSTEM=="usb", ATTR{idVendor}=="21a9", MODE="0666"
  '';

  # Actual PCI bus IDs on tuna (65:00.0 = 101 RTX 4060 Max-Q, 66:00.0 = 102 Radeon 890M)
  hardware.nvidia.prime = {
    offload = {
      enable = true;
      enableOffloadCmd = true;
    };
    nvidiaBusId = "PCI:101:0:0";
    amdgpuBusId = "PCI:102:0:0";
  };

  # Keep only the no-gpu specialisation for maximum battery/travel (avoids 4x eval overhead)
  specialisation = {
    no-gpu.configuration = {
      system.nixos.tags = ["no-gpu"];
      boot.extraModprobeConfig = ''
        blacklist nouveau
        options nouveau modeset=0
      '';
      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x0c0330", ATTR{power/control}="auto", ATTR{remove}="1"
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x0c8000", ATTR{power/control}="auto", ATTR{remove}="1"
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x040300", ATTR{power/control}="auto", ATTR{remove}="1"
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x03[0-9]*", ATTR{power/control}="auto", ATTR{remove}="1"
      '';
      boot.blacklistedKernelModules = [
        "nouveau"
        "nvidia"
        "nvidia_drm"
        "nvidia_modeset"
      ];
    };
  };
}
