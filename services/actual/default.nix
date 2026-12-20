# Actual Budget, a local-first personal finance app.
{ config, lib, ... }:

let
  id = config.hestia.registry.ids.actual;
in
{
  # The module defaults to DynamicUser. But, I'm going with a static one.
  users.users.actual = {
    isSystemUser = true;
    uid = id;
    group = "actual";
  };
  users.groups.actual.gid = id;

  services.actual = {
    enable = true;
    user = "actual";
    group = "actual";
    settings = {
      # Localhost only; the module's default is every interface ("::").
      hostname = "127.0.0.1";
      port = config.hestia.registry.ports.actual;
    };
  };

  hestia.hardening.units = [ "actual" ];

  systemd.services.actual.serviceConfig = {
    # FIX: Works around a nixpkgs module bug that stops a fresh install from
    # starting (226/NAMESPACE error).
    #
    # The module lists server-files/ and user-files/ in ReadWritePaths next to
    # the data directory. Actual only creates them once it's running, but
    # systemd sets up the mount namespace first, and a ReadWritePaths entry that
    # doesn't exist fails that setup. Usually systemd drops the two entries as
    # redundant, since their parent is already writable. With a static user,
    # though, the StateDirectory bind mount lands on /var/lib/actual itself and
    # replaces the parent's entry, so systemd keeps them and fails on the
    # missing paths.
    #
    # Declared as state directories, systemd creates them, owned by actual,
    # before it sets up the namespace. Drop this once the module no longer lists
    # paths inside the data directory.
    StateDirectory = lib.mkForce [
      "actual"
      "actual/server-files"
      "actual/user-files"
    ];

    # Node's V8 JIT needs writable & executable memory; it crashes without it.
    MemoryDenyWriteExecute = lib.mkForce false;
    # The baseline's list + `@pkey`, which the nixpkgs module allows for Node
    # (memory protection keys).
    SystemCallFilter = lib.mkForce [
      "@system-service"
      "@pkey"
      "~@privileged"
      "~@resources"
    ];
  };
}
