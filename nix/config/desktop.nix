{
  config,
  pkgs,
  user,
  ...
}: {
  programs.hyprland.enable = true;
  xdg.portal.enable = true;

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  services.xserver.videoDrivers = ["nvidia"];
  hardware.nvidia = {
    modesetting.enable = true;
    open = true;
    nvidiaSettings = true;
    powerManagement.enable = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  # --- GPU stability / freeze forensics -------------------------------------
  # BIOS 0802 left BAR1 at 256 MiB against 16 GB of VRAM, starving the driver
  # (NVRM pBar1VaInfo OOM) which killed Chrome's GPU process and froze the
  # desktop. Fixed in BIOS 3101 via Above 4G Decoding + Re-Size BAR = Auto.
  # Check it still holds: nvidia-smi -q | grep -A3 "BAR1 Memory Usage"
  # Expect 16384 MiB; a CMOS reset drops it back to 256 MiB.

  # Lets the kernel re-lay bridge windows so the GPU's SR-IOV VF BARs fit.
  # Cosmetic: silences "VF BAR 2/4: can't assign; no space" at boot.
  boot.kernelParams = ["pci=realloc"];

  # Turn a silent hang into a panic that gets recorded, instead of a frozen
  # machine and a truncated journal. Panics land in /sys/fs/pstore (EFI-backed,
  # survives a reset). Read them after a crash, then delete the files -- they
  # consume EFI NVRAM space.
  boot.kernel.sysctl = {
    "kernel.panic" = 30; # auto-reboot 30s after a panic
    "kernel.panic_on_oops" = 1; # an oops becomes a panic, so it is captured
    "kernel.hung_task_panic" = 1; # task blocked >120s -> panic
    "kernel.softlockup_panic" = 1; # CPU wedged in kernel -> panic
  };

  # Default SyncIntervalSec is 5min, so a freeze can lose minutes of log.
  # 10s bounds the loss to the seconds just before a crash.
  services.journald.extraConfig = "SyncIntervalSec=10";
  # -------------------------------------------------------------------------

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  fonts.packages = [pkgs.nerd-fonts.inconsolata];

  services.getty.autologinUser = user;
  programs.zsh.loginShellInit = ''
    if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
      start-hyprland
    fi
  '';

  networking.networkmanager.enable = true;
  services.tailscale.enable = true;
  networking.firewall.checkReversePath = "loose";

  hardware.bluetooth.enable = true;
  services.tuned.enable = true;
  services.upower.enable = true;

  programs.obs-studio = {
    enable = true;
    enableVirtualCamera = true;
  };

  programs.steam = {
    enable = true;
    gamescopeSession.enable = true;
  };
  programs.gamemode.enable = true;
}
