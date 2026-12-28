# Services

Every service on hestia lives here, one directory per service.

```text
services/
├── default.nix      # imports ./common and every enabled service
├── README.md
├── common/          # shared modules only; never a service name
└── <service>/
    ├── default.nix  # everything for this service:
    │                #   users, units/containers, hardening, firewall, state
    └── README.md    # the service record
```

A service's `default.nix` imports nothing from other services. Shared pieces
come from `common/`. Host infrastructure (SSH, Tailscale, Avahi, the bootloader)
isn't a service: it stays in `configuration.nix`.

## Choosing how a service runs

Every service runs in one of three tiers, chosen by six questions in order.
A later question can move a service to a higher tier, never a lower one.
Write each answer into the service record.

| Tier | What it is |
| --- | --- |
| 1 | Native systemd units. Form 1 uses a nixpkgs module; form 2 is a unit written here around a nixpkgs package (or one packaged here). |
| 2 | A rootless Podman container, under its own system user. |
| 3 | A NixOS container (systemd-nspawn). |

1. **Can Nix provide it?**
   - A working nixpkgs module - tier 1, form 1.
   - A package but no module - tier 1, form 2.
   - Not packaged, but easy to package - package it here, then tier 1, form 2.
   - Packaging impractical - tier 2.
1. **Does upstream support only its container?**
   Tier 2 is allowed over tier 1 only if the nixpkgs package also has a history
   of lagging or breaking. Record why.
1. **Can its dependencies be shared?**
   Databases use the host's shared server for that engine, with the service's
   own database and role, over a Unix socket.
   If it needs a major or engine the host doesn't run, move it to tier 3
   with its own instance inside.
1. **How much containment does it need?**
   Move it to tier 3:
   - if it's reachable from the internet and the code isn't mature,
   - if it processes untrusted input in risky ways,
   - if its data must stay isolated,
   - if its audit score as a native unit can't be made acceptable.
1. **What does it need from the host?**
   Devices, host networking, ports that can't go through the proxy, extra
   capabilities, shared datasets.
   Host access is easiest on tier 1. Each item is an exception and needs a reason
   in the record.
1. **Does it have several parts?**
   Tier 1: one unit per part.
   Tier 2: all containers under one user on a private Podman network.
   Tier 3: all parts in one container.

## Rules every service follows

- **Identity:** A static system user and group named after the service, with a
  fixed ID from `common/registry.nix`, never `DynamicUser`. Where a nixpkgs module
  defaults to `DynamicUser`, turn it off and set the module's `user` and `group`.
- **State:** Persistent state in `/var/lib/<service>`,
  caches in `/var/cache/<service>`, sockets and PID files in `/run/<service>`,
  logs in the journal (or `/var/log/<service>` if the service insists on files).
  Anything elsewhere is recorded with a reason.
- **Hardening:** Every native unit is listed in `hestia.hardening.units` and
  gets the shared baseline in `common/hardening.nix`. A setting the service can't
  live with is relaxed in its own module with `mkForce` and a comment saying why,
  and the exception goes in the record.
- **Reachability:** Listen on `127.0.0.1` on the port from `common/registry.nix`,
  or on a Unix socket. Never on all interfaces.
- **Secrets:** Declared in the service's own module with `sops.secrets`, and
  passed as a systemd credential where the service can read a file. Never a
  value, or a path to a readable file, in this repository. How to add, change
  and remove one is in the
  [secrets guide](/services/common/secrets-management/README.md).
- **Versions:** Stateful software has its major pinned explicitly,
  e.g. `pkgs.postgresql_18`, not the module default. Container images are pinned
  by digest, never a floating tag.
- **Upgrades:** Data doesn't roll back with the generation. Build and compare
  closures before every switch, and check each stateful service whose version
  changes.

## Adding a service

1. Answer the questions above and fill in the service record below.

1. In `services/<service>/`, create `default.nix` and `README.md` (the record).

1. Register its port and its user/group ID in `common/registry.nix`, and add
   its units to `hestia.hardening.units` in its module.

1. Add `./<service>` to `services/default.nix`, then `git add` the new files so
   the flake sees them.

1. Build, compare closures, switch:

   ```sh
   nixos-rebuild build --flake .#hestia
   nix store diff-closures /run/current-system ./result
   sudo nixos-rebuild switch --flake .#hestia
   ```

1. Audit with `systemd-analyze security <unit>`, and record the score and date
   in the record.

Removing a service means removing its line from `services/default.nix`.
Its state under `/var/lib/<service>` stays until deleted by hand, and its
registry entries stay, commented out, so the port and ID are never reused.

## Service record template

Copy this into `services/<service>/README.md`. Every field gets an answer,
"None" included. A long answer becomes sub-bullets under its label.

```markdown
# <service>

One line on what it is, and what data it holds.

## Classification

- **Tier:** 1 (form 1/2), 2 or 3, and the question that decided it
- **Version Source:** nixpkgs input / image digest / packaged in doots.nix
- **Pinned Major:** if stateful, the pinned major; otherwise "follows input"

## Runtime

- **Identity:** user and group, with their fixed ID
- **State:** every path it writes, by class: state, cache, logs;
  any path outside the standard locations, with a reason
- **Reachability:** socket or `127.0.0.1:<port>`; any exception, with a reason
- **Host Access:** devices, host network, capabilities, with reasons

## Dependencies

- **Shared Data:** each dataset under `/srv`, and whether the service is the
  writer or read-only
- **Shared Dependencies:** engine, major, database/instance name
- **Secrets:** for each one, its name, how it's delivered (credential, owned
  file, or environment variable with a reason), and how to rotate it, or
  "can't be rotated" and why. Never a value.

## Review

- **Audit:** `systemd-analyze security` score and date
- **Upstream:** URL, and whether upstream supports this deployment

## Hardening exceptions

Each setting relaxed from the baseline with `lib.mkForce`, and why. "None" if
the baseline applies unchanged.

## Notes

Anything unusual, and why.
```
