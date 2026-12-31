# Wealthfolio, a personal investment tracker.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.wealthfolio;
  id = config.hestia.registry.ids.wealthfolio;
  secret = {
    sopsFile = "${config.hestia.secrets.source}/services/wealthfolio/secrets.yaml";
    restartUnits = [ "wealthfolio.service" ];
  };

  # The server's offline `db` commands (restore, encrypt, decrypt), run as the
  # service's user with the service's own environment and key.
  # The unit name is fixed, so the path of its credential is known here.
  dbUnit = [
    "--unit=wealthfolio-db"
    "--quiet"
    "--collect"
    "--wait"
    "--pipe"
    "--service-type=exec"
    "--expand-environment=no"
    "--uid=wealthfolio"
    "--gid=wealthfolio"
    "--property=UMask=0077"
    "--property=LoadCredential=secret_key:${cfg.secretKeyFile}"
    "--setenv=WF_SECRET_KEY_FILE=/run/credentials/wealthfolio-db.service/secret_key"
  ]
  ++ lib.mapAttrsToList (
    name: value: "--setenv=${name}=${value}"
  ) config.systemd.services.wealthfolio.environment;

  wealthfolio-db = pkgs.writeShellApplication {
    name = "wealthfolio-db";
    runtimeInputs = [ config.systemd.package ];
    text = ''
      if (( EUID != 0 )); then
        echo "wealthfolio-db: run it with sudo" >&2
        exit 1
      fi
      exec systemd-run ${lib.escapeShellArgs dbUnit} -- ${lib.getExe cfg.package} db "$@"
    '';
  };
in
{
  # The module only knows DynamicUser, so the user is set on the unit below.
  users.users.wealthfolio = {
    isSystemUser = true;
    uid = id;
    group = "wealthfolio";
  };
  users.groups.wealthfolio.gid = id;

  sops.secrets = {
    "wealthfolio/secret-key" = secret;
    "wealthfolio/password-hash" = secret;
  };

  services.wealthfolio = {
    enable = true;
    address = "127.0.0.1";
    port = config.hestia.registry.ports.wealthfolio;
    # The address in the browser.
    corsAllowOrigins = "http://localhost:${toString cfg.port}";
    secretKeyFile = config.sops.secrets."wealthfolio/secret-key".path;
    authPasswordHashFile = config.sops.secrets."wealthfolio/password-hash".path;
    requireDatabaseEncryption = true;
    # The server's own default. The module's 5 mins are longer than the web
    # client waits. Imports and exports have their own limits.
    requestTimeoutMs = 45000;
  };

  hestia.hardening.units = [ "wealthfolio" ];

  systemd.services.wealthfolio = {
    # Replaces the module's script, which exports both secrets. The server can
    # read the key from a file, so only the password hash has to be exported.
    # NOTE: Compare it with the module's script when an update changes that.
    script = lib.mkForce ''
      hash=$(<"$CREDENTIALS_DIRECTORY/auth_hash")
      # On a loopback address the server takes an empty hash to mean "no login"
      # and starts without one.
      if [[ "$hash" != '$argon2id$'* ]]; then
        echo "wealthfolio/password-hash is not an Argon2id hash, refusing to start" >&2
        exit 1
      fi
      export WF_AUTH_PASSWORD_HASH="$hash"
      export WF_SECRET_KEY_FILE="$CREDENTIALS_DIRECTORY/secret_key"
      exec ${lib.getExe cfg.package}
    '';

    # Give up after three failures. Every failed attempt at upgrading the
    # database can leave another full copy of it behind.
    startLimitIntervalSec = 600;
    startLimitBurst = 3;

    serviceConfig = {
      DynamicUser = lib.mkForce false;
      User = "wealthfolio";
      Group = "wealthfolio";
      # DynamicUser kept the state out of reach of other users. Without it, the
      # directory would be readable by everyone (0755).
      StateDirectoryMode = "0700";
      UMask = "0077";
      Restart = "on-failure";
      RestartSec = 30;
    };
  };

  environment.systemPackages = [ wealthfolio-db ];
}
