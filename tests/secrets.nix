# Boots a VM with real secrets module and throwaway secrets.
{ pkgs, sops-nix }:

let
  # The private key ends up in the Nix store. That's harmless only because it
  # opens nothing else: never use it for a real file.
  material =
    pkgs.runCommand "secrets-test-material"
      {
        nativeBuildInputs = [
          pkgs.age
          pkgs.sops
        ];
      }
      ''
        mkdir $out
        age-keygen -pq -o $out/key.txt
        for value in one two; do
          mkdir -p $out/$value/services/probe
          cd $out/$value
          printf 'creation_rules:\n  - key_groups:\n      - age: ["%s"]\n' \
            "$(age-keygen -y $out/key.txt)" > .sops.yaml
          printf '{"probe":{"token":"%s"}}' "$value" |
            sops encrypt --filename-override services/probe/secrets.yaml \
              --input-type json --output-type yaml > services/probe/secrets.yaml
        done
        # The rules after a change of key.
        printf 'creation_rules:\n  - key_groups:\n      - age: ["%s"]\n' \
          "$(age-keygen -pq | age-keygen -y)" > $out/new-key.sops.yaml
      '';
in
pkgs.testers.runNixOSTest {
  name = "secrets";

  nodes.machine =
    { config, lib, ... }:
    {
      imports = [
        sops-nix.nixosModules.sops
        ../services/common/secrets-management
      ];

      hestia.secrets.source = "${material}/one";
      # The files are built, so they don't exist yet while Nix evaluates.
      sops.validateSopsFiles = false;
      sops.secrets."probe/token" = {
        sopsFile = "${config.hestia.secrets.source}/services/probe/secrets.yaml";
        restartUnits = [ "probe.service" ];
      };

      # Stands in for placing the key by hand.
      system.activationScripts.testKey = ''
        if [ ! -e /var/lib/withhold-key ]; then
          mkdir -p -m 0700 /var/lib/sops-nix
          install -m 0400 ${material}/key.txt /var/lib/sops-nix/key.txt
        fi
      '';

      users.users.probe = {
        isSystemUser = true;
        group = "probe";
      };
      users.groups.probe = { };
      users.users.someone.isNormalUser = true;

      systemd.services.probe = {
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          User = "probe";
          RuntimeDirectory = "probe";
          LoadCredential = [ "token:${config.sops.secrets."probe/token".path}" ];
        };
        script = ''
          cat "$CREDENTIALS_DIRECTORY/token" > /run/probe/seen
          exec sleep infinity
        '';
      };

      services.openssh.enable = true;

      specialisation.changed.configuration.hestia.secrets.source = lib.mkForce "${material}/two";
    };

  testScript = ''
    machine.wait_for_unit("multi-user.target")

    with subtest("the service gets its secret"):
        machine.wait_until_succeeds("grep -qx one /run/probe/seen")

    with subtest("an ordinary user can't read it"):
      machine.succeed("test -s /run/secrets/probe/token")
      machine.fail("runuser -u someone -- cat /run/secrets/probe/token")
      machine.fail("runuser -u probe -- cat /run/secrets/probe/token")

    with subtest("a changed value restarts the service"):
      machine.succeed("/run/current-system/specialisation/changed/bin/switch-to-configuration test")
      machine.wait_until_succeeds("grep -qx two /run/probe/seen")

    # A check that never fails looks the same as one that works.
    with subtest("the check accepts good files and rejects bad ones"):
        def tree(change):
            machine.succeed("rm -rf /root/t && cp -r --no-preserve=mode ${material}/one /root/t")
            machine.succeed(f"cd /root/t && {change}")

        tree("true")
        machine.succeed("hestia-secrets check /root/t")

        tree("echo 'probe: {token: value}' > services/probe/secrets.yaml")
        out = machine.fail("hestia-secrets check --no-key /root/t 2>&1")
        assert "metadata not found" in out, out


        # Also shows that `updatekeys` still refuses when nobody answers it,
        # which the check relies on but sops doesn't document.
        tree("cp ${material}/new-key.sops.yaml .sops.yaml")
        out = machine.fail("hestia-secrets check --no-key /root/t 2>&1")
        assert "changes will be made" in out, out


        # Only decrypting finds this one, so the build lets it through.
        tree("echo 'extra: value' >> services/probe/secrets.yaml")
        machine.succeed("hestia-secrets check --no-key /root/t")
        out = machine.fail("hestia-secrets check /root/t 2>&1")
        assert "services/probe/secrets.yaml: can't be decrypted" in out, out

    with subtest("without the key, the machine is reachable and the service fails"):
        machine.succeed("touch /var/lib/withhold-key", "rm /var/lib/sops-nix/key.txt", "sync")
        machine.shutdown()
        machine.start()
        machine.wait_for_unit("multi-user.target")
        machine.wait_for_open_port(22)
        machine.succeed("systemctl is-failed sops-install-secrets.service")
        machine.wait_until_succeeds("systemctl is-failed probe.service")
        status = machine.succeed("systemctl show -p ExecMainStatus --value probe.service").strip()
        assert status == "243", f"expected 243 (credentials), got {status}"
        machine.fail("test -e /run/probe/seen")
  '';
}
