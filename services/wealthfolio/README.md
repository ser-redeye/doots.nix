# Wealthfolio

[Wealthfolio](https://wealthfolio.app), a personal investment tracker. Holds
real portfolio data.

## Classification

- **Tier:** 1 form 1: nixpkgs has a working module, `services.wealthfolio` (Q1).
  Nothing in Q2-Q6 moves it up.
- **Version Source:** nixpkgs input (`wealthfolio-server`)
- **Pinned Major:** follows input.
  - nixpkgs has a single package, so there is no major to pin.
  - Wealthfolio upgrades its database on start, so check the closure diff for a
    version change before every switch.

## Runtime

- **Identity:** user and group `wealthfolio`, ID 40002 (static, not the module's
  hard-coded `DynamicUser`)
- **State:** `/var/lib/wealthfolio/` (mode 0700). Logs go to the journal.
  - `profiles.json`: the list of profiles.
  - `profiles/<id>/app.db`: one database per profile, encrypted with SQLCipher
  - `profiles/<id>/backups/`: snapshots, made by hand or before an upgrade of
    the database. Never deleted automatically.
  - `secrets.json`: saved API keys, encrypted.
- **Reachability:** `127.0.0.1:10002`
- **Host Access:** None

## Dependencies

- **Shared Data:** None
- **Shared Dependencies:** None (SQLite inside its own state directory)
- **Secrets:**
  - `wealthfolio/secret-key`: 32 random bytes, in base64. Delivered as a
    credential, and the server reads the file. **Can't be rotated:** the
    databases and `secrets.json` are encrypted with keys derived from it. Keep
    it for as long as the data or a snapshot exists, even if the service is
    removed.
  - `wealthfolio/password-hash`: Argon2id hash of the login password. Delivered
    as a credential, then exported as an environment variable, because the
    server can't read it from a file. To rotate it, make a
    [new hash](#password-hash) and change the value.

## Review

- **Audit:** 1.3 OK, 2026-12-31
- **Upstream:** <https://github.com/wealthfolio/wealthfolio>. It supports
  running the server without Docker. nixpkgs builds it from source.

## Hardening exceptions

None

## Password hash

Asks for the password without showing it, and keeps it out of the shell history
and the process list:

```sh
nix shell nixpkgs#libargon2 nixpkgs#openssl
read -rs PW && printf '%s' "$PW" | argon2 "$(openssl rand -hex 16)" -id -t 3 -m 16 -e; unset PW
```

`-m 16` makes each guess cost 64 MiB of memory. The tool's default is 4 MiB.

## Backups

Nothing backs this up automatically, and the snapshots are on the same disk as
the data. In the app, **Settings → Backup & Export** exports a `.wfbackup` file
with its own password. It opens without the secret key. Keep one off this host.

To restore one, stop the service and put the file where `wealthfolio` can read
it.

```sh
sudo systemctl stop wealthfolio
sudo install -o wealthfolio -g wealthfolio -m 600 <file>.wfbackup /var/lib/wealthfolio/restore.wfbackup
read -rs PW
printf '%s' "$PW" | sudo wealthfolio-db restore /var/lib/wealthfolio/restore.wfbackup --password-stdin
printf '%s' "$PW" | sudo wealthfolio-db restore /var/lib/wealthfolio/restore.wfbackup --password-stdin --yes
unset PW
sudo rm /var/lib/wealthfolio/restore.wfbackup
sudo systemctl start wealthfolio
```

Without `--profile <id>` it uses the default profile.

## Notes

- **The start script replaces the module's.** The module exports both secrets as
  environment variables, and doesn't notice an empty password hash, with which
  the server starts without a login. Compare the two when the module changes.
- **Turn off the update check** in **Settings → General**. Updates come from
  nixpkgs, and the check tells `wealthfolio.app` the version and platform.
- **The address in the browser** has to match `corsAllowOrigins`. Through an SSH
  tunnel that's `http://localhost:10002`, with the same port on both sides.
- **Broker sync (Wealthfolio Connect) isn't available.** nixpkgs builds the
  package without it.
