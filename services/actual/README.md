# Actual Budget

[Actual Budget](https://actualbudget.org), a local-first personal finance app.
Holds real budget data.

## Classification

- **Tier:** 1 form 1: nixpkgs has a working module, `services.actual` (Q1).
  Nothing in Q2-Q6 moves it up.
- **Version Source:** nixpkgs input (`actual-server`, Node 24)
- **Pinned Major:** follows input.
  - nixpkgs has a single `actual-server` package with no per-major attributes,
    so there is no major to pin.
  - Actual migrates its data on start, so check the closure diff for a version
    change before every switch.

## Runtime

- **Identity:** user and group `actual`, ID 40001 (static, not the module's
  default `DynamicUser`)
- **State:**
  - `/var/lib/actual` (mode 0700): `server-files/` holds the hashed server
    password and sessions, `user-files/` the budget files.
  - `/run/actual/config.json` is generated at start.
  - Logs go to the journal.
- **Reachability:** `127.0.0.1:10001`, not the module's default of every
  interface
- **Host Access:** None

## Dependencies

- **Shared Data:** None
- **Shared Dependencies:** None (SQLite inside its own state directory)
- **Secrets:** None in the Nix store. The server password is set in the web UI
  and stored hashed in `server-files/`.

## Review

- **Audit:** 1.1 OK, 2026-12-20
- **Upstream:** <https://github.com/actualbudget/actual>. nixpkgs builds
  the sync server from source.

## Hardening exceptions

Set in `default.nix` with `lib.mkForce`:

- `MemoryDenyWriteExecute = false`: Node's V8 JIT needs writable and executable
  memory.
- `SystemCallFilter` adds `@pkey` to the baseline list, as the nixpkgs module
  does for Node.

## Notes

`server-files` and `user-files` are declared as state directories in `default.nix`.
With a static user, the nixpkgs module makes systemd require them before Actual
has created them, so without that a fresh install fails to start (226/NAMESPACE).
The comment there has the details. Remove it once the module is fixed.
