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
