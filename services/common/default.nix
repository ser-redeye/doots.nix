# Shared modules used by every service. Only shared modules go here;
# `common` is never a service name.
{ ... }:

{
  imports = [
    ./registry.nix
    ./hardening.nix
    ./secrets-management
  ];
}
