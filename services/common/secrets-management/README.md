# Secrets

How passwords, tokens and keys are stored, changed and handed to services on
hestia.

## How it works?

Two repositories:

| Repository | Holds | Typical checkout |
| --- | --- | --- |
| `doots.nix`, public | Which secrets exist, and which service gets them | `~/doots.nix` |
| `doots-secrets.nix`, private | The values, encrypted with [sops](https://getsops.io) | `~/doots-secrets.nix` |

```text
doots-secrets.nix/
├── .sops.yaml            # which keys can open the files
├── .githooks/pre-commit
├── .gitignore
├── README.md
├── host.yaml             # secrets of the host
├── redeye.yaml           # redeye's own tokens
└── services/<service>
    ├── secrets.yaml      # one file per service
    └── <file>.sops       # a whole file, such as a certificate
```

A file exists only once there's something to put in it. sops encrypts the values
but not their names, so **a name must never contain anything private**.

Every file can be opened by either of two `age` keys:

- **hestia's key**, in `/var/lib/sops-nix/key.txt`, readable only by root. It
  decrypts the secrets at boot and on every switch, and is used for editing.
- **The recovery key**, kept offline and never on hestia.

How a value gets to a service:

1. The flake has `doots-secrets.nix` as the input `secrets`. `flake.lock` pins
   one exact commit, so a build uses that commit, **not** the checkout.
2. The build copies the encrypted files into the Nix store. They're safe there,
   because they're still encrypted.
3. At boot and on every switch, `sops-install-secrets.service` decrypts them
   into `/run/secrets`. That's in memory, and only root can read it.
4. systemd gives each service a private copy of its own secrets.

SSH, Tailscale and the firewall use no secrets, so hestia stays reachable if
decryption fails.

`hestia-secrets` does the work on the encrypted files. Run it from the top
of your local checkout. It asks for the `sudo` password, because only root can
read the key.

| Command | What it does |
| --- | --- |
| `hestia-secrets edit <file>` | Opens a file, or creates it |
| `hestia-secrets updatekeys` | Applies the keys in `.sops.yaml` to every file |
| `hestia-secrets check` | Checks that every file is properly encrypted |

## Changing a secret

1. If someone else issues the secret, get the new value from them first. Leave
   the old one working for now.
2. Edit the file. Neovim opens with the values readable, without your usual
   plugins. Replace the old value with the new one, in quotes, save and close.

   ```sh
   cd ~/doots-secrets.nix && hestia-secrets edit services/<service>/secrets.yaml
   ```

3. Commit and push. The hook checks every file first, and stops the commit if
   something isn't encrypted.
4. Point the flake at the new commit.

   ```sh
   cd ~/doots.nix && nix flake update secrets
   ```

5. Build and compare. A changed secret on its own usually shows no difference.

   ```sh
   nixos-rebuild build --flake .#hestia
   nix store diff-closures /run/current-system ./result
   ```

6. Switch and analyze.

   ```sh
   sudo nixos-rebuild switch --flake .#hestia
   # Decryption succeeded.
   systemctl status sops-install-secrets
   # The file's mode, owner and time.
   sudo stat -Lc '%a %U:%G %y' /run/secrets/<service>/<name>
   # When the service last started.
   systemctl show -p ActiveEnterTimestamp <service>
   ```

7. Commit `flake.lock`, if the secret is working.
8. **Revoke the old value where it was issued.** It stays in the Git history and
   in older generations, so only revoking it makes it worthless.

## Other operations

### Add a secret to a service

1. Declare it in the service's module.
   See [Declaring a secret](#declaring-a-secret).
2. Create the value, with the same command, `hestia-secrets edit`, as for
   editing. A new file opens pre-filled with an example. Delete it and
   write your own. The names have to match the declaration:

   ```yaml
   <service>:
     <name>: "the value"
   ```

3. Fill in the Secrets line of the service record and then follow from step 3
   of [Changing a secret](#changing-a-secret).

**Always quote the value.** Without quotes, YAML reads `12345`, `true` or `null`
as something other than text. The build accepts that, but at the switch
decryption stops for **every** secret, not only this one.

### Encrypt a whole file

For a certificate or a key file that should stay as it is. Encrypting needs no
key and no `sudo`. The name has to end in `.sops`:

```sh
mkdir -p services/<service>
sops encrypt --filename-override services/<service>/<file>.sops \
    < /path/to/the/file > services/<service>/<file>.sops
```

This replaces what the `.sops` file held before. Delete the readable original
afterwards. Declare it with `format = "binary"`:

```nix
sops.secrets."<service>/<file>" = {
  sopsFile = "${config.hestia.secrets.source}/services/<service>/<file>.sops";
  format = "binary";
  restartUnits = [ "<unit>.service" ];
};
```

### Build before pushing

To try a change before it goes to the remote repo, or when the remote can't be
reached, build from the local checkout instead. A new file has to be staged,
or the build doesn't see it.

```sh
nixos-rebuild build --flake .#hestia \
  --override-input secrets git+file:///path/to/local-secrets-checkout
```

This doesn't change `flake.lock`. `sudo nixos-rebuild switch` takes the same
option, but make sure to push and update the lock soon after. Otherwise the
next ordinary switch brings the old value back.

### Replace hestia's key

For a planned change. If the key leaked, follow
[If something leaks](#if-something-leaks), which includes these steps.

The key file can hold several keys, so the new one is added next to the old one
and hestia can decrypt at every point in between.

1. Add a new key. This prints its public key, which starts with `age1pq1`:

   ```sh
   sudo sh -c 'nix shell nixpkgs#age -c age-keygen -pq >> /var/lib/sops-nix/key.txt'
   ```

2. In `doots-secrets.nix/.sops.yaml`, replace hestia's public key with the new
   one. An ordinary editor is fine for this file. Then apply it:

   ```sh
   hestia-secrets updatekeys
   ```

3. Go on from step 3 of [Changing a secret](#changing-a-secret), up to checking
   that decryption succeeded.
4. Remove the old key.
5. Check that the new key works on its own.

   ```sh
   hestia-secrets check
   sudo systemctl restart sops-install-secrets
   ```

Older generations can't decrypt their secrets after this.

### Replace the recovery key

Create the new one as in [The keys](#the-keys), replace its public key in
`.sops.yaml`, run `hestia-secrets updatekeys`, and go on from step 3 of
[Changing a secret](#changing-a-secret). Keep the old key until the new one has
opened a file. It's still needed for older versions in the Git history, so
remove it once those aren't required.

## Declaring a secret

A secret is declared next to what uses it, in the service's own module, so the
two are added and removed together:

```nix
sops.secrets."<service>/<name>" = {
  sopsFile = "${config.hestia.secrets.source}/services/<service>/secrets.yaml";
  restartUnits = [ "<unit>.service" ];
};
```

- **The name** is also the path inside `secrets.yaml` and under `/run/secrets`.
- **`restartUnits`** is needed for every secret that a running service reads.
  Changing a value doesn't change the unit, so nothing else restarts it. Write
  the full name, with `.service`. A job that starts fresh each time, such as a
  timer's, doesn't need it.
- **Mode and owner** stay at the default, `0400` and root, unless a form below
  says otherwise.
- **Refer to it as `config.sops.secrets."<service>/<name>".path`,** never as a
  path typed out in the module.

Use the first of these forms that the service supports:

| | Form | Who can read it |
| --- | --- | --- |
| 1 | systemd credential, `LoadCredential` | Only that unit |
| 2 | File owned by the service's user, `owner` | Everything that runs as that user |
| 3 | Env Variable, `EnvironmentFile` | The service and everything it starts, and it can end up in crash reports. An exception that goes in the service record. |

Never as a command-line argument: every user can see those in the process list.

### Tier 1: Native units

**The nixpkgs module has an option for a file** (`passwordFile`,
`credentialsFile` and so on). Give it the path, and check in the module's source
how the file is read:

```nix
services.<service>.passwordFile = config.sops.secrets."<service>/<name>".path;
```

If the module uses `LoadCredential`, that's all. If the service opens the file
itself, as its own user, it can't read a root-owned one. Pass it as a credential:

```nix
systemd.services.<unit>.serviceConfig.LoadCredential = [
  "<name>:${config.sops.secrets."<service>/<name>".path}"
];
services.<service>.passwordFile = "/run/credentials/<unit>.service/<name>";
```

In a unit written here, the program finds it as `$CREDENTIALS_DIRECTORY/<name>`.

**The secret has to be inside a config file or an environment file.** Use a
template. The file is put together on hestia, so the store only ever has a
placeholder. `restartUnits` goes on the template:

```nix
sops.secrets."<service>/<name>".sopsFile =
  "${config.hestia.secrets.source}/services/<service>/secrets.yaml";
sops.templates."<service>.env" = {
  content = ''
    API_TOKEN=${config.sops.placeholder."<service>/<name>"}
  '';
  restartUnits = [ "<unit>.service" ];
};
services.<service>.environmentFile = config.sops.templates."<service>.env".path;
```

**The module only takes the value itself.** Don't use that option: the value
would be readable in the store. Override that unit instead.

### Tier 2: rootless Podman

Podman runs as the service's own user, so that user has to own the file. Mount
it, and use the image's file variant of the variable, often `<NAME>_FILE`:

```nix
sops.secrets."<service>/<name>" = {
  sopsFile = "${config.hestia.secrets.source}/services/<service>/secrets.yaml";
  owner = "<service>";
  restartUnits = [ "podman-<container>.service" ];
};
virtualisation.oci-containers.containers.<container> = {
  volumes = [
    "${config.sops.secrets."<service>/<name>".path}:/run/secrets/<name>:ro"
  ];
  environment.TOKEN_FILE = "/run/secrets/<name>";
};
```

If the image has no file variant, `environmentFiles` with a template works, as
an exception. Check then whether Podman keeps the value on disk in its own
records.

### Tier 3: NixOS containers

Root in the container isn't root on the host, so it can't read a mounted secret.
Pass it in as a credential:

```nix
sops.secrets."<service>/<name>" = {
  sopsFile = "${config.hestia.secrets.source}/services/<service>/secrets.yaml";
  restartUnits = [ "container@<container>.service" ];
};
containers.<container>.extraFlags = [
  "--load-credential=<name>:${config.sops.secrets."<service>/<name>".path}"
];
```

Inside the container, the unit picks it up by name, with
`LoadCredential = [ "<name>" ]`.

### The host and redeye

Secrets of the host go in `host.yaml` and are declared next to what uses them.
Networking, SSH, and Tailscale must never need one.

Tokens for `redeye`'s own tools go in `redeye.yaml`, with `owner = "redeye"`.
Everything `redeye` runs can read those, including editor plugins and coding
agents, so issue them with the narrowest access that works.

### In the service record

For each secret: its name, how it's delivered, how to change it, and "can't be
rotated" where that's true, for example a key that encrypts stored data.

## What the checks catch

| Problem | The hook, before a commit | The build |
| --- | --- | --- |
| A file that isn't encrypted | Yes | Yes |
| `.sops.yaml` changed, but `updatekeys` was forgotten | Yes | Yes |
| A readable value added by hand to an encrypted file | Yes | **NO** |
| A declared secret that isn't in the file | No | Yes |

The build has no key so it can't try to decrypt. It also comes after the push,
so by then a readable value has already reached the remote repository.

**Nothing catches:**

- A commit made while the hook is off or with `git commit --no-verify`, that
  has a readable value inside an encrypted file. It only fails at the switch;
- A comment or an empty value, added with an ordinary editor;
- A name that ends in `_unencrypted`, which sops leaves readable on purpose;
- A wrong value or one without quotes.

Always using `hestia-secrets edit` avoids the first two.

**Git doesn't turn on a cloned hook by itself.** Without it, nothing checks a
commit. Turn it on in every clone that's used for editing:

```sh
git config core.hooksPath .githooks
```

## What never to do

- **Put a value in a command, a chat, or a commit message.** Commands stay in the
  shell history. Values are only typed or pasted into the editor that
  `hestia-secrets edit` opens.
- **Refer to a readable file from Nix,** such as `passwordFile = ./token`. That
  copies it into the store, where every user can read it.
- **Give a secret a wider mode** to get past "Permission Denied".
  Use a credential or set `owner`.
- **Open an encrypted file in an ordinary editor.** What's typed there stays
  readable. `.sops.yaml` is the exception, because it isn't encrypted.
- **Log a real secret, or its hash.** A short value can be guessed from a hash.
- **Rewrite the history of `doots-secrets.nix`.** Older versions of `flake.lock`
  point at exact commits in it.
- **Copy hestia's key anywhere,** backups included. Whoever has it can open
  every secret.

## Rolling back

```sh
sudo nixos-rebuild switch --rollback
```

A generation comes with the encrypted files it was built with, so this also
brings back the old values and it doesn't need the remote repo.
It doesn't help when:

- **the old value has been revoked.** The service starts with a dead token.
  Put a working value in and switch forward instead.
- **hestia's key has been replaced since.** The old generation can't decrypt its
  secrets. The host still boots, but services that need a secret don't start.

## If something leaks

A value that reached any remote repository in readable form counts as leaked,
even though the repository is private.

**A single value:**

1. Revoke it where it was issued, or change the password.
2. Put a new one in place: [Changing a secret](#changing-a-secret).

**The deploy key:** It can only read the encrypted files. Delete it and create
another one: [The deploy key](#the-deploy-key).

**hestia's key or the recovery key:** whoever has it can open every version of
every file they get.

1. Replace the key: [hestia's](#replace-hestias-key) or
   [the recovery key](#replace-the-recovery-key). Before committing, also give
   every file a new internal key, because the old one may be known:

   ```sh
   git ls-files -z '*.yaml' '*.sops' ':!.sops.yaml' |
     xargs -0 -n1 sudo SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt sops rotate -i
   ```

2. **Change every secret at its source.** This is the step that ends the leak:
   the ones above only protect new values. The service records say how for each.
3. If a secret encrypts stored data and can't be changed, treat every copy of
   the data as readable.

## Setting up hestia

### The keys

Both are post-quantum keys. **Never add another kind to `.sops.yaml`:** a file is
only as strong as its weakest link. The public halves are safe to share.

hestia's key, created on hestia:

```sh
sudo install -d -m 0700 /var/lib/sops-nix
sudo nix shell nixpkgs#age -c age-keygen -pq -o /var/lib/sops-nix/key.txt
sudo chmod 0400 /var/lib/sops-nix/key.txt
```

The recovery key, created on a trusted personal machine. This prints it instead
of writing a file. Store the private key safely.

```sh
age-keygen -pq
```

To show that a stored copy works, open a file with it on a personal machine,
in the clone. The first command waits for the key without showing it:

```sh
read -rs SOPS_AGE_KEY && export SOPS_AGE_KEY
sops decrypt services/<service>/secrets.yaml > /dev/null && echo "key works"
unset SOPS_AGE_KEY
```

### The deploy key

The flake fetches the private repository with this key. It can only read
this repository. As `redeye`, on hestia:

```sh
mkdir -p -m 0700 ~/.ssh
ssh-keygen -t ed25519 -N "" -C "hestia deploy key" -f ~/.ssh/doots-secrets
chmod 0400 ~/.ssh/doots-secrets
```

On the remote repository, add `~/.ssh/doots-secrets.pub` as its deploy key.
Make sure to unset or disable write access.

### If hestia has to be rebuilt

What a new hestia needs to get its secrets back:

- **The sources:** `doots.nix`, any up-to-date clone of `doots-secrets.nix`, and
  the recovery key. hestia's old key isn't needed.
- **A new key for hestia,** with its public half in `.sops.yaml`.
  `hestia-secrets` can't apply it, because it uses hestia's key. On a personal
  machine, with the recovery key in `SOPS_AGE_KEY`:

  ```sh
  git ls-files -z '*.yaml' '*.sops' ':!.sops.yaml' | xargs -0 sops updatekeys --yes
  ```
- **The new key in place before the first boot,** in the installer at
  `/mnt/var/lib/sops-nix/key.txt`. Nothing reports a missing key until services
  fail.
- **An install without the deploy key,** because the new hestia has none yet.
  `nixos-install` takes the same `--override-input` as in
  [Build before pushing](#build-before-pushing).
- **Afterwards:** a new deploy key, with the old one deleted, and the commit hook.
