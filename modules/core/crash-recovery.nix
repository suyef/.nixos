{...}: {
  # CachyOS kernels build with CONFIG_EFI_VARS_PSTORE_DEFAULT_DISABLE=y, so
  # without this the EFI backend never stores panic logs for systemd-pstore.
  boot.kernelParams = ["efi_pstore.pstore_disable=0"];

  systemd.services.systemd-pstore.enable = true;

  systemd.settings.Manager.RuntimeWatchdogSec = "60s";
}
