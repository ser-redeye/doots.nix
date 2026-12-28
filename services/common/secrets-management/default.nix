# Secrets, with sops-nix. The encrypted files live in a private repository.
# hestia decrypts them into /run/secrets at boot and on every switch, with a key
# that exists only on hestia. A service declares its own secrets in its module,
# with `sops.secrets`, and takes the file from `hestia.secrets.source`.
{
  config,
  lib,
  options,
  pkgs,
  ...
}:

let
  cfg = config.hestia.secrets;
  hestia-secrets = pkgs.writeShellApplication {
    name = "hestia-secrets";
    runtimeInputs = [
      pkgs.findutils
      pkgs.neovim
      pkgs.sops
      pkgs.util-linux
    ];
    runtimeEnv.SOPS_AGE_KEY_FILE = config.sops.age.keyFile;
    text = builtins.readFile ./hestia-secrets.sh;
  };
in
{
  # The only place that knows where the encrypted files come from.
  options.hestia.secrets.source = lib.mkOption {
    type = lib.types.path;
    description = "Directory with the encrypted files and their .sops.yaml.";
  };

  config = {
    sops = {
      # A systemd unit, not an activation script: it restarts services
      # itself, and a failure shows in `systemctl --failed`.
      useSystemdActivation = true;
      age.keyFile = "/var/lib/sops-nix/key.txt";
      # Only the dedicated key. By default the SSH host keys are used too.
      age.sshKeyPaths = [ ];
      gnupg.sshKeyPaths = [ ];
    };

    system.checks = lib.optional options.hestia.secrets.source.isDefined (
      pkgs.runCommand "secrets-check-no-key" { } ''
        ${lib.getExe hestia-secrets} check --no-key ${cfg.source}
        touch $out
      ''
    );

    environment.systemPackages = [
      hestia-secrets
      pkgs.sops
    ];

    # Reads the private repository.
    # An alias, so that this key is never offered for anything else.
    programs.ssh.extraConfig = ''
      Host doots-secrets
        HostName github.com
        IdentityFile /home/redeye/.ssh/doots-secrets
        IdentitiesOnly yes
    '';
    programs.ssh.knownHosts."github.com".publicKey =
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
  };
}
