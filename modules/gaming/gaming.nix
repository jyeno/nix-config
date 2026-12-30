{ self, ... }:
{
  flake.modules.nixos.gaming-general =
    { pkgs, ... }:
    {
      home-manager.sharedModules = [
        self.modules.homeManager.gaming-general
      ];

      hardware.uinput.enable = true;

      environment.systemPackages = with pkgs; [
        # gamescope-wsi # ?
        vkbasalt
      ];

      boot.kernel.sysctl = {
        "kernel.sched_autogroup_enabled" = 1;
        "kernel.sched_cfs_bandwidth_slice_us" = 3000;
        "kernel.sched_child_runs_first" = 0;
        "vm.compaction_proactiveness" = 0;
        "vm.min_free_kbytes" = 1048576;
        "vm.page_lock_unfairness" = 1;
        "vm.swappiness" = 10;
        "vm.watermark_boost_factor" = 1;
        "vm.watermark_scale_factor" = 500;
        "vm.zone_reclaim_mode" = 0;
      };

      systemd.tmpfiles.rules = [
        "w /sys/kernel/debug/sched/base_slice_ns - - - - 3000000"
        "w /sys/kernel/debug/sched/migration_cost_ns - - - - 500000"
        "w /sys/kernel/debug/sched/nr_migrate - - - - 8"
        "w /sys/kernel/mm/lru_gen/enabled - - - - 5"
        "w /sys/kernel/mm/transparent_hugepage/defrag - - - - never"
        "w /sys/kernel/mm/transparent_hugepage/enabled - - - - madvise"
        "w /sys/kernel/mm/transparent_hugepage/shmem_enabled - - - - advise"
      ];

      # I/O scheduling
      services.udev.extraRules = ''
        ACTION=="add|change", KERNEL=="sd[a-z][a-z]*", ATTR{queue/rotational}!="0", ATTR{queue/scheduler}="bfq"

        ACTION=="add|change", KERNEL=="sd[a-z][a-z]*|mmcblk[0-9][0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"

        ACTION=="add|change", KERNEL=="nvme[0-9][0-9]*n[0-9][0-9]*", ATTR{queue/scheduler}="none"
        KERNEL=="uinput", MODE="0660", GROUP="input", OPTIONS+="static_node=uinput"
      '';
    };

  flake.modules.homeManager.gaming-general = {
    programs.mangohud = {
      enable = true;
      settings = {
        full = true;
        core_load = false;
      };
    };
  };
}
