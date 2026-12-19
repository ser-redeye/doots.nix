# The systemd hardening every native service unit starts from. A service lists
# its units in `hestia.hardening.units`, and each of them gets the settings
# below.
#
# The baseline is set at priority 90 (lib.mkOverride 90):
#   - It wins over what nixpkgs modules set at normal priority (100). Without
#     that, any module setting a different value (e.g. `ProtectSystem = true`)
#     would fail the build with conflicting definitions.
#   - A service relaxes a setting with `lib.mkForce` (priority 50), next to a
#     comment saying why, so every exception is visible in its own module.
#
# NOTE: For list settings such as `SystemCallFilter`, the baseline replaces
# the module's list instead of merging with it. A service that needs more
# restates the whole list with `lib.mkForce`.
#
# The baseline never sets paths (`StateDirectory`, `ReadWritePaths`), users or
# `ExecStart`; those stay with the service. Network allow-lists (`IPAddressDeny`
# /`IPAddressAllow`) depend on the service, so they're set there.
#
# Check what a unit ends up with on the host:
#    systemd-analyze security <unit>
{ config, lib, ... }:

let
  baseline = {
    # Filesystem: read-only everywhere except the service's own directories.
    ProtectSystem = "strict";
    ProtectHome = true;
    PrivateTmp = true;
    PrivateDevices = true;

    # Processes: only its own are visible.
    ProtectProc = "invisible";
    ProcSubset = "pid";

    # Privileges.
    NoNewPrivileges = true;
    CapabilityBoundingSet = "";
    AmbientCapabilities = "";

    # System calls.
    SystemCallArchitectures = "native";
    SystemCallFilter = [
      "@system-service"
      "~@privileged"
      "~@resources"
    ];

    # Network: services narrow this further where they can (AF_UNIX alone).
    RestrictAddressFamilies = [
      "AF_UNIX"
      "AF_INET"
      "AF_INET6"
    ];

    # Kernel.
    ProtectKernelTunables = true;
    ProtectKernelModules = true;
    ProtectKernelLogs = true;
    ProtectControlGroups = true;
    ProtectClock = true;
    ProtectHostname = true;
    RestrictNamespaces = true;
    RestrictRealtime = true;
    RestrictSUIDSGID = true;
    LockPersonality = true;
    # JIT runtimes (Node, Java, .NET) need writable+executable memory and
    # override this.
    MemoryDenyWriteExecute = true;
  };
in
{
  options.hestia.hardening.units = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    example = [ "actual" ];
    description = "systemd services (names without `.service`) that get the shared hardening baseline.";
  };

  config.systemd.services = lib.genAttrs config.hestia.hardening.units (_: {
    serviceConfig = lib.mapAttrs (_: lib.mkOverride 90) baseline;
  });
}
