# Every service's port and user/group ID, in one file so collisions show up
# in review and are caught at build time.
#
# Ranges, chosen to stay clear of everything else on the host:
#
#   IDs   40000-40999  NixOS reserves IDs below 400 for its own static users
#                      (nixos/modules/misc/ids.nix), allocates 400-999 to other
#                      system users and 1000-29999 to normal users, and gives
#                      30000-31000 to the Nix build users (nixbld1 is 30001).
#                      systemd's homed, greeter & DynamicUser ranges start at
#                      60001, and subordinate ranges for rootless containers
#                      at 100000. Nothing allocates IDs in 31001-60000, so only
#                      a hard-coded ID can collide, and the build catches that.
#   Ports 10000-10999  Below Linux's ephemeral range (32768-60999), and away from
#                      the 3000/8000/8080/9000 defaults most apps use.
#
# A service uses one ID for both its user and its group:
#
#   users.users.<service> = {
#     isSystemUser = true;
#     uid = config.hestia.registry.ids.<service>;
#     group = "<service>";
#   };
#   users.groups.<service>.gid = config.hestia.registry.ids.<service>;

{ config, lib, ... }:

let
  cfg = config.hestia.registry;

  # Groups of names that share a value, e.g. [ [ "a" "b" ] ].
  duplicates =
    attrs:
    lib.filter (names: lib.length names > 1) (
      lib.attrValues (lib.groupBy (name: toString attrs.${name}) (lib.attrNames attrs))
    );

  outOfRange =
    min: max: attrs:
    lib.attrNames (lib.filterAttrs (_: v: v < min || v > max) attrs);

  showGroups = groups: lib.concatMapStringsSep "; " (lib.concatStringsSep ", ") groups;
in
{
  options.hestia.registry = {
    ports = lib.mkOption {
      type = lib.types.attrsOf lib.types.port;
      default = { };
      description = "Port each service listens on (on 127.0.0.1), by service name. Range 10000-10999.";
    };
    ids = lib.mkOption {
      type = lib.types.attrsOf lib.types.int;
      default = { };
      description = "UID & GID of each service's user and group, by service name. Range 40000-40999.";
    };
  };

  config = {
    # Assignments: one `<service> = <number>;` line each, kept in numeric order.
    # NOTE: When a service is removed, comment its lines out and mark them
    # retired instead of deleting them, so the number is never handed out again
    # (files it left behind would otherwise belong to the next service).
    hestia.registry = {
      ports = {
        actual = 10001;
        wealthfolio = 10002;
      };
      ids = {
        actual = 40001;
        wealthfolio = 40002;
      };
    };

    assertions = [
      {
        assertion = duplicates cfg.ports == [ ];
        message = "hestia.registry.ports: these services share a port: ${showGroups (duplicates cfg.ports)}";
      }
      {
        assertion = outOfRange 10000 10999 cfg.ports == [ ];
        message = "hestia.registry.ports: outside 10000-10999: ${
          lib.concatStringsSep ", " (outOfRange 10000 10999 cfg.ports)
        }";
      }
      {
        assertion = duplicates cfg.ids == [ ];
        message = "hestia.registry.ids: these services share an ID: ${showGroups (duplicates cfg.ids)}";
      }
      {
        assertion = outOfRange 40000 40999 cfg.ids == [ ];
        message = "hestia.registry.ids: outside 40000-40999: ${
          lib.concatStringsSep ", " (outOfRange 40000 40999 cfg.ids)
        }";
      }
    ];
  };
}
